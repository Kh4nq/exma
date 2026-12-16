"""Pure-Python unit & contract tests for ExMa backend core refactor (HD01-HD07).

Runs under both `pytest` and host `python -B -m unittest` without requiring
external database or FastAPI runtime packages.
"""

from __future__ import annotations

import ast
import logging
import re
import tempfile
import unittest
from datetime import UTC, datetime, timedelta, timezone
from decimal import Decimal
from pathlib import Path
from unittest.mock import patch

from app.core.errors import AppError
from app.core.ids import uuid7_str
from app.core.qr_storage import resolve_safe_qr_path
from app.core.redaction import RedactingFormatter, redact_sensitive_text
from app.core.search_ranking import score_search_match, trigram_similarity
from app.core.time_utils import ensure_utc, to_utc_iso, utc_now
from app.features.bills.splitter import (
    compute_line_total_vnd,
    normalize_text,
    parse_exact_quantity,
    split_amount_vnd,
)
from app.features.settlements.calculator import (
    ActiveBatchCandidate,
    IssuedConfirmedAllocationRow,
    ObligationInput,
    SummaryObligationRow,
    compute_debts_summary_data,
    compute_settlement_plan,
)

BACKEND_ROOT = Path(__file__).resolve().parents[1]
UUID7_RE = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")


class TestUuid7Ids(unittest.TestCase):
    def test_uuid7_format_lowercase_version_and_variant(self) -> None:
        uid = uuid7_str()
        self.assertEqual(len(uid), 36)
        self.assertEqual(uid, uid.lower())
        self.assertRegex(uid, UUID7_RE)

    def test_uuid7_monotonic_within_same_millisecond_and_rollover(self) -> None:
        fixed_ns = 1_762_516_800_123_000_000  # fixed millisecond
        with patch("app.core.ids.time.time_ns", return_value=fixed_ns):
            batch = [uuid7_str() for _ in range(5000)]

        self.assertEqual(len(set(batch)), 5000)
        self.assertEqual(batch, sorted(batch))
        for item in batch:
            self.assertRegex(item, UUID7_RE)


class TestUtcTimeUtils(unittest.TestCase):
    def test_to_utc_iso_none_and_utc_now(self) -> None:
        self.assertIsNone(to_utc_iso(None))
        now = utc_now()
        self.assertIsNotNone(now.tzinfo)
        iso = to_utc_iso(now)
        assert iso is not None
        self.assertTrue(iso.endswith("Z"))
        self.assertEqual(len(iso), 20)

    def test_to_utc_iso_converts_non_utc_offset_properly(self) -> None:
        tz_ict = timezone(timedelta(hours=7))
        local_dt = datetime(2026, 11, 7, 19, 30, 5, tzinfo=tz_ict)
        self.assertEqual(to_utc_iso(local_dt), "2026-11-07T12:30:05Z")

        # Midnight date rollover check
        early_ict = datetime(2026, 11, 8, 2, 15, 0, tzinfo=tz_ict)
        self.assertEqual(to_utc_iso(early_ict), "2026-11-07T19:15:00Z")

    def test_naive_datetime_treated_as_utc(self) -> None:
        naive = datetime(2026, 11, 7, 12, 0, 0)
        converted = ensure_utc(naive)
        self.assertEqual(converted.tzinfo, UTC)
        self.assertEqual(to_utc_iso(naive), "2026-11-07T12:00:00Z")


class TestTextNormalizerAndRanking(unittest.TestCase):
    def test_normalize_text_vietnamese_diacritics_and_punctuation(self) -> None:
        self.assertEqual(normalize_text("Cà-phê (sữa)!"), "ca phe sua")
        self.assertEqual(normalize_text("  Đường   phèn 100%!! "), "duong phen 100")
        self.assertEqual(normalize_text("đậu_phộng / Bơ-Đậu"), "dau phong bo dau")
        self.assertEqual(normalize_text("--- *** ---"), "")

    def test_four_tier_search_ranking_hd07(self) -> None:
        self.assertEqual(score_search_match("ca phe den", "ca phe den"), (1, 1.0))
        self.assertEqual(score_search_match("ca phe", "ca phe den da"), (2, 0.95))
        self.assertEqual(score_search_match("phe den", "ca phe den da"), (3, 0.85))

        fuzzy = score_search_match("caphe den", "ca phe den")
        self.assertIsNotNone(fuzzy)
        assert fuzzy is not None
        self.assertEqual(fuzzy[0], 4)
        self.assertGreaterEqual(fuzzy[1], 0.30)
        self.assertEqual(fuzzy[1], trigram_similarity("caphe den", "ca phe den"))

        self.assertIsNone(score_search_match("banh mi thit", "nuoc rua chen"))


class TestVndSplitterInvariants(unittest.TestCase):
    def test_parse_exact_quantity_and_integer_line_total(self) -> None:
        qty_dec, scaled = parse_exact_quantity("1.5")
        self.assertEqual(qty_dec, Decimal("1.5"))
        self.assertEqual(scaled, 15000)
        self.assertEqual(compute_line_total_vnd(20000, scaled), 30000)

    def test_fractional_vnd_line_total_raises_422_non_integer(self) -> None:
        _, scaled = parse_exact_quantity("0.3333")
        with self.assertRaises(AppError) as ctx:
            compute_line_total_vnd(10001, scaled)
        self.assertEqual(ctx.exception.status_code, 422)
        self.assertEqual(ctx.exception.code, "NON_INTEGER_LINE_TOTAL")

    def test_br02_deterministic_ascii_remainder_distribution(self) -> None:
        an = "01930000-0000-7000-8000-000000000001"
        binh = "01930000-0000-7000-8000-000000000002"
        chi = "01930000-0000-7000-8000-000000000003"

        shares = split_amount_vnd(100_000, [chi, an, binh])
        self.assertEqual(
            shares,
            {
                an: 33_334,
                binh: 33_333,
                chi: 33_333,
            },
        )
        self.assertEqual(sum(shares.values()), 100_000)

    def test_duplicate_beneficiary_rejected_with_422(self) -> None:
        an = "01930000-0000-7000-8000-000000000001"
        with self.assertRaises(AppError) as ctx:
            split_amount_vnd(50_000, [an, an.upper()])
        self.assertEqual(ctx.exception.status_code, 422)


class TestCrossNettingCalculator(unittest.TestCase):
    def test_three_party_cycle_and_partial_netting_conservation(self) -> None:
        # Cycle: A->B 50k, B->C 50k, C->A 50k => 0 transfers, COMPLETED_BY_NETTING
        cycle_plan = compute_settlement_plan(
            [
                ObligationInput("o1", "b1", "a", "b", 50_000),
                ObligationInput("o2", "b2", "b", "c", 50_000),
                ObligationInput("o3", "b3", "c", "a", 50_000),
            ]
        )
        self.assertEqual(cycle_plan.transfers, [])
        self.assertEqual(cycle_plan.total_netted_vnd, 150_000)
        self.assertTrue(
            all(p.reserved_vnd == 0 and p.netted_vnd == 50_000 for p in cycle_plan.obligation_plans)
        )

        # 4-party cross-netting conservation
        obs = [
            ObligationInput("o1", "b1", "an", "binh", 100_000),
            ObligationInput("o2", "b2", "binh", "chi", 100_000),
            ObligationInput("o3", "b3", "chi", "an", 40_000),
            ObligationInput("o4", "b4", "mai", "chi", 20_000),
        ]
        plan = compute_settlement_plan(obs)
        self.assertEqual(plan.total_gross_vnd, 260_000)
        self.assertEqual(plan.total_transfer_vnd, 80_000)
        self.assertEqual(plan.total_netted_vnd, 180_000)
        self.assertEqual(
            [(t.payer_id, t.payee_id, t.amount_vnd) for t in plan.transfers],
            [("an", "chi", 60_000), ("mai", "chi", 20_000)],
        )
        ob_by_id = {o.id: o for o in obs}
        for op_item in plan.obligation_plans:
            self.assertEqual(
                op_item.reserved_vnd + op_item.netted_vnd,
                ob_by_id[op_item.obligation_id].remaining_amount_vnd,
            )

    def test_debts_summary_personal_stranger_isolation_and_zero_sum(self) -> None:
        # An belongs ONLY to g_nha_chung (An, Binh, Chi, Mai) + has a DIRECT debt with Binh.
        # Stranger group g_other has X, Y, Z with an ISSUED confirmed indirect transfer.
        obs = [
            # g_nha_chung: O1 An->Binh remaining 40k (after 60k paid on T1 An->Chi),
            # O2 Binh->Chi 100k, O3 Chi->An 40k, O4 Mai->Chi 20k
            SummaryObligationRow("o1", "b1", "an", "binh", 40_000, "RESERVED", 2, "g_nha_chung"),
            SummaryObligationRow("o2", "b2", "binh", "chi", 100_000, "RESERVED", 2, "g_nha_chung"),
            SummaryObligationRow("o3", "b3", "chi", "an", 40_000, "RESERVED", 2, "g_nha_chung"),
            SummaryObligationRow("o4", "b4", "mai", "chi", 20_000, "RESERVED", 2, "g_nha_chung"),
            # Direct OPEN bill: An owes Binh 15k
            SummaryObligationRow("o5", "b5", "an", "binh", 15_000, "OPEN", 1, None),
            # Stranger group obligation (must be excluded in PERSONAL mode!)
            SummaryObligationRow("o_str", "b_str", "stranger_x", "stranger_y", 99_000, "RESERVED", 2, "g_other"),
        ]
        issued_allocs = [
            # g_nha_chung T1 (An->Chi 60k) confirmed against O1 (An->Binh)
            IssuedConfirmedAllocationRow(
                allocated_amount_vnd=60_000,
                payer_id="an",
                payee_id="chi",
                debtor_id="an",
                creditor_id="binh",
                batch_scope="GROUP",
                batch_group_id="g_nha_chung",
                bill_group_id="g_nha_chung",
            ),
            # Stranger group indirect allocation (must NOT leak into An's PERSONAL summary!)
            IssuedConfirmedAllocationRow(
                allocated_amount_vnd=50_000,
                payer_id="stranger_x",
                payee_id="stranger_z",
                debtor_id="stranger_x",
                creditor_id="stranger_y",
                batch_scope="GROUP",
                batch_group_id="g_other",
                bill_group_id="g_other",
            ),
        ]
        batches = [
            ActiveBatchCandidate(
                batch_id="batch_nha_chung",
                scope="GROUP",
                group_id="g_nha_chung",
                status="ISSUED",
                transfers=[("an", "chi", "CONFIRMED"), ("mai", "chi", "UNREPORTED")],
                source_parties=[("an", "binh"), ("binh", "chi"), ("chi", "an"), ("mai", "chi")],
            ),
            ActiveBatchCandidate(
                batch_id="batch_stranger",
                scope="GROUP",
                group_id="g_other",
                status="ISSUED",
                transfers=[("stranger_x", "stranger_z", "CONFIRMED")],
                source_parties=[("stranger_x", "stranger_y")],
            ),
        ]

        res = compute_debts_summary_data(
            current_user_id="an",
            scope="PERSONAL",
            group_id=None,
            counterparty_id=None,
            my_group_ids={"g_nha_chung"},
            initial_user_ids={"an"},
            obligations=obs,
            issued_confirmed_allocs=issued_allocs,
            candidate_batches=batches,
        )

        self.assertNotIn("stranger_x", res.user_ids)
        self.assertNotIn("stranger_y", res.user_ids)
        self.assertNotIn("stranger_z", res.user_ids)
        # Debts solely between other members in the same group (O2: binh->chi, O4: mai->chi)
        # must NOT be added to member_balances in PERSONAL mode.
        self.assertNotIn("mai", res.user_ids)
        self.assertEqual(res.user_ids, ["an", "binh", "chi"])

        # Zero-sum invariant across all returned users in PERSONAL mode (only obligations/allocs involving An):
        # O1 (An->Binh 40k) + O3 (Chi->An 40k) + O5 (An->Binh 15k) + T1 (An->Chi 60k on O1: An->Binh)
        self.assertEqual(res.net_by_user, {"an": -15_000, "binh": 115_000, "chi": -100_000})
        self.assertEqual(sum(res.net_by_user.values()), 0)
        self.assertEqual(res.my_to_pay_vnd, 15_000)
        self.assertEqual(res.my_to_receive_vnd, 0)
        self.assertEqual([b["batch_id"] for b in res.active_batches], ["batch_nha_chung"])

    def test_debts_summary_pair_active_batches_isolation(self) -> None:
        obs = [
            SummaryObligationRow("o_ab", "b_ab", "an", "binh", 70_000, "RESERVED", 2, None),
            SummaryObligationRow("o_ac", "b_ac", "an", "chi", 30_000, "RESERVED", 2, None),
        ]
        batches = [
            # 1) PAIR batch between An and Binh -> MUST be included for PAIR(an, binh)
            ActiveBatchCandidate(
                batch_id="batch_pair_ab",
                scope="PAIR",
                group_id=None,
                status="ISSUED",
                transfers=[("an", "binh", "UNREPORTED")],
                source_parties=[("an", "binh")],
            ),
            # 2) PAIR batch between An and Chi -> MUST be excluded for PAIR(an, binh)
            ActiveBatchCandidate(
                batch_id="batch_pair_ac",
                scope="PAIR",
                group_id=None,
                status="ISSUED",
                transfers=[("an", "chi", "UNREPORTED")],
                source_parties=[("an", "chi")],
            ),
            # 3) GROUP batch involving An and Binh -> MUST be excluded for PAIR(an, binh)
            ActiveBatchCandidate(
                batch_id="batch_group_nc",
                scope="GROUP",
                group_id="g_nha_chung",
                status="ISSUED",
                transfers=[("an", "binh", "UNREPORTED")],
                source_parties=[("an", "binh")],
            ),
        ]

        res = compute_debts_summary_data(
            current_user_id="an",
            scope="PAIR",
            group_id=None,
            counterparty_id="binh",
            my_group_ids={"g_nha_chung"},
            initial_user_ids={"an", "binh"},
            obligations=obs,
            issued_confirmed_allocs=[],
            candidate_batches=batches,
        )

        self.assertEqual(res.user_ids, ["an", "binh"])
        self.assertEqual(res.net_by_user, {"an": -70_000, "binh": 70_000})
        self.assertEqual(res.my_to_pay_vnd, 70_000)
        self.assertEqual(res.my_to_receive_vnd, 0)
        self.assertEqual([b["batch_id"] for b in res.active_batches], ["batch_pair_ab"])


class TestQrPathTraversalAndRedaction(unittest.TestCase):
    def test_qr_path_guard_allows_safe_files_and_blocks_traversal(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            safe = resolve_safe_qr_path("01930000-0000-7000-8000-000000000001.png", base)
            self.assertTrue(safe.is_relative_to(base.resolve()))

            malicious_inputs = [
                "",
                "..",
                "../.env",
                "..\\app\\main.py",
                "/etc/passwd",
                "nested/user.png",
                "user.png\x00.txt",
                "user.exe",
                "C:\\Windows\\win.ini",
            ]
            for bad in malicious_inputs:
                with self.subTest(bad=bad):
                    with self.assertRaises(AppError) as ctx:
                        resolve_safe_qr_path(bad, base)
                    self.assertEqual(ctx.exception.status_code, 422)

    def test_log_redaction_strips_tokens_passwords_and_otps(self) -> None:
        raw = (
            'Auth header Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.abc123xyz '
            'payload={"password": "SecretPassword123", "otp_code": "482910", '
            '"fcm_token": "fcm_secret_999", "account_number": "0123456789"}'
        )
        cleaned = redact_sensitive_text(raw)
        self.assertNotIn("SecretPassword123", cleaned)
        self.assertNotIn("482910", cleaned)
        self.assertNotIn("fcm_secret_999", cleaned)
        self.assertNotIn("0123456789", cleaned)
        self.assertNotIn("eyJhbGciOiJIUzI1NiJ9", cleaned)

        formatter = RedactingFormatter("%(message)s")
        try:
            raise RuntimeError("Failed with password=MySuperSecret123")
        except RuntimeError:
            import sys

            rec = logging.LogRecord(
                name="test",
                level=logging.ERROR,
                pathname=__file__,
                lineno=1,
                msg="Unhandled error",
                args=(),
                exc_info=sys.exc_info(),
            )
            rendered = formatter.format(rec)
            self.assertNotIn("MySuperSecret123", rendered)
            self.assertIn("password=[REDACTED]", rendered)


class TestAlembicChainAndCodebaseHygiene(unittest.TestCase):
    def test_alembic_0001_to_0005_linear_revision_chain(self) -> None:
        versions_dir = BACKEND_ROOT / "alembic" / "versions"
        migration_files = sorted(versions_dir.glob("*.py"))
        self.assertEqual(len(migration_files), 9)

        revisions: dict[str, str | None] = {}
        for mf in migration_files:
            source = mf.read_text(encoding="utf-8")
            tree = ast.parse(source, filename=str(mf))
            rev_val: str | None = None
            down_val: str | None = "UNSET"
            fn_names: set[str] = set()

            for node in tree.body:
                if isinstance(node, ast.FunctionDef):
                    fn_names.add(node.name)
                elif isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name):
                    if node.target.id == "revision" and isinstance(node.value, ast.Constant):
                        rev_val = node.value.value
                    elif node.target.id == "down_revision" and isinstance(
                        node.value, ast.Constant
                    ):
                        down_val = node.value.value
                elif isinstance(node, ast.Assign):
                    for t in node.targets:
                        if isinstance(t, ast.Name):
                            if t.id == "revision" and isinstance(node.value, ast.Constant):
                                rev_val = node.value.value
                            elif t.id == "down_revision" and isinstance(
                                node.value, ast.Constant
                            ):
                                down_val = node.value.value

            self.assertIsNotNone(rev_val, f"Missing revision in {mf.name}")
            self.assertNotEqual(down_val, "UNSET", f"Missing down_revision in {mf.name}")
            self.assertIn("upgrade", fn_names)
            self.assertIn("downgrade", fn_names)
            assert rev_val is not None
            revisions[rev_val] = down_val

        self.assertEqual(
            revisions,
            {
                "0001_initial_schema": None,
                "0002_add_group_description": "0001_initial_schema",
                "0003_search_indexes": "0002_add_group_description",
                "0004_device_tokens": "0003_search_indexes",
                "0005_ledger_qr_claims_hardening": "0004_device_tokens",
                "0006_ratio_currency_support": "0005_ledger_qr_claims_hardening",
                "0007_refresh_trusted_devices": "0006_ratio_currency_support",
                "0008_payer_discount_invite": "0007_refresh_trusted_devices",
                "0009_partial_settlement": "0008_payer_discount_invite",
            },
        )

        m0005_src = (versions_dir / "0005_ledger_qr_claims_hardening.py").read_text(
            encoding="utf-8"
        )
        self.assertIn("netted_amount_vnd", m0005_src)
        self.assertIn("report_note", m0005_src)
        self.assertIn("dispute_reason", m0005_src)

        m0006_src = (versions_dir / "0006_ratio_currency_support.py").read_text(
            encoding="utf-8"
        )
        self.assertIn("currency_code", m0006_src)
        self.assertIn("exchange_rate_to_vnd", m0006_src)
        self.assertIn("split_mode", m0006_src)
        self.assertIn("split_weight", m0006_src)

    def test_no_copy_pasted_iso_or_uuid4_or_qr_key_update_vulnerability(self) -> None:
        app_dir = BACKEND_ROOT / "app"
        for py_file in sorted(app_dir.rglob("*.py")):
            src = py_file.read_text(encoding="utf-8")
            ast.parse(src, filename=str(py_file))
            self.assertNotIn("uuid4(", src, f"Found residual uuid4() in {py_file}")
            self.assertNotIn("def _iso(", src, f"Found duplicate _iso() in {py_file}")

        notif_schemas = (
            app_dir / "features" / "notifications" / "schemas.py"
        ).read_text(encoding="utf-8")
        tree = ast.parse(notif_schemas)
        for node in tree.body:
            if (
                isinstance(node, ast.ClassDef)
                and node.name == "PaymentProfileUpdateRequest"
            ):
                field_names = {
                    stmt.target.id
                    for stmt in node.body
                    if isinstance(stmt, ast.AnnAssign)
                    and isinstance(stmt.target, ast.Name)
                }
                self.assertNotIn("qr_storage_key", field_names)


class TestSmtpEmailAdapter(unittest.TestCase):
    def test_get_email_sender_selects_smtp_in_staging_and_production(self) -> None:
        from app.config import settings
        from app.features.auth.email_adapter import (
            ConsoleEmailAdapter,
            SmtpEmailAdapter,
            get_email_sender,
        )

        with (
            patch.object(settings, "smtp_host", "smtp.example.com"),
            patch.object(settings, "smtp_user", "noreply@example.com"),
            patch.object(settings, "smtp_port", 587),
            patch.object(settings, "smtp_use_tls", True),
            patch.object(settings, "smtp_use_ssl", None),
        ):
            self.assertIsInstance(get_email_sender("development"), ConsoleEmailAdapter)
            self.assertIsInstance(get_email_sender("staging"), SmtpEmailAdapter)
            self.assertIsInstance(get_email_sender("production"), SmtpEmailAdapter)

        with (
            patch.object(settings, "smtp_host", "smtp.example.com"),
            patch.object(settings, "smtp_user", ""),
        ):
            self.assertIsInstance(get_email_sender("staging"), ConsoleEmailAdapter)

    def test_smtp_port_465_uses_smtp_ssl(self) -> None:
        from app.features.auth.email_adapter import SmtpEmailAdapter

        adapter = SmtpEmailAdapter(
            host="smtp.gmail.com",
            port=465,
            user="user@example.com",
            password="secret",
            from_addr="noreply@exma.app",
            use_tls=True,
        )
        with (
            patch("smtplib.SMTP_SSL") as mock_ssl,
            patch("smtplib.SMTP") as mock_smtp,
        ):
            adapter.send_otp(to_email="an@example.com", otp_code="123456", purpose="LOGIN")
            mock_ssl.assert_called_once_with("smtp.gmail.com", 465, timeout=15)
            mock_smtp.assert_not_called()
            client = mock_ssl.return_value.__enter__.return_value
            client.login.assert_called_once_with("user@example.com", "secret")
            client.sendmail.assert_called_once()

    def test_smtp_port_587_uses_starttls(self) -> None:
        from app.features.auth.email_adapter import SmtpEmailAdapter

        adapter = SmtpEmailAdapter(
            host="smtp.gmail.com",
            port=587,
            user="user@example.com",
            password="secret",
            from_addr="noreply@exma.app",
            use_tls=True,
        )
        with (
            patch("smtplib.SMTP_SSL") as mock_ssl,
            patch("smtplib.SMTP") as mock_smtp,
        ):
            adapter.send_otp(to_email="an@example.com", otp_code="654321", purpose="REGISTER")
            mock_smtp.assert_called_once_with("smtp.gmail.com", 587, timeout=15)
            mock_ssl.assert_not_called()
            client = mock_smtp.return_value.__enter__.return_value
            client.starttls.assert_called_once()
            client.login.assert_called_once_with("user@example.com", "secret")
            client.sendmail.assert_called_once()

    def test_smtp_plain_without_tls_skips_starttls(self) -> None:
        from app.features.auth.email_adapter import SmtpEmailAdapter

        adapter = SmtpEmailAdapter(
            host="localhost",
            port=1025,
            user="",
            password="",
            from_addr="noreply@exma.app",
            use_tls=False,
        )
        with (
            patch("smtplib.SMTP_SSL") as mock_ssl,
            patch("smtplib.SMTP") as mock_smtp,
        ):
            adapter.send_otp(to_email="an@example.com", otp_code="111222", purpose="LOGIN")
            mock_smtp.assert_called_once_with("localhost", 1025, timeout=15)
            mock_ssl.assert_not_called()
            client = mock_smtp.return_value.__enter__.return_value
            client.starttls.assert_not_called()
            client.login.assert_not_called()
            client.sendmail.assert_called_once()


class TestValidationErrorFormatting(unittest.TestCase):
    def test_validation_error_strips_body_prefix_and_uses_vietnamese(self) -> None:
        from fastapi.testclient import TestClient

        from app.main import app

        client = TestClient(app)
        resp = client.post(
            "/api/v1/auth/register",
            json={"email": "not-an-email", "password": "123"},
        )
        self.assertEqual(resp.status_code, 422)
        err = resp.json()["error"]
        self.assertEqual(err["code"], "VALIDATION_ERROR")
        self.assertEqual(err["message"], "Dữ liệu đầu vào không hợp lệ.")
        fields = {item["field"]: item["message"] for item in err["field_errors"]}
        self.assertIn("password", fields)
        self.assertNotIn("body.password", fields)
        self.assertIn("ít nhất 8 ký tự", fields["password"])
        self.assertIn("display_name", fields)
        self.assertNotIn("body.display_name", fields)
        self.assertEqual(fields["display_name"], "Trường này là bắt buộc.")


if __name__ == "__main__":
    unittest.main()

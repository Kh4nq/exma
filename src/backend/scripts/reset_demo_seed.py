"""Deterministic demo seed & reset script for Live Demo & Sprint 4 QA (BE11 / BE16).

Usage:
    python scripts/reset_demo_seed.py --reset
    python scripts/reset_demo_seed.py
"""

from __future__ import annotations

import argparse
import os
import struct
import sys
import time
import zlib
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from sqlalchemy import select, text
from sqlalchemy.orm import Session

from app.core.qr_storage import resolve_safe_qr_path
from app.database import SessionLocal
from app.models import (
    Bill,
    BillItem,
    GroupInvitation,
    GroupInviteCode,
    ItemAllocation,
    Notification,
    ObligationLedger,
    PaymentProfile,
    User,
)
from app.seed import (
    AN_ID,
    BINH_ID,
    CHI_ID,
    GROUP_NHA_CHUNG_ID,
    MAI_ID,
    _upsert,
    seed_demo_data,
)

# Deterministic UUIDv7-style IDs for extra BE11 + BE16 Sprint 4 demo fixtures
BILL_COFFEE_1_ID = "01930000-0000-7000-8200-000000000011"
BILL_COFFEE_2_ID = "01930000-0000-7000-8200-000000000012"
BILL_COFFEE_3_ID = "01930000-0000-7000-8200-000000000013"
BILL_CROSS_DEBT_ID = "01930000-0000-7000-8200-000000000014"
BILL_ALT_PAYER_ID = "01930000-0000-7000-8200-000000000015"
BILL_DISCOUNT_FEE_ID = "01930000-0000-7000-8200-000000000016"
BILL_PARTIAL_READY_ID = "01930000-0000-7000-8200-000000000017"

INV_MAI_ID = "01930000-0000-7000-8500-000000000001"
INVITE_CODE_NHA_CHUNG_ID = "01930000-0000-7000-8510-000000000001"
INVITE_CODE_NHA_CHUNG = "EXMA7K9P"

PP_AN_ID = "01930000-0000-7000-8600-000000000001"
PP_BINH_ID = "01930000-0000-7000-8600-000000000002"
PP_CHI_ID = "01930000-0000-7000-8600-000000000003"

_RESET_TABLE_ORDER = [
    "idempotency_records",
    "notifications",
    "device_tokens",
    "payment_receipts",
    "transfer_source_allocations",
    "transfer_items",
    "settlement_batch_sources",
    "settlement_batches",
    "obligation_ledger",
    "claim_submissions",
    "claim_requests",
    "item_allocations",
    "bill_items",
    "bills",
    "debt_reminders",
    "group_invite_codes",
    "group_invitations",
    "group_members",
    "groups",
    "payment_profiles",
    "trusted_devices",
    "refresh_tokens",
    "email_challenges",
    "users",
]


def _resolve_private_qr_dir(qr_dir: Path | None = None) -> Path:
    if qr_dir is not None:
        return qr_dir
    configured = os.getenv("PRIVATE_QR_DIR", "").strip()
    if configured:
        return Path(configured)
    docker_dir = Path("/app/private_qr")
    if Path("/app").exists():
        return docker_dir
    return BACKEND_ROOT / "private_qr"


def _build_valid_png_bytes(width: int = 64, height: int = 64) -> bytes:
    """Generate a valid RGB PNG image without external image dependencies."""

    def _chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", crc)

    # Simple high-contrast checkerboard pattern resembling a QR placeholder
    rows = bytearray()
    for y in range(height):
        rows.append(0)  # filter type 0
        for x in range(width):
            is_dark = ((x // 8) + (y // 8)) % 2 == 0
            val = 30 if is_dark else 245
            rows.extend((val, val, val))

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 2, 0, 0, 0)
    idat = zlib.compress(bytes(rows), level=6)
    return (
        b"\x89PNG\r\n\x1a\n"
        + _chunk(b"IHDR", ihdr)
        + _chunk(b"IDAT", idat)
        + _chunk(b"IEND", b"")
    )


def _write_demo_qr_file(storage_key: str, qr_dir: Path | None = None) -> None:
    base_dir = _resolve_private_qr_dir(qr_dir)
    base_dir.mkdir(parents=True, exist_ok=True)
    target = resolve_safe_qr_path(storage_key, base_dir)
    target.write_bytes(_build_valid_png_bytes())


def reset_database(db: Session, *, qr_dir: Path | None = None) -> None:
    """Clean all application tables and private QR files deterministically."""
    dialect = db.bind.dialect.name if db.bind is not None else ""
    if dialect == "postgresql":
        tables_sql = ", ".join(_RESET_TABLE_ORDER)
        db.execute(text(f"TRUNCATE TABLE {tables_sql} RESTART IDENTITY CASCADE"))
    else:
        for table_name in _RESET_TABLE_ORDER:
            db.execute(text(f"DELETE FROM {table_name}"))
    db.commit()

    base_dir = _resolve_private_qr_dir(qr_dir)
    if base_dir.exists():
        for p in base_dir.iterdir():
            if p.is_file() and p.suffix.lower() in {".png", ".jpg", ".jpeg"}:
                p.unlink(missing_ok=True)


def seed_extended_demo_data(db: Session, *, qr_dir: Path | None = None) -> None:
    """Seed base demo data plus BE11 & BE16 Sprint 4 fixtures.

    Includes:
    - Price-history & cross-debt bills (BE11)
    - Bill with payer_id != owner_id (BE14)
    - Bill with discount_vnd & extra_fee_vnd (BE14)
    - Active 8-char group invite code EXMA7K9P (BE14 / BE-K2)
    - Direct 1-1 debt pair (Mai -> An: 250.000 đ) ready for partial settlement (BE15)
    - Payment profiles + valid PNG QR files for An, Bình, Chi
    """
    seed_demo_data(db)
    db.execute(
        text("UPDATE bills SET subtotal_vnd = total_amount_vnd WHERE subtotal_vnd IS NULL")
    )
    db.flush()

    now = datetime(2026, 11, 9, 9, 0, 0, tzinfo=UTC)
    sprint4_now = datetime(2026, 12, 15, 9, 0, 0, tzinfo=UTC)

    # 1. Price-history bills for "Cà phê đen" across multiple dates & units ("ly" vs "túi")
    coffee_bills = [
        (
            BILL_COFFEE_1_ID,
            "Cà phê sáng thứ Hai",
            "Highlands Coffee",
            date(2026, 11, 2),
            30000,
            "01930000-0000-7000-8210-000000000011",
            "Cà phê đen",
            "ca phe den",
            "ly",
            30000,
            Decimal(1),
            "01930000-0000-7000-8220-000000000011",
        ),
        (
            BILL_COFFEE_2_ID,
            "Cà phê mang đi",
            "Phúc Long",
            date(2026, 11, 5),
            20000,
            "01930000-0000-7000-8210-000000000012",
            "Cà phê đen",
            "ca phe den",
            "ly",
            20000,
            Decimal(1),
            "01930000-0000-7000-8220-000000000012",
        ),
        (
            BILL_COFFEE_3_ID,
            "Mua hạt cà phê rang",
            "Trung Nguyên Legend",
            date(2026, 11, 8),
            120000,
            "01930000-0000-7000-8210-000000000013",
            "Cà phê đen",
            "ca phe den",
            "túi",
            120000,
            Decimal(1),
            "01930000-0000-7000-8220-000000000013",
        ),
    ]
    for (
        bid,
        title,
        merchant,
        pdate,
        total,
        iid,
        iname,
        inorm,
        unit,
        uprice,
        qty,
        aid,
    ) in coffee_bills:
        _upsert(
            db,
            Bill,
            bid,
            owner_id=AN_ID,
            payer_id=AN_ID,
            scope="PERSONAL",
            group_id=None,
            title=title,
            merchant_name=merchant,
            purchase_date=pdate,
            subtotal_vnd=total,
            discount_vnd=0,
            extra_fee_vnd=0,
            total_amount_vnd=total,
            status="CONFIRMED",
            claim_status="NONE",
            version=2,
            content_version=1,
            created_at=now,
            updated_at=now,
            confirmed_at=now,
        )
        db.flush()
        _upsert(
            db,
            BillItem,
            iid,
            bill_id=bid,
            sort_order=0,
            name=iname,
            normalized_name=inorm,
            unit=unit,
            unit_price_vnd=uprice,
            quantity=qty,
            line_total_vnd=total,
            category_code="FOOD_DRINK",
        )
        db.flush()
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id=iid,
            beneficiary_id=AN_ID,
            share_amount_vnd=total,
        )

    # 2. Cross-debt bill: Bình paid 120.000đ for group "Nhà chung" (An 60k, Chi 60k)
    _upsert(
        db,
        Bill,
        BILL_CROSS_DEBT_ID,
        owner_id=BINH_ID,
        payer_id=BINH_ID,
        scope="GROUP",
        group_id=GROUP_NHA_CHUNG_ID,
        title="Đồ gia dụng nhà chung",
        merchant_name="Bách Hóa Xanh",
        purchase_date=date(2026, 11, 8),
        subtotal_vnd=120000,
        discount_vnd=0,
        extra_fee_vnd=0,
        total_amount_vnd=120000,
        status="CONFIRMED",
        claim_status="NONE",
        version=2,
        content_version=1,
        created_at=now,
        updated_at=now,
        confirmed_at=now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000014",
        bill_id=BILL_CROSS_DEBT_ID,
        sort_order=0,
        name="Nước giặt & giấy ăn",
        normalized_name="nuoc giat giay an",
        unit="bộ",
        unit_price_vnd=120000,
        quantity=Decimal(1),
        line_total_vnd=120000,
        category_code="UTILITIES",
    )
    db.flush()
    for aid, uid, share in [
        ("01930000-0000-7000-8220-000000000014", AN_ID, 60000),
        ("01930000-0000-7000-8220-000000000015", CHI_ID, 60000),
    ]:
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id="01930000-0000-7000-8210-000000000014",
            beneficiary_id=uid,
            share_amount_vnd=share,
        )
    for oid, debtor_id, amt in [
        ("01930000-0000-7000-8400-000000000003", AN_ID, 60000),
        ("01930000-0000-7000-8400-000000000004", CHI_ID, 60000),
    ]:
        _upsert(
            db,
            ObligationLedger,
            oid,
            bill_id=BILL_CROSS_DEBT_ID,
            debtor_id=debtor_id,
            creditor_id=BINH_ID,
            original_amount_vnd=amt,
            paid_settled_vnd=0,
            netted_settled_vnd=0,
            remaining_amount_vnd=amt,
            reserved_amount_vnd=0,
            status="OPEN",
            version=1,
        )

    # 3. Sprint 4 (BE14): Bill with payer_id != owner_id (An creates, Chi pays 150.000đ)
    _upsert(
        db,
        Bill,
        BILL_ALT_PAYER_ID,
        owner_id=AN_ID,
        payer_id=CHI_ID,
        scope="GROUP",
        group_id=GROUP_NHA_CHUNG_ID,
        title="Trà sữa team chiều",
        merchant_name="KOI Thé",
        purchase_date=date(2026, 12, 14),
        subtotal_vnd=150000,
        discount_vnd=0,
        extra_fee_vnd=0,
        total_amount_vnd=150000,
        status="CONFIRMED",
        claim_status="NONE",
        version=2,
        content_version=1,
        created_at=sprint4_now,
        updated_at=sprint4_now,
        confirmed_at=sprint4_now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000015",
        bill_id=BILL_ALT_PAYER_ID,
        sort_order=0,
        name="Trà sữa hoàng kim",
        normalized_name="tra sua hoang kim",
        unit="ly",
        unit_price_vnd=50000,
        quantity=Decimal(3),
        line_total_vnd=150000,
        category_code="FOOD_DRINK",
    )
    db.flush()
    for aid, uid in [
        ("01930000-0000-7000-8220-000000000016", AN_ID),
        ("01930000-0000-7000-8220-000000000017", BINH_ID),
        ("01930000-0000-7000-8220-000000000018", CHI_ID),
    ]:
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id="01930000-0000-7000-8210-000000000015",
            beneficiary_id=uid,
            share_amount_vnd=50000,
        )
    for oid, debtor_id in [
        ("01930000-0000-7000-8400-000000000005", AN_ID),
        ("01930000-0000-7000-8400-000000000006", BINH_ID),
    ]:
        _upsert(
            db,
            ObligationLedger,
            oid,
            bill_id=BILL_ALT_PAYER_ID,
            debtor_id=debtor_id,
            creditor_id=CHI_ID,
            original_amount_vnd=50000,
            paid_settled_vnd=0,
            netted_settled_vnd=0,
            remaining_amount_vnd=50000,
            reserved_amount_vnd=0,
            status="OPEN",
            version=1,
        )

    # 4. Sprint 4 (BE14): Bill with discount_vnd (45k) & extra_fee_vnd (15k) -> net 270k (90k each)
    _upsert(
        db,
        Bill,
        BILL_DISCOUNT_FEE_ID,
        owner_id=AN_ID,
        payer_id=AN_ID,
        scope="GROUP",
        group_id=GROUP_NHA_CHUNG_ID,
        title="BBQ cuối tuần có voucher",
        merchant_name="Gogi House",
        purchase_date=date(2026, 12, 15),
        subtotal_vnd=300000,
        discount_vnd=45000,
        extra_fee_vnd=15000,
        total_amount_vnd=270000,
        status="CONFIRMED",
        claim_status="NONE",
        version=2,
        content_version=1,
        created_at=sprint4_now,
        updated_at=sprint4_now,
        confirmed_at=sprint4_now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000016",
        bill_id=BILL_DISCOUNT_FEE_ID,
        sort_order=0,
        name="Combo thịt nướng",
        normalized_name="combo thit nuong",
        unit="combo",
        unit_price_vnd=300000,
        quantity=Decimal(1),
        line_total_vnd=300000,
        category_code="FOOD_DRINK",
    )
    db.flush()
    for aid, uid in [
        ("01930000-0000-7000-8220-000000000019", AN_ID),
        ("01930000-0000-7000-8220-000000000020", BINH_ID),
        ("01930000-0000-7000-8220-000000000021", CHI_ID),
    ]:
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id="01930000-0000-7000-8210-000000000016",
            beneficiary_id=uid,
            share_amount_vnd=100000,
        )
    for oid, debtor_id in [
        ("01930000-0000-7000-8400-000000000007", BINH_ID),
        ("01930000-0000-7000-8400-000000000008", CHI_ID),
    ]:
        _upsert(
            db,
            ObligationLedger,
            oid,
            bill_id=BILL_DISCOUNT_FEE_ID,
            debtor_id=debtor_id,
            creditor_id=AN_ID,
            original_amount_vnd=90000,
            paid_settled_vnd=0,
            netted_settled_vnd=0,
            remaining_amount_vnd=90000,
            reserved_amount_vnd=0,
            status="OPEN",
            version=1,
        )

    # 5. Sprint 4 (BE15): Direct 1-1 pair (Mai owes An 250.000đ) ready for partial settlement
    _upsert(
        db,
        Bill,
        BILL_PARTIAL_READY_ID,
        owner_id=AN_ID,
        payer_id=AN_ID,
        scope="DIRECT",
        group_id=None,
        title="Lẩu hải sản đôi bạn",
        merchant_name="Kichi-Kichi",
        purchase_date=date(2026, 12, 15),
        subtotal_vnd=500000,
        discount_vnd=0,
        extra_fee_vnd=0,
        total_amount_vnd=500000,
        status="CONFIRMED",
        claim_status="NONE",
        version=2,
        content_version=1,
        created_at=sprint4_now,
        updated_at=sprint4_now,
        confirmed_at=sprint4_now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000017",
        bill_id=BILL_PARTIAL_READY_ID,
        sort_order=0,
        name="Set lẩu hải sản",
        normalized_name="set lau hai san",
        unit="set",
        unit_price_vnd=500000,
        quantity=Decimal(1),
        line_total_vnd=500000,
        category_code="FOOD_DRINK",
    )
    db.flush()
    for aid, uid in [
        ("01930000-0000-7000-8220-000000000022", AN_ID),
        ("01930000-0000-7000-8220-000000000023", MAI_ID),
    ]:
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id="01930000-0000-7000-8210-000000000017",
            beneficiary_id=uid,
            share_amount_vnd=250000,
        )
    _upsert(
        db,
        ObligationLedger,
        "01930000-0000-7000-8400-000000000009",
        bill_id=BILL_PARTIAL_READY_ID,
        debtor_id=MAI_ID,
        creditor_id=AN_ID,
        original_amount_vnd=250000,
        paid_settled_vnd=0,
        netted_settled_vnd=0,
        remaining_amount_vnd=250000,
        reserved_amount_vnd=0,
        status="OPEN",
        version=1,
    )

    # 6. PaymentProfile + real PNG QR files for An, Bình & Chi
    _write_demo_qr_file("an_qr.png", qr_dir)
    _write_demo_qr_file("binh_qr.png", qr_dir)
    _write_demo_qr_file("chi_qr.png", qr_dir)
    for pp_id, uid, bank, acct, holder, qr_key in [
        (PP_AN_ID, AN_ID, "Vietcombank", "0123456789", "NGUYEN VAN AN", "an_qr.png"),
        (PP_BINH_ID, BINH_ID, "Techcombank", "9876543210", "TRAN THI BINH", "binh_qr.png"),
        (PP_CHI_ID, CHI_ID, "MB Bank", "0901234567", "LE MINH CHI", "chi_qr.png"),
    ]:
        _upsert(
            db,
            PaymentProfile,
            pp_id,
            user_id=uid,
            bank_name=bank,
            account_number=acct,
            account_holder=holder,
            qr_storage_key=qr_key,
            version=1,
            updated_at=sprint4_now,
        )

    # 7. Pending group invitation for Mai + active 8-char GroupInviteCode (BE14 / BE-K2)
    _upsert(
        db,
        GroupInvitation,
        INV_MAI_ID,
        group_id=GROUP_NHA_CHUNG_ID,
        inviter_id=CHI_ID,
        invitee_user_id=MAI_ID,
        status="PENDING",
        created_at=now,
    )
    invite_expiry = max(datetime.now(UTC), sprint4_now) + timedelta(days=30)
    _upsert(
        db,
        GroupInviteCode,
        INVITE_CODE_NHA_CHUNG_ID,
        group_id=GROUP_NHA_CHUNG_ID,
        code=INVITE_CODE_NHA_CHUNG,
        created_by=CHI_ID,
        expires_at=invite_expiry,
        created_at=sprint4_now,
    )

    # 8. Sample notifications
    sample_notifications = [
        (
            "01930000-0000-7000-8700-000000000001",
            MAI_ID,
            "GROUP_INVITATION_RECEIVED",
            "INVITATION",
            INV_MAI_ID,
            f"seed_inv:{INV_MAI_ID}",
            "Lời mời vào nhóm Nhà chung",
            "Chi đã mời bạn tham gia nhóm Nhà chung.",
            False,
        ),
        (
            "01930000-0000-7000-8700-000000000002",
            CHI_ID,
            "CLAIM_REQUEST_OPENED",
            "CLAIM_REQUEST",
            "01930000-0000-7000-8300-000000000001",
            "seed_claim:01930000-0000-7000-8300-000000000001",
            "Mở chọn món hóa đơn Bữa tối cuối tuần",
            "An đã mở yêu cầu chọn phần dùng cho hóa đơn Bữa tối cuối tuần.",
            False,
        ),
        (
            "01930000-0000-7000-8700-000000000003",
            AN_ID,
            "BILL_CONFIRMED",
            "BILL",
            BILL_CROSS_DEBT_ID,
            f"seed_bill:{BILL_CROSS_DEBT_ID}",
            "Hóa đơn mới đã chốt",
            "Bình đã chốt hóa đơn Đồ gia dụng nhà chung (120.000 đ).",
            True,
        ),
        (
            "01930000-0000-7000-8700-000000000004",
            CHI_ID,
            "BILL_CONFIRMED",
            "BILL",
            BILL_ALT_PAYER_ID,
            f"seed_bill:{BILL_ALT_PAYER_ID}:{CHI_ID}",
            "Có hóa đơn mới được xác nhận",
            'Hóa đơn "Trà sữa team chiều" đã được xác nhận.',
            False,
        ),
    ]
    for nid, uid, etype, rtype, rid, dedup, title, body_txt, is_read in sample_notifications:
        _upsert(
            db,
            Notification,
            nid,
            user_id=uid,
            event_type=etype,
            resource_type=rtype,
            resource_id=rid,
            event_dedup_key=dedup,
            title=title,
            body=body_txt,
            is_read=is_read,
            created_at=sprint4_now,
        )

    db.commit()


def main() -> None:
    parser = argparse.ArgumentParser(description="Reset and seed deterministic ExMa demo data.")
    parser.add_argument(
        "--reset",
        action="store_true",
        help="Truncate all tables and clear private QR files before seeding.",
    )
    args = parser.parse_args()

    t0 = time.perf_counter()
    with SessionLocal() as db:
        if args.reset:
            reset_database(db)
        seed_extended_demo_data(db)
        users_count = len(db.scalars(select(User)).all())
        bills_count = len(db.scalars(select(Bill)).all())
        qr_count = len(db.scalars(select(PaymentProfile)).all())
        invite_code_count = len(db.scalars(select(GroupInviteCode)).all())
        notif_count = len(db.scalars(select(Notification)).all())

    elapsed = round(time.perf_counter() - t0, 3)
    print(
        f"Demo seed complete ({'RESET+' if args.reset else ''}SEED) in {elapsed}s: "
        f"{users_count} users, {bills_count} bills, {qr_count} payment_profiles, "
        f"{invite_code_count} invite_codes, {notif_count} notifications."
    )


if __name__ == "__main__":
    main()

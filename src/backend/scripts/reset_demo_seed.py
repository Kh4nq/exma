"""Deterministic demo seed & reset script for Live Demo (BE11).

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
from datetime import UTC, date, datetime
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

PRIVATE_QR_DIR = Path(os.getenv("PRIVATE_QR_DIR", "/app/private_qr"))

# Deterministic UUIDv7-style IDs for extra BE11 demo fixtures
BILL_COFFEE_1_ID = "01930000-0000-7000-8200-000000000011"
BILL_COFFEE_2_ID = "01930000-0000-7000-8200-000000000012"
BILL_COFFEE_3_ID = "01930000-0000-7000-8200-000000000013"
BILL_CROSS_DEBT_ID = "01930000-0000-7000-8200-000000000014"

INV_MAI_ID = "01930000-0000-7000-8500-000000000001"
PP_AN_ID = "01930000-0000-7000-8600-000000000001"
PP_BINH_ID = "01930000-0000-7000-8600-000000000002"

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
    "group_invitations",
    "group_members",
    "groups",
    "payment_profiles",
    "email_challenges",
    "users",
]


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


def _write_demo_qr_file(storage_key: str) -> None:
    PRIVATE_QR_DIR.mkdir(parents=True, exist_ok=True)
    target = resolve_safe_qr_path(storage_key, PRIVATE_QR_DIR)
    target.write_bytes(_build_valid_png_bytes())


def reset_database(db: Session) -> None:
    """Clean all application tables and private QR files deterministically."""
    dialect = db.bind.dialect.name if db.bind is not None else ""
    if dialect == "postgresql":
        tables_sql = ", ".join(_RESET_TABLE_ORDER)
        db.execute(text(f"TRUNCATE TABLE {tables_sql} RESTART IDENTITY CASCADE"))
    else:
        for table_name in _RESET_TABLE_ORDER:
            db.execute(text(f"DELETE FROM {table_name}"))
    db.commit()

    if PRIVATE_QR_DIR.exists():
        for p in PRIVATE_QR_DIR.iterdir():
            if p.is_file() and p.suffix.lower() in {".png", ".jpg", ".jpeg"}:
                p.unlink(missing_ok=True)


def seed_extended_demo_data(db: Session) -> None:
    """Seed base demo data plus BE11 price-history, cross-debt, QR, invite, and notification fixtures."""
    seed_demo_data(db)
    now = datetime(2026, 11, 9, 9, 0, 0, tzinfo=UTC)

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
            status="OPEN",
            version=1,
        )

    # 3. PaymentProfile + real PNG QR files for An & Bình
    _write_demo_qr_file("an_qr.png")
    _write_demo_qr_file("binh_qr.png")
    for pp_id, uid, bank, acct, holder, qr_key in [
        (PP_AN_ID, AN_ID, "Vietcombank", "0123456789", "NGUYEN VAN AN", "an_qr.png"),
        (PP_BINH_ID, BINH_ID, "Techcombank", "9876543210", "TRAN THI BINH", "binh_qr.png"),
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
            updated_at=now,
        )

    # 4. Pending group invitation for Mai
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

    # 5. Sample notifications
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
            created_at=now,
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
        notif_count = len(db.scalars(select(Notification)).all())

    elapsed = round(time.perf_counter() - t0, 3)
    print(
        f"Demo seed complete ({'RESET+' if args.reset else ''}SEED) in {elapsed}s: "
        f"{users_count} users, {bills_count} bills, {qr_count} payment_profiles, "
        f"{notif_count} notifications."
    )


if __name__ == "__main__":
    main()

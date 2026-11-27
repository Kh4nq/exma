"""Idempotent demo seed data matching HD01 Section 7 & HD03 fixtures."""

from datetime import date, datetime, timezone
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import SessionLocal
from app.features.auth.service import make_password_hash
from app.models import (
    Bill,
    BillItem,
    ClaimRequest,
    Group,
    GroupMember,
    ItemAllocation,
    ObligationLedger,
    User,
)

AN_ID = "01930000-0000-7000-8000-000000000001"
BINH_ID = "01930000-0000-7000-8000-000000000002"
CHI_ID = "01930000-0000-7000-8000-000000000003"
MAI_ID = "01930000-0000-7000-8000-000000000004"

GROUP_NHA_CHUNG_ID = "01930000-0000-7000-8100-000000000001"

BILL_H01_ID = "01930000-0000-7000-8200-000000000001"
BILL_H02_ID = "01930000-0000-7000-8200-000000000002"
BILL_H05_ID = "01930000-0000-7000-8200-000000000005"

DEMO_PASSWORD_PLAIN = "ExMaDemo@123"
_LEGACY_PLACEHOLDER = "demo_pbkdf2_placeholder_replace_in_be2"


def _upsert(db: Session, model: type, pk: str, **fields) -> None:
    if db.get(model, pk) is None:
        db.add(model(id=pk, **fields))


def seed_demo_data(db: Session) -> None:
    now = datetime(2026, 11, 7, 12, 0, 0, tzinfo=timezone.utc)
    demo_hash = make_password_hash(DEMO_PASSWORD_PLAIN)

    # 1. Users (HD01 Section 7)
    for uid, email, name in [
        (AN_ID, "an@example.com", "An"),
        (BINH_ID, "binh@example.com", "Bình"),
        (CHI_ID, "chi@example.com", "Chi"),
        (MAI_ID, "mai@example.com", "Mai"),
    ]:
        existing = db.get(User, uid)
        if existing is None:
            db.add(
                User(
                    id=uid,
                    email=email,
                    display_name=name,
                    password_hash=demo_hash,
                    is_verified=True,
                )
            )
        elif existing.password_hash == _LEGACY_PLACEHOLDER:
            existing.password_hash = demo_hash
    db.flush()

    # 2. Group "Nhà chung" (Chi OWNER; An & Bình MEMBER)
    _upsert(
        db,
        Group,
        GROUP_NHA_CHUNG_ID,
        name="Nhà chung",
        owner_id=CHI_ID,
    )
    db.flush()

    for gm_id, uid, role in [
        ("01930000-0000-7000-8110-000000000001", CHI_ID, "OWNER"),
        ("01930000-0000-7000-8110-000000000002", AN_ID, "MEMBER"),
        ("01930000-0000-7000-8110-000000000003", BINH_ID, "MEMBER"),
    ]:
        _upsert(
            db,
            GroupMember,
            gm_id,
            group_id=GROUP_NHA_CHUNG_ID,
            user_id=uid,
            role=role,
            joined_at=now,
        )
    db.flush()

    # 3. Bill H01: "Bữa tối nhà mình" (CONFIRMED, 360.000đ)
    _upsert(
        db,
        Bill,
        BILL_H01_ID,
        owner_id=AN_ID,
        payer_id=AN_ID,
        scope="GROUP",
        group_id=GROUP_NHA_CHUNG_ID,
        title="Bữa tối nhà mình",
        merchant_name="Quán Nhà",
        purchase_date=date(2026, 11, 7),
        total_amount_vnd=360000,
        status="CONFIRMED",
        claim_status="NONE",
        version=2,
        content_version=1,
        created_at=now,
        updated_at=now,
        confirmed_at=datetime(2026, 11, 7, 12, 10, 0, tzinfo=timezone.utc),
    )
    db.flush()

    h01_items = [
        ("01930000-0000-7000-8210-000000000001", 0, "Pizza", "pizza", "phần", 180000, Decimal("1"), 180000),
        ("01930000-0000-7000-8210-000000000002", 1, "Mì", "mi", "phần", 120000, Decimal("1"), 120000),
        ("01930000-0000-7000-8210-000000000003", 2, "Nước", "nuoc", "ly", 20000, Decimal("3"), 60000),
    ]
    for iid, idx, name, norm, unit, price, qty, total in h01_items:
        _upsert(
            db,
            BillItem,
            iid,
            bill_id=BILL_H01_ID,
            sort_order=idx,
            name=name,
            normalized_name=norm,
            unit=unit,
            unit_price_vnd=price,
            quantity=qty,
            line_total_vnd=total,
            category_code="FOOD_DRINK",
        )
    db.flush()

    allocations = [
        ("01930000-0000-7000-8220-000000000001", "01930000-0000-7000-8210-000000000001", AN_ID, 60000),
        ("01930000-0000-7000-8220-000000000002", "01930000-0000-7000-8210-000000000001", BINH_ID, 60000),
        ("01930000-0000-7000-8220-000000000003", "01930000-0000-7000-8210-000000000001", CHI_ID, 60000),
        ("01930000-0000-7000-8220-000000000004", "01930000-0000-7000-8210-000000000002", BINH_ID, 120000),
        ("01930000-0000-7000-8220-000000000005", "01930000-0000-7000-8210-000000000003", AN_ID, 30000),
        ("01930000-0000-7000-8220-000000000006", "01930000-0000-7000-8210-000000000003", CHI_ID, 30000),
    ]
    for aid, iid, bid, share in allocations:
        _upsert(
            db,
            ItemAllocation,
            aid,
            bill_item_id=iid,
            beneficiary_id=bid,
            share_amount_vnd=share,
        )

    for oid, debtor_id, amt in [
        ("01930000-0000-7000-8400-000000000001", BINH_ID, 180000),
        ("01930000-0000-7000-8400-000000000002", CHI_ID, 90000),
    ]:
        _upsert(
            db,
            ObligationLedger,
            oid,
            bill_id=BILL_H01_ID,
            debtor_id=debtor_id,
            creditor_id=AN_ID,
            original_amount_vnd=amt,
            paid_settled_vnd=0,
            netted_settled_vnd=0,
            remaining_amount_vnd=amt,
            status="OPEN",
            version=1,
        )

    # 4. Bill H02: "Bữa tối cuối tuần" (DRAFT, COLLECTING)
    _upsert(
        db,
        Bill,
        BILL_H02_ID,
        owner_id=AN_ID,
        payer_id=AN_ID,
        scope="GROUP",
        group_id=GROUP_NHA_CHUNG_ID,
        title="Bữa tối cuối tuần",
        merchant_name="Lẩu Nấm",
        purchase_date=date(2026, 11, 8),
        total_amount_vnd=240000,
        status="DRAFT",
        claim_status="COLLECTING",
        version=1,
        content_version=1,
        created_at=now,
        updated_at=now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000004",
        bill_id=BILL_H02_ID,
        sort_order=0,
        name="Nồi lẩu lớn",
        normalized_name="noi lau lon",
        unit="nồi",
        unit_price_vnd=240000,
        quantity=Decimal("1"),
        line_total_vnd=240000,
        category_code="FOOD_DRINK",
    )
    _upsert(
        db,
        ClaimRequest,
        "01930000-0000-7000-8300-000000000001",
        bill_id=BILL_H02_ID,
        bill_content_version=1,
        status="OPEN",
    )

    # 5. Bill H05: "Nháp đi chợ" (DRAFT, PERSONAL, 500.000đ)
    _upsert(
        db,
        Bill,
        BILL_H05_ID,
        owner_id=AN_ID,
        payer_id=AN_ID,
        scope="PERSONAL",
        group_id=None,
        title="Nháp đi chợ",
        merchant_name="Siêu thị Co.op",
        purchase_date=date(2026, 11, 9),
        total_amount_vnd=500000,
        status="DRAFT",
        claim_status="NONE",
        version=1,
        content_version=1,
        created_at=now,
        updated_at=now,
    )
    db.flush()
    _upsert(
        db,
        BillItem,
        "01930000-0000-7000-8210-000000000005",
        bill_id=BILL_H05_ID,
        sort_order=0,
        name="Thực phẩm tuần",
        normalized_name="thuc pham tuan",
        unit="gói",
        unit_price_vnd=500000,
        quantity=Decimal("1"),
        line_total_vnd=500000,
        category_code="GROCERIES",
    )
    _upsert(
        db,
        ItemAllocation,
        "01930000-0000-7000-8220-000000000007",
        bill_item_id="01930000-0000-7000-8210-000000000005",
        beneficiary_id=AN_ID,
        share_amount_vnd=500000,
    )

    db.commit()


if __name__ == "__main__":
    with SessionLocal() as session:
        seed_demo_data(session)
        user_count = len(session.scalars(select(User)).all())
        bill_count = len(session.scalars(select(Bill)).all())
        print(f"Seeded successfully: {user_count} users, {bill_count} bills.")

"""Deterministic VND splitter and ExactQuantity calculator matching FE."""

from __future__ import annotations

import re
import unicodedata
from decimal import Decimal

from app.core.envelope import AppError

_QTY_RE = re.compile(r"^\d{1,8}(?:\.\d{1,4})?$")
_ID_RE = re.compile(r"^[a-z0-9_-]+$")
_INT64_MAX = 9_223_372_036_854_775_807


def normalize_text(value: str) -> str:
    """Lowercase and strip Vietnamese diacritics for normalized_name."""
    text = value.strip().lower().replace("đ", "d")
    decomposed = unicodedata.normalize("NFD", text)
    stripped = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    return " ".join(stripped.split())


def normalize_beneficiary_id(value: str) -> str:
    """Normalize beneficiary ID to lowercase ASCII matching bill_splitter.dart."""
    uid = value.strip().lower()
    if not _ID_RE.match(uid):
        raise AppError(
            status_code=400,
            code="INVALID_BENEFICIARY_ID",
            message=f"ID người hưởng không hợp lệ: {value}",
        )
    return uid


def parse_exact_quantity(raw_qty: str) -> tuple[Decimal, int]:
    """Parse quantity string into (Decimal, scaled_10000_int).

    Matches ExactQuantity.parse() in exact_quantity.dart.
    """
    value = raw_qty.strip()
    if not _QTY_RE.match(value):
        raise AppError(
            status_code=400,
            code="INVALID_QUANTITY",
            message=f"Số lượng không hợp lệ (tối đa 8 chữ số nguyên, 4 chữ số thập phân): {raw_qty}",
        )
    parts = value.split(".")
    whole = int(parts[0])
    frac = int((parts[1] if len(parts) > 1 else "").ljust(4, "0"))
    scaled = whole * 10_000 + frac
    if scaled <= 0:
        raise AppError(
            status_code=400,
            code="INVALID_QUANTITY",
            message="Số lượng phải lớn hơn 0.",
        )
    return Decimal(value), scaled


def compute_line_total_vnd(unit_price_vnd: int, scaled_qty: int) -> int:
    """Compute exact integer VND line total, rejecting fractional VND."""
    if unit_price_vnd < 0:
        raise AppError(
            status_code=400,
            code="INVALID_UNIT_PRICE",
            message="Đơn giá không được âm.",
        )
    product = scaled_qty * unit_price_vnd
    if product % 10_000 != 0:
        raise AppError(
            status_code=400,
            code="NON_INTEGER_LINE_TOTAL",
            message="Thành tiền (đơn giá × số lượng) phải là số nguyên VND.",
        )
    total = product // 10_000
    if total > _INT64_MAX:
        raise AppError(
            status_code=400,
            code="AMOUNT_OVERFLOW",
            message="Thành tiền vượt quá giới hạn int64.",
        )
    return total


def split_amount_vnd(line_total_vnd: int, beneficiary_ids: list[str]) -> dict[str, int]:
    """Split line_total_vnd deterministically across sorted ASCII beneficiary IDs.

    Remainder r (line_total_vnd % n) is distributed +1 VND to the first r IDs
    sorted in ascending ASCII order, matching splitAmountVnd() in bill_splitter.dart.
    """
    if line_total_vnd < 0:
        raise AppError(
            status_code=400,
            code="INVALID_AMOUNT",
            message="Số tiền chia không được âm.",
        )
    if not beneficiary_ids:
        return {}

    ids = sorted(normalize_beneficiary_id(bid) for bid in beneficiary_ids)
    if len(set(ids)) != len(ids):
        raise AppError(
            status_code=400,
            code="DUPLICATE_BENEFICIARY",
            message="Danh sách người hưởng trong một dòng bị trùng lặp.",
        )

    n = len(ids)
    base, rem = divmod(line_total_vnd, n)
    return {
        bid: base + (1 if idx < rem else 0)
        for idx, bid in enumerate(ids)
    }

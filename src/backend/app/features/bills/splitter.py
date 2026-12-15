"""Deterministic VND splitter, ExactQuantity calculator & text normalizer (HD03, HD07)."""

from __future__ import annotations

import re
import unicodedata
from decimal import Decimal

from app.core.errors import AppError

_QTY_RE = re.compile(r"^\d{1,8}(?:\.\d{1,4})?$")
_ID_RE = re.compile(r"^[a-z0-9_-]+$")
_NON_ALNUM_RE = re.compile(r"[^a-z0-9]+")
_INT64_MAX = 9_223_372_036_854_775_807


def normalize_text(value: str) -> str:
    """Canonical Vietnamese text normalizer per HD07 §1.1.

    1. Map đ/Đ -> d and lowercase.
    2. NFKD decompose and strip combining diacritics ('Mn').
    3. Replace all non-[a-z0-9] characters with spaces and collapse whitespace.
    """
    if not value:
        return ""
    text = value.replace("Đ", "d").replace("đ", "d").lower()
    decomposed = unicodedata.normalize("NFKD", text)
    stripped = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    return _NON_ALNUM_RE.sub(" ", stripped).strip()


def normalize_beneficiary_id(value: str) -> str:
    """Normalize beneficiary ID to lowercase ASCII matching bill_splitter.dart."""
    uid = value.strip().lower()
    if not _ID_RE.match(uid):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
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
            status_code=422,
            code="VALIDATION_ERROR",
            message=(
                "Số lượng không hợp lệ (tối đa 8 chữ số nguyên, 4 chữ số thập phân): "
                f"{raw_qty}"
            ),
        )
    parts = value.split(".")
    whole = int(parts[0])
    frac = int((parts[1] if len(parts) > 1 else "").ljust(4, "0"))
    scaled = whole * 10_000 + frac
    if scaled <= 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Số lượng phải lớn hơn 0.",
        )
    return Decimal(value), scaled


def compute_line_total_vnd(unit_price_vnd: int, scaled_qty: int) -> int:
    """Compute exact integer VND line total, rejecting fractional VND (HD03 §1.1)."""
    if unit_price_vnd < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Đơn giá không được âm.",
        )
    product = scaled_qty * unit_price_vnd
    if product % 10_000 != 0:
        raise AppError(
            status_code=422,
            code="NON_INTEGER_LINE_TOTAL",
            message="Thành tiền (đơn giá × số lượng) phải là số nguyên VND.",
        )
    total = product // 10_000
    if total > _INT64_MAX:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Thành tiền vượt quá giới hạn int64.",
        )
    return total


def split_amount_vnd(
    line_total_vnd: int,
    beneficiary_ids: list[str],
    *,
    split_mode: str = "EQUAL",
    beneficiary_weights: dict[str, int] | None = None,
) -> dict[str, int]:
    """Split line_total_vnd deterministically across sorted ASCII beneficiary IDs.

    Modes:
    - EQUAL (BR-02): remainder (line_total_vnd % n) goes +1 VND to first r ascending IDs.
    - PERCENT: positive integer weights summing to exactly 100, Largest Remainder + ASCII ID tie-breaker.
    - RATIO: positive integer weights (sum >= 1), Largest Remainder + ASCII ID tie-breaker.
    """
    if line_total_vnd < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Số tiền chia không được âm.",
        )
    if not beneficiary_ids:
        return {}

    ids = sorted(normalize_beneficiary_id(bid) for bid in beneficiary_ids)
    if len(set(ids)) != len(ids):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Danh sách người hưởng trong một dòng bị trùng lặp.",
        )

    mode = split_mode.strip().upper()
    if mode == "EQUAL":
        n = len(ids)
        base, rem = divmod(line_total_vnd, n)
        return {
            bid: base + (1 if idx < rem else 0)
            for idx, bid in enumerate(ids)
        }

    if mode not in ("PERCENT", "RATIO"):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=f"Kiểu chia tiền không hợp lệ: {split_mode}",
        )

    raw_weights = beneficiary_weights or {}
    norm_weights: dict[str, int] = {}
    for k, v in raw_weights.items():
        nk = normalize_beneficiary_id(k)
        if isinstance(v, bool) or not isinstance(v, int) or v <= 0:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Tỷ lệ / phần trăm của mỗi người hưởng phải là số nguyên dương.",
            )
        norm_weights[nk] = v

    if set(norm_weights.keys()) != set(ids):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Cần nhập đầy đủ tỷ lệ / phần trăm dương cho đúng danh sách người hưởng.",
        )

    total_weight = sum(norm_weights[bid] for bid in ids)
    if mode == "PERCENT" and total_weight != 100:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=f"Tổng phần trăm chia phải bằng 100% (hiện tại là {total_weight}%).",
        )

    floors: dict[str, int] = {}
    remainders: dict[str, int] = {}
    for bid in ids:
        num = line_total_vnd * norm_weights[bid]
        floors[bid] = num // total_weight
        remainders[bid] = num % total_weight

    leftover = line_total_vnd - sum(floors.values())
    ranked = sorted(ids, key=lambda bid: (-remainders[bid], bid))
    for bid in ranked[:leftover]:
        floors[bid] += 1

    return {bid: floors[bid] for bid in ids}


def _validate_non_negative_int64(value: object, label: str) -> int:
    """Validate that value is a strict non-negative int within signed int64 bounds."""
    if isinstance(value, bool) or not isinstance(value, int):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=f"{label} phải là số nguyên VND.",
        )
    if value < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=f"{label} không được âm.",
        )
    if value > _INT64_MAX:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=f"{label} vượt quá giới hạn int64.",
        )
    return value


def allocate_bill_adjustments(
    consumed_by_user: dict[str, int],
    discount_vnd: int = 0,
    extra_fee_vnd: int = 0,
) -> dict[str, int]:
    """Proportionally allocate net bill adjustments (extra_fee_vnd - discount_vnd) in integer VND.

    Uses arbitrary-precision integer arithmetic only (zero float) to guarantee exact total
    conservation ``sum(result.values()) == sum(consumed_by_user.values()) - discount_vnd + extra_fee_vnd``
    and non-negative int64 outputs sorted by ascending ASCII ``user_id``.

    Rounding & negative-delta note:
    - Computes Largest Remainder directly on ``net_total_vnd`` weighted by ``consumed_by_user``
      (equivalent to Euclidean floor Largest Remainder on ``net_delta_vnd = extra_fee_vnd - discount_vnd``).
    - Because both ``net_total_vnd`` and ``consumed_by_user[uid]`` are non-negative integers, this
      matches Dart ``BigInt.~/`` and ``BigInt.%`` and gives ``+1 VND`` ties to smaller ASCII
      ``user_id`` (matching BR-02 ``EQUAL`` and ``RATIO`` split_amount_vnd).
    - When ``subtotal_vnd == 0`` with non-empty users and ``net_total_vnd > 0``, falls back to
      deterministic BR-02 ``EQUAL`` split across sorted ASCII user IDs.
    """
    if not isinstance(consumed_by_user, dict):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Dữ liệu tiêu dùng theo người hưởng không hợp lệ.",
        )

    discount = _validate_non_negative_int64(discount_vnd, "Giảm giá")
    extra_fee = _validate_non_negative_int64(extra_fee_vnd, "Phụ phí")

    normalized: dict[str, int] = {}
    for raw_uid, raw_amount in consumed_by_user.items():
        if not isinstance(raw_uid, str):
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="ID người hưởng không hợp lệ.",
            )
        uid = normalize_beneficiary_id(raw_uid)
        if uid in normalized:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Danh sách người hưởng bị trùng lặp.",
            )
        normalized[uid] = _validate_non_negative_int64(raw_amount, "Số tiền tiêu dùng")

    ids = sorted(normalized.keys())
    subtotal_vnd = sum(normalized.values())
    if subtotal_vnd > _INT64_MAX:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tổng tạm tính vượt quá giới hạn int64.",
        )

    net_total_vnd = subtotal_vnd - discount + extra_fee
    if net_total_vnd < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tổng tiền sau giảm giá và phụ phí không được âm.",
        )
    if net_total_vnd > _INT64_MAX:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tổng tiền sau điều chỉnh vượt quá giới hạn int64.",
        )

    if not ids:
        if net_total_vnd > 0:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Không thể phân bổ phụ phí khi không có người hưởng.",
            )
        return {}

    if discount == extra_fee:
        return {uid: normalized[uid] for uid in ids}

    if net_total_vnd == 0:
        return {uid: 0 for uid in ids}

    if subtotal_vnd == 0:
        base, rem = divmod(net_total_vnd, len(ids))
        return {
            uid: base + (1 if idx < rem else 0)
            for idx, uid in enumerate(ids)
        }

    floors: dict[str, int] = {}
    remainders: dict[str, int] = {}
    for uid in ids:
        num = net_total_vnd * normalized[uid]
        floors[uid] = num // subtotal_vnd
        remainders[uid] = num % subtotal_vnd

    leftover = net_total_vnd - sum(floors.values())
    ranked = sorted(ids, key=lambda uid: (-remainders[uid], uid))
    for uid in ranked[:leftover]:
        floors[uid] += 1

    return {uid: floors[uid] for uid in ids}

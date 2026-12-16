"""Pure-Python unit, invariant & cross-language vector tests for BE-K1 (allocate_bill_adjustments)."""

from __future__ import annotations

import itertools
import random
from decimal import Decimal

import pytest

from app.core.errors import AppError
from app.features.bills.splitter import (
    _INT64_MAX,
    allocate_bill_adjustments,
    split_amount_vnd,
)


def _assert_validation_error(fn, *args, **kwargs) -> AppError:
    with pytest.raises(AppError) as exc_info:
        fn(*args, **kwargs)
    assert exc_info.value.status_code == 422
    assert exc_info.value.code == "VALIDATION_ERROR"
    return exc_info.value


def test_zero_adjustments_preserves_consumed_and_sorts_keys() -> None:
    consumed = {"User-B": 40_000, "user-a": 60_000}
    result = allocate_bill_adjustments(consumed, 0, 0)
    assert result == {"user-a": 60_000, "user-b": 40_000}
    assert list(result.keys()) == ["user-a", "user-b"]
    assert sum(result.values()) == 100_000


def test_equal_discount_and_extra_fee_cancels_out_exactly() -> None:
    consumed = {"c": 15_000, "a": 25_000, "b": 35_000}
    result = allocate_bill_adjustments(consumed, discount_vnd=12_500, extra_fee_vnd=12_500)
    assert result == {"a": 25_000, "b": 35_000, "c": 15_000}
    assert sum(result.values()) == 75_000


def test_extra_fee_exact_proportional_split() -> None:
    consumed = {"an": 100_000, "binh": 200_000, "chi": 300_000}
    # net_delta = +60_000 (10% VAT/service fee)
    result = allocate_bill_adjustments(consumed, discount_vnd=0, extra_fee_vnd=60_000)
    assert result == {"an": 110_000, "binh": 220_000, "chi": 330_000}
    assert sum(result.values()) == 660_000


def test_extra_fee_largest_remainder_non_tie() -> None:
    # subtotal = 100_000, extra_fee = 10_000 -> net_total = 110_000
    # an: 110_000 * 30_000 / 100_000 = 33_000.0
    # binh: 110_000 * 33_000 / 100_000 = 36_300.0
    # chi: 110_000 * 37_000 / 100_000 = 40_700.0
    # Harder non-exact case: subtotal = 300, extra_fee = 10 -> net_total = 310
    # a(100): 310*100/300 = 103 + 1/3; b(199): 310*199/300 = 205 + 190/300; c(1): 1 + 10/300
    consumed = {"a": 100, "b": 199, "c": 1}
    result = allocate_bill_adjustments(consumed, discount_vnd=0, extra_fee_vnd=10)
    assert result == {"a": 103, "b": 206, "c": 1}
    assert sum(result.values()) == 310


def test_extra_fee_tied_remainder_uses_ascending_ascii_user_id() -> None:
    # Equal consumption (50k, 50k), +1 VND fee -> smaller ASCII id ('user-a') gets +1
    result = allocate_bill_adjustments({"user-b": 50_000, "user-a": 50_000}, 0, 1)
    assert result == {"user-a": 50_001, "user-b": 50_000}
    assert sum(result.values()) == 100_001


def test_discount_exact_proportional_split() -> None:
    consumed = {"an": 100_000, "binh": 200_000}
    result = allocate_bill_adjustments(consumed, discount_vnd=30_000, extra_fee_vnd=0)
    assert result == {"an": 90_000, "binh": 180_000}
    assert sum(result.values()) == 270_000


def test_discount_largest_remainder_non_tie() -> None:
    # subtotal = 30_000, discount = 5_000 -> net_total = 25_000
    # a(10_000): 25_000 * 1 / 3 = 8_333 + 1/3
    # b(20_000): 25_000 * 2 / 3 = 16_666 + 2/3 -> b gets +1 remainder
    result = allocate_bill_adjustments({"a": 10_000, "b": 20_000}, discount_vnd=5_000, extra_fee_vnd=0)
    assert result == {"a": 8_333, "b": 16_667}
    assert sum(result.values()) == 25_000


def test_discount_tied_remainder_2way_and_3way_ascii_tie_breaker() -> None:
    # 2-way tie: subtotal 100_000, discount 1 -> net_total 99_999 -> 49_999.5 each -> 'a' gets 50_000
    two_way = allocate_bill_adjustments({"b": 50_000, "a": 50_000}, discount_vnd=1, extra_fee_vnd=0)
    assert two_way == {"a": 50_000, "b": 49_999}
    assert sum(two_way.values()) == 99_999

    # 3-way tie: subtotal 30_000, discount 2 -> net_total 29_998 -> 9_999 + 1/3 each -> 'a' gets 10_000
    three_way = allocate_bill_adjustments(
        {"c": 10_000, "a": 10_000, "b": 10_000},
        discount_vnd=2,
        extra_fee_vnd=0,
    )
    assert three_way == {"a": 10_000, "b": 9_999, "c": 9_999}
    assert sum(three_way.values()) == 29_998


def test_combined_discount_and_extra_fee_positive_and_negative_net_delta() -> None:
    consumed = {"an": 120_000, "binh": 80_000}  # subtotal = 200_000
    # Positive net_delta (+15_000): discount 10_000, extra_fee 25_000 -> net_total = 215_000
    pos = allocate_bill_adjustments(consumed, discount_vnd=10_000, extra_fee_vnd=25_000)
    assert pos == {"an": 129_000, "binh": 86_000}
    assert sum(pos.values()) == 215_000

    # Negative net_delta (-15_000): discount 30_000, extra_fee 15_000 -> net_total = 185_000
    neg = allocate_bill_adjustments(consumed, discount_vnd=30_000, extra_fee_vnd=15_000)
    assert neg == {"an": 111_000, "binh": 74_000}
    assert sum(neg.values()) == 185_000


def test_full_discount_to_zero_and_discount_exceeding_subtotal_with_fee() -> None:
    consumed = {"a": 15_000, "b": 35_000}  # subtotal = 50_000
    # 100% discount -> everyone pays 0
    zeroed = allocate_bill_adjustments(consumed, discount_vnd=50_000, extra_fee_vnd=0)
    assert zeroed == {"a": 0, "b": 0}

    # Freeship/voucher pattern: discount_vnd (55_000) > subtotal (50_000),
    # but extra_fee (20_000) keeps net_total = 15_000 >= 0
    voucher_plus_ship = allocate_bill_adjustments(
        consumed,
        discount_vnd=55_000,
        extra_fee_vnd=20_000,
    )
    assert voucher_plus_ship == {"a": 4_500, "b": 10_500}
    assert sum(voucher_plus_ship.values()) == 15_000


def test_single_user_positive_and_zero_subtotal() -> None:
    assert allocate_bill_adjustments({"an": 50_000}, discount_vnd=12_345, extra_fee_vnd=2_345) == {
        "an": 40_000
    }
    assert allocate_bill_adjustments({"an": 0}, discount_vnd=0, extra_fee_vnd=15_000) == {
        "an": 15_000
    }


def test_empty_consumed_by_user_behavior() -> None:
    assert allocate_bill_adjustments({}, discount_vnd=0, extra_fee_vnd=0) == {}
    assert allocate_bill_adjustments({}, discount_vnd=5_000, extra_fee_vnd=5_000) == {}

    _assert_validation_error(allocate_bill_adjustments, {}, discount_vnd=0, extra_fee_vnd=1_000)
    _assert_validation_error(allocate_bill_adjustments, {}, discount_vnd=1_000, extra_fee_vnd=0)


def test_zero_subtotal_with_non_empty_users_falls_back_to_equal_br02() -> None:
    zeros = {"c": 0, "a": 0, "b": 0}
    assert allocate_bill_adjustments(zeros, discount_vnd=0, extra_fee_vnd=0) == {
        "a": 0,
        "b": 0,
        "c": 0,
    }

    # 10_000 VND fee over 3 users with 0 subtotal -> BR-02 equal split: 3334, 3333, 3333
    split_fee = allocate_bill_adjustments(zeros, discount_vnd=0, extra_fee_vnd=10_000)
    assert split_fee == {"a": 3_334, "b": 3_333, "c": 3_333}
    assert sum(split_fee.values()) == 10_000

    # discount > extra_fee when subtotal == 0 -> net_total < 0 -> 422
    _assert_validation_error(allocate_bill_adjustments, zeros, discount_vnd=1, extra_fee_vnd=0)


def test_partial_zero_consumption_user_stays_zero_when_subtotal_positive() -> None:
    consumed = {"a": 0, "b": 10_000, "c": 20_000}
    pos = allocate_bill_adjustments(consumed, discount_vnd=0, extra_fee_vnd=3_000)
    assert pos == {"a": 0, "b": 11_000, "c": 22_000}

    neg = allocate_bill_adjustments(consumed, discount_vnd=3_000, extra_fee_vnd=0)
    assert neg == {"a": 0, "b": 9_000, "c": 18_000}


def test_large_extra_fee_exceeding_subtotal() -> None:
    consumed = {"a": 10_000, "b": 30_000}  # subtotal = 40_000
    # extra_fee = 200_000 -> net_total = 240_000 (6x subtotal)
    result = allocate_bill_adjustments(consumed, discount_vnd=0, extra_fee_vnd=200_000)
    assert result == {"a": 60_000, "b": 180_000}
    assert sum(result.values()) == 240_000


def test_near_int64_max_exact_integer_arithmetic_no_float_loss() -> None:
    # Product net_total_vnd * consumed[u] exceeds 2^63, yet final shares stay within int64.
    a = 3_000_000_000_000_000_001
    b = 3_000_000_000_000_000_002
    c = 3_000_000_000_000_000_003
    subtotal = a + b + c  # 9_000_000_000_000_000_006 <= _INT64_MAX
    extra_fee = 9
    result = allocate_bill_adjustments({"a": a, "b": b, "c": c}, discount_vnd=0, extra_fee_vnd=extra_fee)
    assert sum(result.values()) == subtotal + extra_fee
    assert all(0 <= v <= _INT64_MAX for v in result.values())
    assert result == {
        "a": a + 3,
        "b": b + 3,
        "c": c + 3,
    }


def test_int64_overflow_bounds_rejected() -> None:
    _assert_validation_error(
        allocate_bill_adjustments,
        {"a": _INT64_MAX + 1},
        discount_vnd=0,
        extra_fee_vnd=0,
    )
    _assert_validation_error(
        allocate_bill_adjustments,
        {"a": 100},
        discount_vnd=_INT64_MAX + 1,
        extra_fee_vnd=0,
    )
    _assert_validation_error(
        allocate_bill_adjustments,
        {"a": 100},
        discount_vnd=0,
        extra_fee_vnd=_INT64_MAX + 1,
    )
    # Subtotal overflow
    _assert_validation_error(
        allocate_bill_adjustments,
        {"a": _INT64_MAX, "b": 1},
        discount_vnd=0,
        extra_fee_vnd=0,
    )
    # Net total overflow even when subtotal and extra_fee individually fit int64
    _assert_validation_error(
        allocate_bill_adjustments,
        {"a": _INT64_MAX - 5},
        discount_vnd=0,
        extra_fee_vnd=10,
    )


def test_invalid_inputs_negative_types_ids_and_duplicates_rejected() -> None:
    _assert_validation_error(allocate_bill_adjustments, [("a", 1000)], 0, 0)  # type: ignore[arg-type]
    _assert_validation_error(allocate_bill_adjustments, {"a": 10_000}, discount_vnd=-1, extra_fee_vnd=0)
    _assert_validation_error(allocate_bill_adjustments, {"a": 10_000}, discount_vnd=0, extra_fee_vnd=-1)
    _assert_validation_error(allocate_bill_adjustments, {"a": -100}, discount_vnd=0, extra_fee_vnd=0)
    # Discount exceeds subtotal + extra_fee -> net_total < 0
    _assert_validation_error(allocate_bill_adjustments, {"a": 10_000}, discount_vnd=15_000, extra_fee_vnd=4_999)
    # Reject float, bool, Decimal, str
    _assert_validation_error(allocate_bill_adjustments, {"a": 1000.0}, 0, 0)  # type: ignore[dict-item]
    _assert_validation_error(allocate_bill_adjustments, {"a": True}, 0, 0)  # type: ignore[dict-item]
    _assert_validation_error(allocate_bill_adjustments, {"a": Decimal(1000)}, 0, 0)  # type: ignore[dict-item]
    _assert_validation_error(allocate_bill_adjustments, {"a": 1000}, discount_vnd=10.5)  # type: ignore[arg-type]
    _assert_validation_error(allocate_bill_adjustments, {"a": 1000}, extra_fee_vnd=False)  # type: ignore[arg-type]
    # Invalid user ID and duplicate normalized user ID
    _assert_validation_error(allocate_bill_adjustments, {"": 1000}, 0, 0)
    _assert_validation_error(allocate_bill_adjustments, {"user@1": 1000}, 0, 0)
    _assert_validation_error(allocate_bill_adjustments, {"User-A": 1000, "user-a": 2000}, 0, 0)


def test_matches_existing_ratio_and_equal_splitters() -> None:
    consumed = {"chi": 45_000, "an": 15_000, "binh": 30_000}
    net_total = 45_000 + 15_000 + 30_000 - 12_345 + 5_000
    adj_res = allocate_bill_adjustments(consumed, discount_vnd=12_345, extra_fee_vnd=5_000)
    ratio_res = split_amount_vnd(
        net_total,
        list(consumed.keys()),
        split_mode="RATIO",
        beneficiary_weights=consumed,
    )
    assert adj_res == ratio_res

    equal_res = allocate_bill_adjustments({"b": 0, "a": 0, "c": 0}, discount_vnd=0, extra_fee_vnd=100_000)
    assert equal_res == split_amount_vnd(100_000, ["b", "a", "c"], split_mode="EQUAL")


def test_proposed_python_dart_contract_vectors() -> None:
    """Canonical test vectors proposed to lock Python <-> Dart parity at Gate 0.2."""
    vectors = [
        # (consumed_by_user, discount_vnd, extra_fee_vnd, expected)
        ({"an": 100_000, "binh": 100_000}, 0, 1, {"an": 100_001, "binh": 100_000}),
        ({"an": 100_000, "binh": 100_000}, 1, 0, {"an": 100_000, "binh": 99_999}),
        ({"an": 10_000, "binh": 20_000, "chi": 30_000}, 5_000, 0, {"an": 9_167, "binh": 18_333, "chi": 27_500}),
        ({"an": 10_000, "binh": 20_000, "chi": 30_000}, 0, 5_000, {"an": 10_833, "binh": 21_667, "chi": 32_500}),
        ({"an": 0, "binh": 20_000, "chi": 40_000}, 1_000, 0, {"an": 0, "binh": 19_667, "chi": 39_333}),
        ({"an": 0, "binh": 0, "chi": 0}, 0, 10_000, {"an": 3_334, "binh": 3_333, "chi": 3_333}),
        ({"an": 15_000, "binh": 35_000}, 55_000, 20_000, {"an": 4_500, "binh": 10_500}),
    ]
    for consumed, discount, extra_fee, expected in vectors:
        assert allocate_bill_adjustments(consumed, discount, extra_fee) == expected


def test_deterministic_across_all_input_key_permutations_and_non_mutating() -> None:
    items = [("user_d", 17_500), ("user_b", 33_333), ("user_a", 33_333), ("user_c", 0)]
    original = dict(items)
    snapshot = dict(original)

    baseline = allocate_bill_adjustments(original, discount_vnd=7_777, extra_fee_vnd=2_500)
    assert original == snapshot

    for perm in itertools.permutations(items):
        permuted = dict(perm)
        res = allocate_bill_adjustments(permuted, discount_vnd=7_777, extra_fee_vnd=2_500)
        assert res == baseline
        assert list(res.keys()) == sorted(res.keys())


def test_property_invariants_across_300_seeded_scenarios() -> None:
    rng = random.Random(24120189)
    for case_idx in range(300):
        n_users = rng.randint(1, 8)
        raw_ids = [f"u-{rng.randint(10, 99)}-{i}" for i in range(n_users)]
        rng.shuffle(raw_ids)

        consumed: dict[str, int] = {}
        for uid in raw_ids:
            if case_idx % 7 == 0 and rng.random() < 0.4:
                consumed[uid] = 0
            else:
                consumed[uid] = rng.randint(0, 5_000_000)

        subtotal = sum(consumed.values())
        if case_idx % 11 == 0:
            # All-zero subtotal edge
            consumed = {uid: 0 for uid in raw_ids}
            subtotal = 0

        extra_fee = rng.randint(0, 2_000_000)
        max_discount = subtotal + extra_fee
        if case_idx % 13 == 0:
            discount = max_discount  # 100% net zero
        else:
            discount = rng.randint(0, max_discount)

        net_total = subtotal - discount + extra_fee
        result = allocate_bill_adjustments(consumed, discount_vnd=discount, extra_fee_vnd=extra_fee)

        # 1. Key preservation, sorted ASCII order, strict int, non-negativity, conservation
        assert list(result.keys()) == sorted(consumed.keys())
        assert all(isinstance(v, int) and not isinstance(v, bool) for v in result.values())
        assert all(0 <= v <= _INT64_MAX for v in result.values())
        assert sum(result.values()) == net_total

        # 2. Order invariance
        shuffled_keys = list(consumed.keys())
        rng.shuffle(shuffled_keys)
        shuffled = {k: consumed[k] for k in shuffled_keys}
        assert allocate_bill_adjustments(shuffled, discount_vnd=discount, extra_fee_vnd=extra_fee) == result

        if subtotal > 0:
            # 3. Quota property & zero-consumption preservation
            for uid, base_val in consumed.items():
                if base_val == 0:
                    assert result[uid] == 0
                assert abs(result[uid] * subtotal - net_total * base_val) < subtotal

            # 4. Monotonicity
            uids = list(consumed.keys())
            for u1 in uids:
                for u2 in uids:
                    if consumed[u1] > consumed[u2]:
                        assert result[u1] >= result[u2]

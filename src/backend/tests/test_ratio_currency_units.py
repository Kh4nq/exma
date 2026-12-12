"""Pure-Python unit tests for PERCENT / RATIO splitting in bills.splitter."""

from __future__ import annotations

import unittest

from app.core.errors import AppError
from app.features.bills.splitter import split_amount_vnd


class TestWeightedBillSplitter(unittest.TestCase):
    def test_percent_split_with_remainder_uses_ascii_tie_breaker(self) -> None:
        # 101 VND split 70% / 30% between user-b (70%) and user-a (30%)
        # Exact shares: user-b = 70.7 (rem 0.7 -> 7), user-a = 30.3 (rem 0.3 -> 3)
        shares = split_amount_vnd(
            101,
            ["user-b", "user-a"],
            split_mode="PERCENT",
            beneficiary_weights={"user-b": 70, "user-a": 30},
        )
        self.assertEqual(shares, {"user-a": 30, "user-b": 71})
        self.assertEqual(sum(shares.values()), 101)

        # Tied remainders: 1 VND split 50% / 50% -> smaller ASCII id ("user-a") gets the +1
        tied = split_amount_vnd(
            1,
            ["user-b", "user-a"],
            split_mode="PERCENT",
            beneficiary_weights={"user-b": 50, "user-a": 50},
        )
        self.assertEqual(tied, {"user-a": 1, "user-b": 0})

    def test_ratio_split_largest_remainder_exact_sum(self) -> None:
        # 100_000 VND split 1 : 2 : 3 -> 16_666.66, 33_333.33, 50_000.00 -> rem 2/3, 1/3, 0
        shares = split_amount_vnd(
            100_000,
            ["c", "a", "b"],
            split_mode="RATIO",
            beneficiary_weights={"a": 1, "b": 2, "c": 3},
        )
        self.assertEqual(shares, {"a": 16_667, "b": 33_333, "c": 50_000})
        self.assertEqual(sum(shares.values()), 100_000)

    def test_invalid_percent_or_ratio_weights_raise(self) -> None:
        with self.assertRaises(AppError):
            split_amount_vnd(
                1000,
                ["a", "b"],
                split_mode="PERCENT",
                beneficiary_weights={"a": 60, "b": 30},
            )

        with self.assertRaises(AppError):
            split_amount_vnd(
                1000,
                ["a", "b"],
                split_mode="RATIO",
                beneficiary_weights={"a": 0, "b": 2},
            )


if __name__ == "__main__":
    unittest.main()

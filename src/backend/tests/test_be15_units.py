"""Pure-Python unit tests for BE15 FIFO partial settlement & partial reservation summary."""

from __future__ import annotations

import pytest

from app.features.settlements.calculator import (
    ObligationInput,
    SummaryObligationRow,
    compute_debts_summary_data,
    compute_fifo_partial_plan,
)


def test_fifo_partial_plan_orders_by_id_asc_and_spans_multiple_obligations() -> None:
    obs = [
        ObligationInput(
            id="ob_03",
            bill_id="b3",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=70_000,
        ),
        ObligationInput(
            id="ob_01",
            bill_id="b1",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=80_000,
        ),
        ObligationInput(
            id="ob_02",
            bill_id="b2",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=100_000,
        ),
    ]
    plan = compute_fifo_partial_plan(
        obs,
        payer_id="u_binh",
        payee_id="u_an",
        amount_vnd=120_000,
    )
    assert plan.total_gross_vnd == 120_000
    assert plan.total_netted_vnd == 0
    assert plan.total_transfer_vnd == 120_000
    assert len(plan.transfers) == 1

    tr = plan.transfers[0]
    assert tr.payer_id == "u_binh"
    assert tr.payee_id == "u_an"
    assert tr.amount_vnd == 120_000
    assert [(a.obligation_id, a.amount_vnd) for a in tr.allocations] == [
        ("ob_01", 80_000),
        ("ob_02", 40_000),
    ]
    assert [
        (p.obligation_id, p.reserved_vnd, p.netted_vnd) for p in plan.obligation_plans
    ] == [
        ("ob_01", 80_000, 0),
        ("ob_02", 40_000, 0),
    ]


def test_fifo_partial_plan_ignores_counter_direction_obligations() -> None:
    obs = [
        ObligationInput(
            id="ob_reverse",
            bill_id="b0",
            debtor_id="u_an",
            creditor_id="u_binh",
            remaining_amount_vnd=50_000,
        ),
        ObligationInput(
            id="ob_direct",
            bill_id="b1",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=250_000,
        ),
    ]
    plan = compute_fifo_partial_plan(
        obs,
        payer_id="u_binh",
        payee_id="u_an",
        amount_vnd=100_000,
    )
    assert len(plan.obligation_plans) == 1
    assert plan.obligation_plans[0].obligation_id == "ob_direct"
    assert plan.obligation_plans[0].reserved_vnd == 100_000
    assert plan.obligation_plans[0].netted_vnd == 0


def test_fifo_partial_plan_rejects_invalid_amounts_and_parties() -> None:
    obs = [
        ObligationInput(
            id="ob_1",
            bill_id="b1",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=100_000,
        )
    ]
    with pytest.raises(ValueError):
        compute_fifo_partial_plan(obs, payer_id="u_binh", payee_id="u_an", amount_vnd=0)
    with pytest.raises(ValueError):
        compute_fifo_partial_plan(obs, payer_id="u_an", payee_id="u_an", amount_vnd=10_000)
    with pytest.raises(ValueError):
        compute_fifo_partial_plan(
            obs, payer_id="u_binh", payee_id="u_an", amount_vnd=150_000
        )


def test_debts_summary_preserves_unconfirmed_balance_and_reduces_open_sources_by_reserved() -> None:
    obs = [
        SummaryObligationRow(
            id="ob_1",
            bill_id="b1",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=250_000,
            reserved_amount_vnd=100_000,
            status="OPEN",
            version=2,
        ),
        SummaryObligationRow(
            id="ob_2",
            bill_id="b2",
            debtor_id="u_binh",
            creditor_id="u_an",
            remaining_amount_vnd=50_000,
            reserved_amount_vnd=50_000,
            status="RESERVED",
            version=2,
        ),
    ]
    summary = compute_debts_summary_data(
        current_user_id="u_an",
        scope="PAIR",
        group_id=None,
        counterparty_id="u_binh",
        my_group_ids=set(),
        initial_user_ids={"u_an", "u_binh"},
        obligations=obs,
        issued_confirmed_allocs=[],
        candidate_batches=[],
    )
    # Unconfirmed reservations do NOT reduce net balance prematurely (HD06 §1.3)
    assert summary.my_to_receive_vnd == 300_000
    assert summary.my_to_pay_vnd == 0
    # Only unreserved 150k on ob_1 is exposed in open_sources
    assert len(summary.open_sources) == 1
    assert summary.open_sources[0]["obligation_id"] == "ob_1"
    assert summary.open_sources[0]["remaining_amount_vnd"] == 150_000

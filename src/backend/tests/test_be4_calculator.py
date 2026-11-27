"""Unit tests for BE4 Settlement Calculator per HD06 Section 1.2 & 1.3."""

from app.features.settlements.calculator import ObligationInput, compute_settlement_plan


def test_h01_example_direct_settlement():
    """HD06 §1.3: Binh owes An 180k, Chi owes An 90k -> 2 transfers, descending amount."""
    plan = compute_settlement_plan(
        [
            ObligationInput("o_binh", "b1", "binh", "an", 180000),
            ObligationInput("o_chi", "b1", "chi", "an", 90000),
        ]
    )
    assert plan.total_gross_vnd == 270000
    assert plan.total_netted_vnd == 0
    assert plan.total_transfer_vnd == 270000
    assert len(plan.transfers) == 2

    # Descending amount: Binh 180k first, Chi 90k second
    assert plan.transfers[0].payer_id == "binh"
    assert plan.transfers[0].payee_id == "an"
    assert plan.transfers[0].amount_vnd == 180000
    assert plan.transfers[0].allocations[0].obligation_id == "o_binh"

    assert plan.transfers[1].payer_id == "chi"
    assert plan.transfers[1].payee_id == "an"
    assert plan.transfers[1].amount_vnd == 90000
    assert plan.transfers[1].allocations[0].obligation_id == "o_chi"


def test_full_zero_netting_produces_no_transfers():
    """HD06 §1.2.5: Two-way equal debt cancels completely with 0 transfers."""
    plan = compute_settlement_plan(
        [
            ObligationInput("o1", "b1", "an", "binh", 50000),
            ObligationInput("o2", "b2", "binh", "an", 50000),
        ]
    )
    assert plan.total_gross_vnd == 100000
    assert plan.total_netted_vnd == 100000
    assert plan.total_transfer_vnd == 0
    assert plan.transfers == []
    assert all(op.netted_vnd == 50000 and op.reserved_vnd == 0 for op in plan.obligation_plans)


def test_cross_netting_two_round_allocation_conservation():
    """HD06 §1.2.4: A->B 100k, B->C 100k, C->A 40k -> netted to A->C 60k, B->C 0? Wait:
    Net: A = -60k, B = 0, C = +60k => 1 transfer A->C 60k.
    Verify Round 2 indirect allocation preserves exact sum == 60k and netted == 180k."""
    obs = [
        ObligationInput("o1", "b1", "a", "b", 100000),
        ObligationInput("o2", "b2", "b", "c", 100000),
        ObligationInput("o3", "b3", "c", "a", 40000),
    ]
    plan = compute_settlement_plan(obs)
    assert plan.total_gross_vnd == 240000
    assert plan.total_transfer_vnd == 60000
    assert plan.total_netted_vnd == 180000
    assert len(plan.transfers) == 1
    t = plan.transfers[0]
    assert (t.payer_id, t.payee_id, t.amount_vnd) == ("a", "c", 60000)
    assert sum(a.amount_vnd for a in t.allocations) == 60000

    # Conservation on every obligation
    ob_by_id = {o.id: o for o in obs}
    for op in plan.obligation_plans:
        assert op.netted_vnd + op.reserved_vnd == ob_by_id[op.obligation_id].remaining_amount_vnd


def test_tie_break_ascending_user_id_ascii():
    """HD06 §1.2.2: Equal debt amounts tie-break by ascending ASCII user_id."""
    plan = compute_settlement_plan(
        [
            ObligationInput("o2", "b1", "user_b", "creditor", 50000),
            ObligationInput("o1", "b2", "user_a", "creditor", 50000),
        ]
    )
    assert [t.payer_id for t in plan.transfers] == ["user_a", "user_b"]

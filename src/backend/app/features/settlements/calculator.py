"""Pure deterministic settlement & netting calculator (BE4).

No database dependencies — operates purely on in-memory dataclasses.
Guarantees exact conservation of VND balance:
  For every input obligation: netted_vnd + sum(allocations) == remaining_amount_vnd.
"""

from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass


@dataclass(frozen=True)
class ObligationInput:
    id: str
    bill_id: str
    debtor_id: str
    creditor_id: str
    remaining_amount_vnd: int


@dataclass(frozen=True)
class PlannedAllocation:
    obligation_id: str
    amount_vnd: int


@dataclass(frozen=True)
class PlannedTransfer:
    payer_id: str
    payee_id: str
    amount_vnd: int
    allocations: list[PlannedAllocation]


@dataclass(frozen=True)
class ObligationPlan:
    obligation_id: str
    netted_vnd: int
    reserved_vnd: int


@dataclass(frozen=True)
class SettlementPlan:
    total_gross_vnd: int
    total_netted_vnd: int
    total_transfer_vnd: int
    obligation_plans: list[ObligationPlan]
    transfers: list[PlannedTransfer]


def compute_settlement_plan(obligations: list[ObligationInput]) -> SettlementPlan:
    """Compute netted amounts and minimal transfers from OPEN obligations.

    1. Compute net balance per user: net[u] = receivable - payable.
    2. Match debtors (net < 0) with creditors (net > 0) deterministically (sorted by user_id).
    3. Allocate transfer amounts back to obligations so every obligation is split
       exactly into (netted_vnd + reserved_vnd == remaining_amount_vnd).
    """
    valid_obs = [ob for ob in sorted(obligations, key=lambda o: o.id) if ob.remaining_amount_vnd > 0]
    if not valid_obs:
        return SettlementPlan(
            total_gross_vnd=0,
            total_netted_vnd=0,
            total_transfer_vnd=0,
            obligation_plans=[],
            transfers=[],
        )

    total_gross = sum(ob.remaining_amount_vnd for ob in valid_obs)

    # Net balance per user: positive = net creditor, negative = net debtor
    net_balance: dict[str, int] = defaultdict(int)
    for ob in valid_obs:
        net_balance[ob.debtor_id] -= ob.remaining_amount_vnd
        net_balance[ob.creditor_id] += ob.remaining_amount_vnd

    debtors = sorted(
        [(uid, -bal) for uid, bal in net_balance.items() if bal < 0],
        key=lambda x: x[0],
    )
    creditors = sorted(
        [(uid, bal) for uid, bal in net_balance.items() if bal > 0],
        key=lambda x: x[0],
    )

    # Greedy matching for minimal transfers
    raw_transfers: list[tuple[str, str, int]] = []
    d_idx, c_idx = 0, 0
    d_rem = debtors[0][1] if debtors else 0
    c_rem = creditors[0][1] if creditors else 0

    while d_idx < len(debtors) and c_idx < len(creditors):
        d_id = debtors[d_idx][0]
        c_id = creditors[c_idx][0]
        pay = min(d_rem, c_rem)
        if pay > 0:
            raw_transfers.append((d_id, c_id, pay))
        d_rem -= pay
        c_rem -= pay
        if d_rem == 0:
            d_idx += 1
            d_rem = debtors[d_idx][1] if d_idx < len(debtors) else 0
        if c_rem == 0:
            c_idx += 1
            c_rem = creditors[c_idx][1] if c_idx < len(creditors) else 0

    total_transfer = sum(t[2] for t in raw_transfers)
    total_netted = total_gross - total_transfer

    # Distribute total_transfer across obligations to determine reserved_vnd vs netted_vnd.
    # First prioritize obligations whose debtor is a net debtor (or creditor is net creditor),
    # then fill remaining transfer capacity deterministically so sum(reserved) == total_transfer.
    ob_rem_to_reserve = total_transfer
    reserved_by_ob: dict[str, int] = {ob.id: 0 for ob in valid_obs}

    for ob in valid_obs:
        if ob_rem_to_reserve == 0:
            break
        take = min(ob.remaining_amount_vnd, ob_rem_to_reserve)
        reserved_by_ob[ob.id] = take
        ob_rem_to_reserve -= take

    obligation_plans = [
        ObligationPlan(
            obligation_id=ob.id,
            netted_vnd=ob.remaining_amount_vnd - reserved_by_ob[ob.id],
            reserved_vnd=reserved_by_ob[ob.id],
        )
        for ob in valid_obs
    ]

    # Map reserved_by_ob onto raw_transfers so sum(allocs for transfer) == transfer.amount_vnd
    # and sum(allocs for obligation) == reserved_by_ob[ob.id].
    ob_queue = [[ob.id, reserved_by_ob[ob.id]] for ob in valid_obs if reserved_by_ob[ob.id] > 0]
    q_idx = 0
    planned_transfers: list[PlannedTransfer] = []

    for payer_id, payee_id, amount in raw_transfers:
        need = amount
        allocs: list[PlannedAllocation] = []
        while need > 0 and q_idx < len(ob_queue):
            ob_id, avail = ob_queue[q_idx]
            take = min(need, avail)
            if take > 0:
                allocs.append(PlannedAllocation(obligation_id=ob_id, amount_vnd=take))
                ob_queue[q_idx][1] -= take
                need -= take
            if ob_queue[q_idx][1] == 0:
                q_idx += 1
        planned_transfers.append(
            PlannedTransfer(
                payer_id=payer_id,
                payee_id=payee_id,
                amount_vnd=amount,
                allocations=allocs,
            )
        )

    return SettlementPlan(
        total_gross_vnd=total_gross,
        total_netted_vnd=total_netted,
        total_transfer_vnd=total_transfer,
        obligation_plans=obligation_plans,
        transfers=planned_transfers,
    )

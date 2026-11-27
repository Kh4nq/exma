"""Pure deterministic settlement & netting calculator per HD06 Section 1.2.

No database dependencies — operates purely on in-memory dataclasses.
Guarantees exact conservation of VND balance:
  - sum(allocations for transfer) == transfer.amount_vnd
  - netted_vnd + reserved_vnd == obligation.remaining_amount_vnd
  - len(transfers) <= len(obligations)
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
    """Compute netted amounts and minimal transfers from OPEN obligations (HD06 §1.2)."""
    valid_obs = [
        ob for ob in sorted(obligations, key=lambda o: o.id) if ob.remaining_amount_vnd > 0
    ]
    if not valid_obs:
        return SettlementPlan(
            total_gross_vnd=0,
            total_netted_vnd=0,
            total_transfer_vnd=0,
            obligation_plans=[],
            transfers=[],
        )

    total_gross = sum(ob.remaining_amount_vnd for ob in valid_obs)

    # 1. Net balance per user
    net_balance: dict[str, int] = defaultdict(int)
    for ob in valid_obs:
        net_balance[ob.debtor_id] -= ob.remaining_amount_vnd
        net_balance[ob.creditor_id] += ob.remaining_amount_vnd
    assert sum(net_balance.values()) == 0

    # 2. Sort descending by amount, tie-break ascending by user_id ASCII
    debtors = sorted(
        [(uid, -bal) for uid, bal in net_balance.items() if bal < 0],
        key=lambda x: (-x[1], x[0]),
    )
    creditors = sorted(
        [(uid, bal) for uid, bal in net_balance.items() if bal > 0],
        key=lambda x: (-x[1], x[0]),
    )

    # 3. Greedy matching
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

    # 4. Two-round source allocation (HD06 §1.2.4)
    unallocated_source: dict[str, int] = {
        ob.id: ob.remaining_amount_vnd for ob in valid_obs
    }
    transfer_need: list[int] = [t[2] for t in raw_transfers]
    transfer_allocs: list[dict[str, int]] = [defaultdict(int) for _ in raw_transfers]

    def _allocate(t_idx: int, ob: ObligationInput) -> None:
        need = transfer_need[t_idx]
        avail = unallocated_source[ob.id]
        if need <= 0 or avail <= 0:
            return
        take = min(need, avail)
        transfer_allocs[t_idx][ob.id] += take
        transfer_need[t_idx] -= take
        unallocated_source[ob.id] -= take

    # Round 1: Direct match (debtor == payer and creditor == payee)
    for t_idx, (payer_id, payee_id, _) in enumerate(raw_transfers):
        for ob in valid_obs:
            if transfer_need[t_idx] == 0:
                break
            if ob.debtor_id == payer_id and ob.creditor_id == payee_id:
                _allocate(t_idx, ob)

    # Round 2: Indirect match (debtor == payer or creditor == payee, then any remaining)
    for t_idx, (payer_id, payee_id, _) in enumerate(raw_transfers):
        if transfer_need[t_idx] == 0:
            continue
        for ob in valid_obs:
            if transfer_need[t_idx] == 0:
                break
            if ob.debtor_id == payer_id or ob.creditor_id == payee_id:
                _allocate(t_idx, ob)
        for ob in valid_obs:
            if transfer_need[t_idx] == 0:
                break
            _allocate(t_idx, ob)

    assert all(need == 0 for need in transfer_need)

    planned_transfers: list[PlannedTransfer] = []
    for t_idx, (payer_id, payee_id, amount) in enumerate(raw_transfers):
        allocs = [
            PlannedAllocation(obligation_id=ob_id, amount_vnd=amt)
            for ob_id, amt in sorted(transfer_allocs[t_idx].items())
            if amt > 0
        ]
        planned_transfers.append(
            PlannedTransfer(
                payer_id=payer_id,
                payee_id=payee_id,
                amount_vnd=amount,
                allocations=allocs,
            )
        )

    obligation_plans = [
        ObligationPlan(
            obligation_id=ob.id,
            netted_vnd=unallocated_source[ob.id],
            reserved_vnd=ob.remaining_amount_vnd - unallocated_source[ob.id],
        )
        for ob in valid_obs
    ]

    total_transfer = sum(t.amount_vnd for t in planned_transfers)
    total_netted = total_gross - total_transfer

    return SettlementPlan(
        total_gross_vnd=total_gross,
        total_netted_vnd=total_netted,
        total_transfer_vnd=total_transfer,
        obligation_plans=obligation_plans,
        transfers=planned_transfers,
    )

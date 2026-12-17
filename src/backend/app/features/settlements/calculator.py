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


def compute_fifo_partial_plan(
    obligations: list[ObligationInput],
    *,
    payer_id: str,
    payee_id: str,
    amount_vnd: int,
) -> SettlementPlan:
    """Compute FIFO (id ASC) direct source allocation for partial 1-1 settlement (BE15).

    Allocates `amount_vnd` strictly against `payer_id -> payee_id` obligations
    in ascending ID order with `netted_vnd = 0`, leaving unallocated balances open.
    """
    if amount_vnd <= 0:
        raise ValueError("amount_vnd must be positive")
    if payer_id == payee_id:
        raise ValueError("payer_id and payee_id must differ")

    direct_obs = [
        ob
        for ob in sorted(obligations, key=lambda o: o.id)
        if ob.debtor_id == payer_id
        and ob.creditor_id == payee_id
        and ob.remaining_amount_vnd > 0
    ]

    need = amount_vnd
    allocs: list[PlannedAllocation] = []
    ob_plans: list[ObligationPlan] = []

    for ob in direct_obs:
        if need == 0:
            break
        take = min(need, ob.remaining_amount_vnd)
        if take > 0:
            allocs.append(PlannedAllocation(obligation_id=ob.id, amount_vnd=take))
            ob_plans.append(
                ObligationPlan(
                    obligation_id=ob.id,
                    netted_vnd=0,
                    reserved_vnd=take,
                )
            )
            need -= take

    if need != 0:
        raise ValueError(
            f"Insufficient direct obligations ({amount_vnd - need}) for amount_vnd={amount_vnd}"
        )

    transfer = PlannedTransfer(
        payer_id=payer_id,
        payee_id=payee_id,
        amount_vnd=amount_vnd,
        allocations=allocs,
    )
    return SettlementPlan(
        total_gross_vnd=amount_vnd,
        total_netted_vnd=0,
        total_transfer_vnd=amount_vnd,
        obligation_plans=ob_plans,
        transfers=[transfer],
    )


# ---------------------------------------------------------------------------
# Pure-Python Debts Summary Aggregation & Scope Isolation (HD06 §1.3 & §3.1)
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class SummaryObligationRow:
    id: str
    bill_id: str
    debtor_id: str
    creditor_id: str
    remaining_amount_vnd: int
    status: str
    version: int
    group_id: str | None = None
    reserved_amount_vnd: int = 0


@dataclass(frozen=True)
class IssuedConfirmedAllocationRow:
    allocated_amount_vnd: int
    payer_id: str
    payee_id: str
    debtor_id: str
    creditor_id: str
    batch_scope: str
    batch_group_id: str | None = None
    bill_group_id: str | None = None


@dataclass(frozen=True)
class ActiveBatchCandidate:
    batch_id: str
    scope: str
    group_id: str | None
    status: str
    transfers: list[tuple[str, str, str]]  # (payer_id, payee_id, status)
    source_parties: list[tuple[str, str]]  # (debtor_id, creditor_id)


@dataclass(frozen=True)
class DebtsSummaryComputed:
    user_ids: list[str]
    net_by_user: dict[str, int]
    my_to_pay_vnd: int
    my_to_receive_vnd: int
    open_sources: list[dict]
    active_batches: list[dict]


def compute_debts_summary_data(
    *,
    current_user_id: str,
    scope: str,
    group_id: str | None,
    counterparty_id: str | None,
    my_group_ids: set[str],
    initial_user_ids: set[str],
    obligations: list[SummaryObligationRow],
    issued_confirmed_allocs: list[IssuedConfirmedAllocationRow],
    candidate_batches: list[ActiveBatchCandidate],
) -> DebtsSummaryComputed:
    """Compute scope-isolated balances, open sources, and active batches per HD06 §1.3 & §3.1."""
    user_ids: set[str] = set(initial_user_ids) | {current_user_id}
    net_by_user: dict[str, int] = defaultdict(int)
    net_by_context_for_me: dict[str, int] = defaultdict(int)
    open_sources: list[dict] = []

    pair_set = {current_user_id, counterparty_id} if scope == "PAIR" and counterparty_id else set()

    for ob in obligations:
        if scope == "GROUP":
            if ob.group_id != group_id:
                continue
        elif scope == "PAIR":
            if {ob.debtor_id, ob.creditor_id} != pair_set:
                continue
        else:  # PERSONAL — only obligations involving current_user_id; never include 3rd-party group debts
            if current_user_id not in (ob.debtor_id, ob.creditor_id):
                continue

        user_ids.add(ob.debtor_id)
        user_ids.add(ob.creditor_id)
        net_by_user[ob.creditor_id] += ob.remaining_amount_vnd
        net_by_user[ob.debtor_id] -= ob.remaining_amount_vnd

        ctx_key = (
            f"group:{ob.group_id}"
            if ob.group_id
            else f"pair:{ob.debtor_id if ob.creditor_id == current_user_id else ob.creditor_id}"
        )
        if ob.creditor_id == current_user_id:
            net_by_context_for_me[ctx_key] += ob.remaining_amount_vnd
        elif ob.debtor_id == current_user_id:
            net_by_context_for_me[ctx_key] -= ob.remaining_amount_vnd

        avail_open = ob.remaining_amount_vnd - ob.reserved_amount_vnd
        if (
            ob.status == "OPEN"
            and avail_open > 0
            and (
                scope == "GROUP"
                or ob.debtor_id == current_user_id
                or ob.creditor_id == current_user_id
            )
        ):
            open_sources.append(
                {
                    "obligation_id": ob.id,
                    "bill_id": ob.bill_id,
                    "debtor_id": ob.debtor_id,
                    "creditor_id": ob.creditor_id,
                    "remaining_amount_vnd": avail_open,
                    "version": ob.version,
                }
            )

    for ia in issued_confirmed_allocs:
        if scope == "GROUP":
            if ia.batch_group_id != group_id:
                continue
        elif scope == "PAIR":
            if ia.batch_scope != "PAIR" or {ia.payer_id, ia.payee_id} != pair_set:
                continue
        else:  # PERSONAL — only allocations involving current_user_id
            if current_user_id not in (
                ia.payer_id,
                ia.payee_id,
                ia.debtor_id,
                ia.creditor_id,
            ):
                continue

        if ia.payer_id == ia.debtor_id and ia.payee_id == ia.creditor_id:
            continue

        amt = ia.allocated_amount_vnd
        user_ids.update([ia.payer_id, ia.payee_id, ia.debtor_id, ia.creditor_id])
        net_by_user[ia.creditor_id] += amt
        net_by_user[ia.debtor_id] -= amt
        net_by_user[ia.payer_id] += amt
        net_by_user[ia.payee_id] -= amt

        grp_ctx = ia.bill_group_id or ia.batch_group_id
        other_peer = ia.payee_id if ia.payer_id == current_user_id else ia.payer_id
        ctx_key = f"group:{grp_ctx}" if grp_ctx else f"pair:{other_peer}"
        if ia.creditor_id == current_user_id:
            net_by_context_for_me[ctx_key] += amt
        if ia.debtor_id == current_user_id:
            net_by_context_for_me[ctx_key] -= amt
        if ia.payer_id == current_user_id:
            net_by_context_for_me[ctx_key] += amt
        if ia.payee_id == current_user_id:
            net_by_context_for_me[ctx_key] -= amt

    if scope in ("GROUP", "PAIR"):
        my_net = net_by_user.get(current_user_id, 0)
        my_to_pay = max(0, -my_net)
        my_to_receive = max(0, my_net)
    else:
        my_to_pay = sum(-bal for bal in net_by_context_for_me.values() if bal < 0)
        my_to_receive = sum(bal for bal in net_by_context_for_me.values() if bal > 0)

    active_batches: list[dict] = []
    for b in candidate_batches:
        if b.status != "ISSUED":
            continue
        if scope == "GROUP":
            if b.scope != "GROUP" or b.group_id != group_id:
                continue
        elif scope == "PAIR":
            if b.scope != "PAIR":
                continue
            matches_pair = any(
                {p, q} == pair_set for p, q, _ in b.transfers
            ) or any({d, c} == pair_set for d, c in b.source_parties)
            if not matches_pair:
                continue
        else:  # PERSONAL
            in_my_group = b.scope == "GROUP" and b.group_id is not None and b.group_id in my_group_ids
            in_transfers = any(current_user_id in (p, q) for p, q, _ in b.transfers)
            in_sources = any(current_user_id in (d, c) for d, c in b.source_parties)
            if not (in_my_group or in_transfers or in_sources):
                continue

        active_batches.append(
            {
                "batch_id": b.batch_id,
                "status": b.status,
                "confirmed_transfer_count": sum(
                    1 for _, _, st in b.transfers if st == "CONFIRMED"
                ),
                "total_transfer_count": len(b.transfers),
            }
        )

    return DebtsSummaryComputed(
        user_ids=sorted(user_ids),
        net_by_user=dict(net_by_user),
        my_to_pay_vnd=my_to_pay,
        my_to_receive_vnd=my_to_receive,
        open_sources=open_sources,
        active_batches=active_batches,
    )

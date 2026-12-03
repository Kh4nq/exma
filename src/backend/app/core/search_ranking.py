"""Pure-Python 4-tier search ranking & trigram similarity per HD07 §1.2."""

from __future__ import annotations

from app.features.bills.splitter import normalize_text

FUZZY_MATCH_THRESHOLD = 0.30


def trigram_similarity(a: str, b: str) -> float:
    """Deterministic character trigram Jaccard similarity rounded to 4 decimals (HD07 §1.2)."""
    s1 = normalize_text(a)
    s2 = normalize_text(b)
    if not s1 or not s2:
        return 0.0
    if s1 == s2:
        return 1.0
    pa = f"  {s1} "
    pb = f"  {s2} "
    ta = {pa[i : i + 3] for i in range(len(pa) - 2)}
    tb = {pb[i : i + 3] for i in range(len(pb) - 2)}
    union = ta | tb
    if not union:
        return 0.0
    return round(len(ta & tb) / len(union), 4)


def score_search_match(norm_query: str, norm_target: str) -> tuple[int, float] | None:
    """Compute 4-tier match rank & score per HD07 §1.2.

    Returns:
      - tier 1 (1.00): exact match (or empty query)
      - tier 2 (0.95): prefix match
      - tier 3 (0.85): substring match
      - tier 4 (sim >= 0.30): trigram fuzzy match
      - None: below threshold
    """
    if not norm_query:
        return (1, 1.0)
    if norm_target == norm_query:
        return (1, 1.0)
    if norm_target.startswith(norm_query):
        return (2, 0.95)
    if norm_query in norm_target:
        return (3, 0.85)
    sim = trigram_similarity(norm_query, norm_target)
    if sim >= FUZZY_MATCH_THRESHOLD:
        return (4, sim)
    return None

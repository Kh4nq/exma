"""Pure-Python AST & helper unit tests for BE16 (seed tables, restore_drill coverage, Alembic 0001..0009)."""

from __future__ import annotations

import ast
import re
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]


def _extract_model_tablenames(models_path: Path) -> set[str]:
    tree = ast.parse(models_path.read_text(encoding="utf-8"), filename=str(models_path))
    names: set[str] = set()
    for node in tree.body:
        if isinstance(node, ast.ClassDef):
            for stmt in node.body:
                if isinstance(stmt, ast.Assign):
                    for target in stmt.targets:
                        if (
                            isinstance(target, ast.Name)
                            and target.id == "__tablename__"
                            and isinstance(stmt.value, ast.Constant)
                            and isinstance(stmt.value.value, str)
                        ):
                            names.add(stmt.value.value)
    return names


def _extract_string_list_constant(py_path: Path, var_name: str) -> list[str]:
    tree = ast.parse(py_path.read_text(encoding="utf-8"), filename=str(py_path))
    for node in tree.body:
        if isinstance(node, ast.Assign):
            for target in node.targets:
                if (
                    isinstance(target, ast.Name)
                    and target.id == var_name
                    and isinstance(node.value, ast.List)
                ):
                    return [
                        elt.value
                        for elt in node.value.elts
                        if isinstance(elt, ast.Constant) and isinstance(elt.value, str)
                    ]
    raise AssertionError(f"{var_name} not found in {py_path}")


def _extract_string_constant(py_path: Path, var_name: str) -> str:
    tree = ast.parse(py_path.read_text(encoding="utf-8"), filename=str(py_path))
    for node in tree.body:
        if isinstance(node, ast.Assign):
            for target in node.targets:
                if (
                    isinstance(target, ast.Name)
                    and target.id == var_name
                    and isinstance(node.value, ast.Constant)
                    and isinstance(node.value.value, str)
                ):
                    return node.value.value
        elif (
            isinstance(node, ast.AnnAssign)
            and isinstance(node.target, ast.Name)
            and node.target.id == var_name
            and isinstance(node.value, ast.Constant)
            and isinstance(node.value.value, str)
        ):
            return node.value.value
    raise AssertionError(f"{var_name} not found in {py_path}")


def test_seed_restore_and_conftest_cover_all_24_orm_tables() -> None:
    model_tables = _extract_model_tablenames(BACKEND_ROOT / "app" / "models.py")
    assert len(model_tables) == 24

    reset_tables = _extract_string_list_constant(
        BACKEND_ROOT / "scripts" / "reset_demo_seed.py", "_RESET_TABLE_ORDER"
    )
    restore_tables = _extract_string_list_constant(
        BACKEND_ROOT / "scripts" / "restore_drill.py", "CORE_TABLES"
    )
    conftest_tables = _extract_string_list_constant(
        BACKEND_ROOT / "tests" / "conftest.py", "ALL_TABLES"
    )

    assert len(reset_tables) == len(set(reset_tables)), "Duplicate table in _RESET_TABLE_ORDER"
    assert len(restore_tables) == len(set(restore_tables)), "Duplicate table in CORE_TABLES"
    assert len(conftest_tables) == len(set(conftest_tables)), "Duplicate table in ALL_TABLES"

    assert set(reset_tables) == model_tables
    assert set(restore_tables) == model_tables
    assert set(conftest_tables) == model_tables


def test_alembic_0001_to_0009_revisions_fit_varchar32_and_match_restore_drill_head() -> None:
    versions_dir = BACKEND_ROOT / "alembic" / "versions"
    files = sorted(versions_dir.glob("*.py"))
    assert len(files) == 9

    revisions = []
    for f in files:
        rev = _extract_string_constant(f, "revision")
        assert len(rev) <= 32, f"Revision {rev} exceeds VARCHAR(32) limit"
        revisions.append(rev)

    expected_head = _extract_string_constant(
        BACKEND_ROOT / "scripts" / "restore_drill.py", "EXPECTED_ALEMBIC_HEAD"
    )
    assert revisions[-1] == "0009_partial_settlement"
    assert expected_head == revisions[-1]


def test_demo_invite_code_conforms_to_8_char_unambiguous_alphabet() -> None:
    code = _extract_string_constant(
        BACKEND_ROOT / "scripts" / "reset_demo_seed.py", "INVITE_CODE_NHA_CHUNG"
    )
    assert re.fullmatch(r"[A-Z2-9]{8}", code) is not None

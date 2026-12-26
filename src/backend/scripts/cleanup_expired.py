"""Daily CLI script to clean up expired operational records (DP-SYS2)."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.database import SessionLocal
from app.features.internal.cleanup_service import (
    DEFAULT_BATCH_SIZE,
    cleanup_expired_records,
)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Delete expired operational records in bounded batches.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Count matching rows across the 5 target tables without deleting anything.",
    )
    parser.add_argument(
        "--batch-size",
        type=int,
        default=DEFAULT_BATCH_SIZE,
        help=f"Maximum rows to delete per batch (default: {DEFAULT_BATCH_SIZE}).",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    if args.batch_size < 1:
        raise SystemExit("--batch-size phải lớn hơn hoặc bằng 1")

    db = SessionLocal()
    try:
        summary = cleanup_expired_records(
            db,
            dry_run=args.dry_run,
            batch_size=args.batch_size,
        )
    finally:
        db.close()

    print(json.dumps(summary, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

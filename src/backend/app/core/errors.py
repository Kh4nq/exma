"""Domain/API exception class decoupled from FastAPI for pure-Python unit testing."""

from __future__ import annotations

from typing import Any


class AppError(Exception):
    """Domain/API exception formatted into HD01 error envelope."""

    def __init__(
        self,
        status_code: int,
        code: str,
        message: str,
        field_errors: list[dict[str, Any]] | None = None,
        details: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.field_errors = field_errors or []
        self.details = details or {}

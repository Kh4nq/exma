from datetime import datetime, timezone
from typing import Any
from uuid import uuid4

from fastapi import Request
from fastapi.responses import JSONResponse


def utc_now_z() -> str:
    """Return ISO-8601 UTC timestamp ending in Z per HD01."""
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def get_request_id(request: Request) -> str:
    req_id = getattr(request.state, "request_id", None)
    if not req_id:
        req_id = f"req_{uuid4().hex[:12]}"
        request.state.request_id = req_id
    return req_id


def ok_response(data: Any, request: Request, status_code: int = 200) -> JSONResponse:
    """Wrap payload in HD01 standard {data, meta} envelope."""
    return JSONResponse(
        status_code=status_code,
        content={
            "data": data,
            "meta": {
                "request_id": get_request_id(request),
                "server_time": utc_now_z(),
            },
        },
    )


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


def error_response(
    request: Request,
    status_code: int,
    code: str,
    message: str,
    field_errors: list[dict[str, Any]] | None = None,
    details: dict[str, Any] | None = None,
) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={
            "error": {
                "code": code,
                "message": message,
                "field_errors": field_errors or [],
                "details": details or {},
                "request_id": get_request_id(request),
            }
        },
    )

from typing import Any

from fastapi import Request
from fastapi.responses import JSONResponse

from app.core.errors import AppError
from app.core.ids import uuid7_str
from app.core.time_utils import to_utc_iso, utc_now

__all__ = ["AppError", "error_response", "get_request_id", "ok_response", "utc_now_z"]


def utc_now_z() -> str:
    """Return ISO-8601 UTC timestamp ending in Z per HD01."""
    return to_utc_iso(utc_now()) or ""


def get_request_id(request: Request) -> str:
    req_id = getattr(request.state, "request_id", None)
    if not req_id:
        req_id = f"req_{uuid7_str().replace('-', '')[:12]}"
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

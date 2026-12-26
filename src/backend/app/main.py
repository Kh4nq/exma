import json
import logging
import time

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import (
    AppError,
    error_response,
    get_request_id,
    ok_response,
    utc_now_z,
)
from app.core.ids import uuid7_str
from app.core.redaction import (
    RedactingFormatter,
    SensitiveLogRedactionFilter,
    redact_sensitive_text,
)
from app.database import get_db
from app.features.auth.router import auth_router, users_router
from app.features.bills.router import bills_router
from app.features.groups.router import (
    claim_proposals_router,
    claim_requests_router,
    claims_router,
    groups_router,
    invitations_router,
)
from app.features.internal.router import internal_router
from app.features.notifications.router import (
    debt_reminders_router,
    devices_router,
    notifications_router,
    payment_profiles_router,
    transfer_payment_router,
    user_payment_profile_router,
)
from app.features.search_stats.router import items_router, stats_router
from app.features.settlements.router import (
    debts_router,
    settlements_router,
    transfers_router,
)


def _configure_logging() -> None:
    root = logging.getLogger()
    if not root.handlers:
        handler = logging.StreamHandler()
        handler.setFormatter(RedactingFormatter("%(message)s"))
        handler.addFilter(SensitiveLogRedactionFilter())
        root.addHandler(handler)
    else:
        for h in root.handlers:
            h.setFormatter(RedactingFormatter("%(message)s"))
            h.addFilter(SensitiveLogRedactionFilter())
    root.setLevel(logging.INFO)


_configure_logging()
_access_logger = logging.getLogger("exma.access")
_error_logger = logging.getLogger("exma.error")
_error_logger.addFilter(SensitiveLogRedactionFilter())

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
)

_cors_origins = [o.strip() for o in settings.cors_origins.split(",") if o.strip()] or ["*"]
app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins,
    allow_credentials=_cors_origins != ["*"],
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=[
        "Authorization",
        "Idempotency-Key",
        "X-Client-Platform",
        "X-Request-ID",
        "Content-Type",
        "Accept",
    ],
    expose_headers=["X-Request-ID", "X-Idempotent-Replayed"],
)


@app.middleware("http")
async def attach_request_id(request: Request, call_next):
    request.state.request_id = (
        request.headers.get("X-Request-ID") or f"req_{uuid7_str().replace('-', '')[:12]}"
    )
    start = time.perf_counter()
    response = await call_next(request)
    duration_ms = round((time.perf_counter() - start) * 1000, 2)
    response.headers["X-Request-ID"] = request.state.request_id
    _access_logger.info(
        json.dumps(
            {
                "ts": utc_now_z(),
                "request_id": request.state.request_id,
                "method": request.method,
                "path": request.url.path,
                "status_code": response.status_code,
                "duration_ms": duration_ms,
            },
            ensure_ascii=False,
        )
    )
    return response


@app.exception_handler(AppError)
async def handle_app_error(request: Request, exc: AppError):
    return error_response(
        request=request,
        status_code=exc.status_code,
        code=exc.code,
        message=exc.message,
        field_errors=exc.field_errors,
        details=exc.details,
    )


def _translate_validation_error(err: dict) -> str:
    """Translate Pydantic v2 validation error items into concise Vietnamese messages."""
    err_type = str(err.get("type") or "")
    ctx = err.get("ctx") or {}
    raw_msg = str(err.get("msg") or "").removeprefix("Value error, ")

    if err_type == "missing":
        return "Trường này là bắt buộc."
    if err_type == "string_too_short":
        return f"Phải có ít nhất {ctx.get('min_length', '')} ký tự.".replace("  ", " ").strip()
    if err_type == "string_too_long":
        return f"Không được vượt quá {ctx.get('max_length', '')} ký tự.".replace("  ", " ").strip()
    if err_type == "too_short":
        return f"Phải có ít nhất {ctx.get('min_length', '')} phần tử.".replace("  ", " ").strip()
    if err_type == "too_long":
        return f"Không được vượt quá {ctx.get('max_length', '')} phần tử.".replace("  ", " ").strip()
    if err_type == "greater_than":
        return f"Giá trị phải lớn hơn {ctx.get('gt', '')}.".strip()
    if err_type == "greater_than_equal":
        return f"Giá trị phải lớn hơn hoặc bằng {ctx.get('ge', '')}.".strip()
    if err_type == "less_than":
        return f"Giá trị phải nhỏ hơn {ctx.get('lt', '')}.".strip()
    if err_type == "less_than_equal":
        return f"Giá trị phải nhỏ hơn hoặc bằng {ctx.get('le', '')}.".strip()
    if err_type in ("int_parsing", "int_type"):
        return "Giá trị phải là số nguyên hợp lệ."
    if err_type in ("float_parsing", "float_type", "decimal_parsing", "decimal_type"):
        return "Giá trị phải là số hợp lệ."
    if err_type in ("bool_parsing", "bool_type"):
        return "Giá trị phải là true hoặc false."
    if err_type in ("date_parsing", "date_from_datetime_parsing", "date_type"):
        return "Ngày không đúng định dạng (YYYY-MM-DD)."
    if err_type in ("string_pattern_mismatch", "uuid_parsing"):
        return "Định dạng dữ liệu không hợp lệ."
    if err_type == "json_invalid":
        return "Nội dung JSON không hợp lệ."
    if err_type == "value_error":
        # Preserve custom Vietnamese validator messages; fallback if English
        if any(ord(ch) > 127 for ch in raw_msg):
            return raw_msg
        return "Giá trị không hợp lệ."
    return "Dữ liệu không hợp lệ."


@app.exception_handler(RequestValidationError)
async def handle_validation_error(request: Request, exc: RequestValidationError):
    fields = []
    for err in exc.errors():
        loc = [str(x) for x in err.get("loc", ())]
        if len(loc) > 1 and loc[0] == "body":
            loc = loc[1:]
        fields.append(
            {
                "field": ".".join(loc),
                "message": _translate_validation_error(err),
            }
        )
    return error_response(
        request=request,
        status_code=422,
        code="VALIDATION_ERROR",
        message="Dữ liệu đầu vào không hợp lệ.",
        field_errors=fields,
    )


@app.exception_handler(HTTPException)
async def handle_http_exception(request: Request, exc: HTTPException):
    return error_response(
        request=request,
        status_code=exc.status_code,
        code="HTTP_ERROR",
        message=str(exc.detail),
    )


@app.exception_handler(Exception)
async def handle_unhandled_error(request: Request, exc: Exception):
    _error_logger.exception(
        "Unhandled 500 request_id=%s method=%s path=%s err=%s",
        get_request_id(request),
        request.method,
        request.url.path,
        redact_sensitive_text(str(exc)),
    )
    return error_response(
        request=request,
        status_code=500,
        code="INTERNAL_ERROR",
        message="Lỗi hệ thống nội bộ.",
    )


def _check_health(request: Request, db: Session):
    try:
        db.execute(text("SELECT 1"))
    except SQLAlchemyError:
        raise AppError(
            status_code=503,
            code="DATABASE_UNAVAILABLE",
            message="Không thể kết nối cơ sở dữ liệu PostgreSQL.",
        )
    return ok_response(
        {
            "status": "ok",
            "database": "up",
            "env": settings.app_env,
            "version": settings.app_version,
            "commit_sha": settings.app_commit_sha.strip() or None,
        },
        request,
    )


@app.get("/health", tags=["Health"])
def health_root(request: Request, db: Session = Depends(get_db)):
    return _check_health(request, db)


@app.get(f"{settings.api_prefix}/health", tags=["Health"])
def health_v1(request: Request, db: Session = Depends(get_db)):
    return _check_health(request, db)


app.include_router(auth_router, prefix=settings.api_prefix)
app.include_router(users_router, prefix=settings.api_prefix)
app.include_router(bills_router, prefix=settings.api_prefix)
app.include_router(debts_router, prefix=settings.api_prefix)
app.include_router(settlements_router, prefix=settings.api_prefix)
app.include_router(transfers_router, prefix=settings.api_prefix)
app.include_router(groups_router, prefix=settings.api_prefix)
app.include_router(invitations_router, prefix=settings.api_prefix)
app.include_router(claims_router, prefix=settings.api_prefix)
app.include_router(claim_requests_router, prefix=settings.api_prefix)
app.include_router(claim_proposals_router, prefix=settings.api_prefix)
app.include_router(items_router, prefix=settings.api_prefix)
app.include_router(stats_router, prefix=settings.api_prefix)
app.include_router(payment_profiles_router, prefix=settings.api_prefix)
app.include_router(user_payment_profile_router, prefix=settings.api_prefix)
app.include_router(transfer_payment_router, prefix=settings.api_prefix)
app.include_router(devices_router, prefix=settings.api_prefix)
app.include_router(notifications_router, prefix=settings.api_prefix)
app.include_router(debt_reminders_router, prefix=settings.api_prefix)
app.include_router(internal_router, prefix=settings.api_prefix)

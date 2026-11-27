from uuid import uuid4

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError, error_response, ok_response
from app.database import get_db
from app.features.auth.router import auth_router, users_router
from app.features.bills.router import bills_router
from app.features.groups.router import claims_router, groups_router, invitations_router
from app.features.search_stats.router import items_router, stats_router
from app.features.settlements.router import obligations_router, settlements_router

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
)


@app.middleware("http")
async def attach_request_id(request: Request, call_next):
    request.state.request_id = request.headers.get("X-Request-ID") or f"req_{uuid4().hex[:12]}"
    response = await call_next(request)
    response.headers["X-Request-ID"] = request.state.request_id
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


@app.exception_handler(RequestValidationError)
async def handle_validation_error(request: Request, exc: RequestValidationError):
    fields = [
        {"field": ".".join(str(x) for x in err["loc"]), "message": err["msg"]}
        for err in exc.errors()
    ]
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
    return error_response(
        request=request,
        status_code=500,
        code="INTERNAL_ERROR",
        message="Lỗi hệ thống nội bộ.",
    )


def _check_health(request: Request, db: Session):
    try:
        db.execute(text("SELECT 1"))
    except Exception:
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
app.include_router(obligations_router, prefix=settings.api_prefix)
app.include_router(settlements_router, prefix=settings.api_prefix)
app.include_router(groups_router, prefix=settings.api_prefix)
app.include_router(invitations_router, prefix=settings.api_prefix)
app.include_router(claims_router, prefix=settings.api_prefix)
app.include_router(items_router, prefix=settings.api_prefix)
app.include_router(stats_router, prefix=settings.api_prefix)

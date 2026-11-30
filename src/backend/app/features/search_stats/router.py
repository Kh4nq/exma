"""FastAPI routers for Item Search, Price History & Monthly Stats (BE6)."""

from __future__ import annotations

from datetime import date

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.search_stats import service
from app.models import User

items_router = APIRouter(prefix="/items", tags=["Search & Price History"])
stats_router = APIRouter(prefix="/stats", tags=["Stats"])


@items_router.get("/search")
def search_items(
    request: Request,
    q: str | None = Query(default=None),
    from_date: date | None = Query(default=None),
    to_date: date | None = Query(default=None),
    merchant: str | None = Query(default=None),
    category_code: str | None = Query(default=None),
    min_unit_price_vnd: int | None = Query(default=None, ge=0),
    max_unit_price_vnd: int | None = Query(default=None, ge=0),
    limit: int = Query(default=20, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.search_items(
        db,
        current_user_id=current_user.id,
        q=q,
        from_date=from_date,
        to_date=to_date,
        merchant=merchant,
        category_code=category_code,
        min_unit_price_vnd=min_unit_price_vnd,
        max_unit_price_vnd=max_unit_price_vnd,
        limit=limit,
        offset=offset,
    )
    return ok_response(data, request)


@items_router.get("/price-history")
def get_price_history(
    request: Request,
    normalized_name: str = Query(..., min_length=1),
    unit: str | None = Query(default=None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_price_history(
        db,
        current_user_id=current_user.id,
        normalized_name=normalized_name,
        unit=unit,
    )
    return ok_response(data, request)


@stats_router.get("/monthly")
def get_monthly_stats(
    request: Request,
    month: str = Query(..., description="YYYY-MM"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_monthly_stats(
        db,
        current_user_id=current_user.id,
        month=month,
    )
    return ok_response(data, request)


@stats_router.get("/monthly/items")
def get_monthly_stats_items(
    request: Request,
    month: str = Query(..., description="YYYY-MM"),
    category_code: str | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_monthly_stats_items(
        db,
        current_user_id=current_user.id,
        month=month,
        category_code=category_code,
        limit=limit,
        offset=offset,
    )
    return ok_response(data, request)

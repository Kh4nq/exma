"""FastAPI routers cho Auth & Users (BE2)."""

from __future__ import annotations

from fastapi import APIRouter, Depends, Query, Request
from pydantic import EmailStr
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.database import get_db
from app.features.auth import service
from app.features.auth.deps import get_current_user, get_email_adapter
from app.features.auth.email_adapter import EmailSender
from app.features.auth.schemas import (
    ChallengeOut,
    LoginRequest,
    RegisterRequest,
    ResendOtpRequest,
    TokenOut,
    UserLookupOut,
    UserOut,
    VerifyOtpRequest,
)
from app.models import User

auth_router = APIRouter(prefix="/auth", tags=["Auth"])
users_router = APIRouter(prefix="/users", tags=["Users"])


@auth_router.post("/register", status_code=201)
def register(
    body: RegisterRequest,
    request: Request,
    db: Session = Depends(get_db),
    email_sender: EmailSender = Depends(get_email_adapter),
):
    result = service.register(
        db=db,
        display_name=body.display_name,
        email=str(body.email),
        password=body.password,
        email_sender=email_sender,
    )
    return ok_response(ChallengeOut(**result).model_dump(), request, status_code=201)


@auth_router.post("/login")
def login(
    body: LoginRequest,
    request: Request,
    db: Session = Depends(get_db),
    email_sender: EmailSender = Depends(get_email_adapter),
):
    result = service.login(
        db=db,
        email=str(body.email),
        password=body.password,
        email_sender=email_sender,
    )
    return ok_response(ChallengeOut(**result).model_dump(), request)


@auth_router.post("/verify-otp")
def verify_otp(
    body: VerifyOtpRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    result = service.verify_otp(
        db=db,
        email=str(body.email),
        purpose=body.purpose,
        code=body.code,
    )
    return ok_response(TokenOut(**result).model_dump(), request)


@auth_router.post("/resend-otp")
def resend_otp(
    body: ResendOtpRequest,
    request: Request,
    db: Session = Depends(get_db),
    email_sender: EmailSender = Depends(get_email_adapter),
):
    result = service.resend_otp(
        db=db,
        email=str(body.email),
        purpose=body.purpose,
        email_sender=email_sender,
    )
    return ok_response(ChallengeOut(**result).model_dump(), request)


@auth_router.post("/logout")
def logout(
    request: Request,
    current_user: User = Depends(get_current_user),
):
    return ok_response(
        {"logged_out": True, "user_id": current_user.id},
        request,
    )


@users_router.get("/me")
def get_me(
    request: Request,
    current_user: User = Depends(get_current_user),
):
    out = UserOut(
        id=current_user.id,
        email=current_user.email,
        display_name=current_user.display_name,
        is_verified=current_user.is_verified,
        created_at=current_user.created_at.isoformat(),
    )
    return ok_response(out.model_dump(), request)


@users_router.get("/lookup")
def lookup_user(
    request: Request,
    email: EmailStr = Query(..., description="Email cần tra cứu"),
    db: Session = Depends(get_db),
    _current_user: User = Depends(get_current_user),
):
    user = service.lookup_user_by_email(db, str(email))
    out = UserLookupOut(
        id=user.id,
        email=user.email,
        display_name=user.display_name,
    )
    return ok_response(out.model_dump(), request)

import re

from fastapi import APIRouter, Depends, HTTPException, status
from google.auth.exceptions import GoogleAuthError
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token
from sqlalchemy import or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.config import settings
from app.dependencies import get_current_user
from app.models import User, UserRole
from app.schemas import AuthOut, GoogleLoginIn, LoginIn, RegisterIn, UserOut
from app.security import create_access_token, hash_password, verify_password

router = APIRouter(prefix="/auth", tags=["authentication"])


def _auth_response(user: User) -> AuthOut:
    return AuthOut(
        access_token=create_access_token(user.id, user.role.value),
        user=UserOut.model_validate(user),
    )


@router.post("/register", response_model=AuthOut, status_code=status.HTTP_201_CREATED)
def register(payload: RegisterIn, db: Session = Depends(get_db)) -> AuthOut:
    username = payload.username.strip().lower()
    email = str(payload.email).strip().lower()
    existing = db.scalar(
        select(User).where(or_(User.username == username, User.email == email))
    )
    if existing:
        if existing.username == username:
            raise HTTPException(status_code=409, detail="Nama pengguna sudah digunakan")
        raise HTTPException(status_code=409, detail="Email sudah terdaftar")

    user = User(
        full_name=payload.full_name.strip(),
        username=username,
        email=email,
        password_hash=hash_password(payload.password),
        role=UserRole.user,
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=409, detail="Email atau nama pengguna sudah digunakan")
    db.refresh(user)
    return _auth_response(user)


@router.post("/login", response_model=AuthOut)
def login(payload: LoginIn, db: Session = Depends(get_db)) -> AuthOut:
    identifier = payload.identifier.strip().lower()
    user = db.scalar(
        select(User).where(or_(User.email == identifier, User.username == identifier))
    )
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Email/nama pengguna atau kata sandi salah")
    return _auth_response(user)


def _google_username(db: Session, email: str) -> str:
    local_part = email.partition("@")[0].lower()
    base = re.sub(r"[^a-z0-9_]", "_", local_part).strip("_")[:32]
    if len(base) < 3:
        base = "player"
    candidate = base
    suffix = 1
    while db.scalar(select(User.id).where(User.username == candidate)) is not None:
        tail = f"_{suffix}"
        candidate = f"{base[:32 - len(tail)]}{tail}"
        suffix += 1
    return candidate


@router.post("/google", response_model=AuthOut)
def login_with_google(
    payload: GoogleLoginIn, db: Session = Depends(get_db)
) -> AuthOut:
    if not settings.google_client_id:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Login Google belum dikonfigurasi di server.",
        )
    try:
        claims = id_token.verify_oauth2_token(
            payload.id_token,
            google_requests.Request(),
            settings.google_client_id,
        )
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token Google tidak valid atau sudah kedaluwarsa.",
        ) from exc
    except GoogleAuthError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Layanan verifikasi Google sedang tidak tersedia.",
        ) from exc

    google_id = claims.get("sub")
    email = claims.get("email")
    if not isinstance(google_id, str) or not google_id or not isinstance(email, str):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token Google tidak memuat identitas akun yang diperlukan.",
        )
    email = email.strip().lower()
    if claims.get("email_verified") is not True:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email akun Google belum terverifikasi.",
        )

    user = db.scalar(select(User).where(User.google_id == google_id))
    if user is None:
        user = db.scalar(select(User).where(User.email == email))
        if user is not None:
            email_is_google_authoritative = email.endswith("@gmail.com") or bool(
                claims.get("hd")
            )
            if not email_is_google_authoritative:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Email sudah terdaftar. Masuk dengan email dan kata sandi akun tersebut.",
                )
            if user.google_id not in (None, google_id):
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Email ini sudah terhubung ke akun Google lain.",
                )
            user.google_id = google_id
        else:
            name = claims.get("name")
            picture = claims.get("picture")
            user = User(
                full_name=(
                    name.strip()[:120]
                    if isinstance(name, str) and name.strip()
                    else email[:120]
                ),
                username=_google_username(db, email),
                email=email,
                google_id=google_id,
                avatar_url=(picture[:2048] if isinstance(picture, str) else None),
                role=UserRole.user,
            )
            db.add(user)

    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        existing = db.scalar(select(User).where(User.google_id == google_id))
        if existing is None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Akun Google tidak dapat dibuat karena terjadi konflik data.",
            ) from exc
        user = existing
    db.refresh(user)
    return _auth_response(user)


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)) -> User:
    return user

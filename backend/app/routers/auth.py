from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user
from app.models import User, UserRole
from app.schemas import AuthOut, LoginIn, RegisterIn, UserOut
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


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)) -> User:
    return user

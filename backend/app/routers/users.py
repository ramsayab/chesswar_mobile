from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import desc, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.audit import record_admin_action
from app.dependencies import get_current_user, require_admin
from app.models import AuditLog, Match, MatchOutcome, User, UserRole
from app.schemas import AdminUserCreate, AdminUserUpdate, AuditLogOut, LeaderboardEntry, UserOut, UserUpdateIn
from app.security import hash_password

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/admin/audit", response_model=list[AuditLogOut])
def admin_audit_logs(
    limit: int = 100,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> list[dict]:
    rows = db.execute(
        select(AuditLog, User.username)
        .outerjoin(User, User.id == AuditLog.actor_user_id)
        .order_by(desc(AuditLog.created_at))
        .limit(min(max(limit, 1), 500))
    ).all()
    return [
        {
            "id": log.id,
            "actor_username": username,
            "action": log.action,
            "target_type": log.target_type,
            "target_id": log.target_id,
            "details": log.details,
            "created_at": log.created_at,
        }
        for log, username in rows
    ]


@router.get("/admin", response_model=list[UserOut])
def admin_list_users(
    db: Session = Depends(get_db), _: User = Depends(require_admin)
) -> list[User]:
    return list(db.scalars(select(User).order_by(User.created_at.desc()).limit(500)))


@router.post("/admin", response_model=UserOut, status_code=status.HTTP_201_CREATED)
def admin_create_user(
    payload: AdminUserCreate,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> User:
    if payload.role == UserRole.super_admin and actor.role != UserRole.super_admin:
        raise HTTPException(status_code=403, detail="Hanya super admin dapat membuat super admin")
    user = User(
        full_name=payload.full_name.strip(),
        username=payload.username.strip().lower(),
        email=str(payload.email).strip().lower(),
        password_hash=hash_password(payload.password),
        role=payload.role,
    )
    db.add(user)
    record_admin_action(db, actor, action="create", target_type="user", details={"username": user.username})
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=409, detail="Email atau nama pengguna sudah digunakan")
    db.refresh(user)
    return user


@router.patch("/admin/{user_id}", response_model=UserOut)
def admin_update_user(
    user_id: str,
    payload: AdminUserUpdate,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> User:
    from uuid import UUID
    try:
        target_id = UUID(user_id)
    except ValueError:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")
    user = db.get(User, target_id)
    if user is None:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")
    if user.id == actor.id:
        raise HTTPException(status_code=400, detail="Admin tidak dapat mengubah akunnya sendiri dari menu ini")
    if user.role == UserRole.super_admin and actor.role != UserRole.super_admin:
        raise HTTPException(status_code=403, detail="Tidak dapat mengubah super admin")
    values = payload.model_dump(exclude_unset=True, exclude_none=True)
    if values.get("role") == UserRole.super_admin and actor.role != UserRole.super_admin:
        raise HTTPException(status_code=403, detail="Hanya super admin dapat menetapkan peran super admin")
    changed_fields = [field for field in values if field != "password"]
    for field, value in values.items():
        if field == "password":
            user.password_hash = hash_password(value)
            continue
        if isinstance(value, str):
            value = value.strip()
            if field == "username" or field == "email":
                value = value.lower()
        setattr(user, field, value)
    record_admin_action(
        db, actor, action="update", target_type="user", target_id=user.id,
        details={"fields": changed_fields, "password_reset": "password" in values},
    )
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=409, detail="Email atau nama pengguna sudah digunakan")
    db.refresh(user)
    return user


@router.delete("/admin/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
def admin_delete_user(
    user_id: str,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> None:
    from uuid import UUID
    try:
        target_id = UUID(user_id)
    except ValueError:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")
    user = db.get(User, target_id)
    if user is None:
        return
    if user.id == actor.id:
        raise HTTPException(status_code=400, detail="Admin tidak dapat menghapus akunnya sendiri")
    if user.role == UserRole.super_admin and actor.role != UserRole.super_admin:
        raise HTTPException(status_code=403, detail="Tidak dapat menghapus super admin")
    record_admin_action(db, actor, action="delete", target_type="user", target_id=user.id,
                        details={"username": user.username})
    db.delete(user)
    db.commit()


@router.get("/me", response_model=UserOut)
def get_profile(user: User = Depends(get_current_user)) -> User:
    return user


@router.patch("/me", response_model=UserOut)
def update_profile(
    payload: UserUpdateIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> User:
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(user, field, value.strip() if isinstance(value, str) else value)
    db.commit()
    db.refresh(user)
    return user


@router.get("/leaderboard", response_model=list[LeaderboardEntry])
def leaderboard(limit: int = 20, db: Session = Depends(get_db)) -> list[LeaderboardEntry]:
    users = db.scalars(select(User).order_by(desc(User.total_xp), User.username).limit(min(limit, 100)))
    return [
        LeaderboardEntry(
            username=user.username,
            avatar_url=user.avatar_url,
            total_xp=user.total_xp,
            level=user.total_xp // 1000 + 1,
        )
        for user in users
    ]


@router.get("/me/stats")
def get_my_stats(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> dict:
    total, wins, losses, draws, average = db.query(
        func.count(Match.id),
        func.count(Match.id).filter(Match.outcome == MatchOutcome.win),
        func.count(Match.id).filter(Match.outcome == MatchOutcome.loss),
        func.count(Match.id).filter(Match.outcome == MatchOutcome.draw),
        func.coalesce(func.avg(Match.total_time), 0),
    ).filter(Match.user_id == user.id).one()
    powers = db.execute(
        select(Match.power_type, func.count(Match.id))
        .where(Match.user_id == user.id)
        .group_by(Match.power_type)
    ).all()
    return {
        "total_matches": total,
        "wins": wins,
        "losses": losses,
        "draws": draws,
        "win_rate": round(wins / total, 4) if total else 0,
        "average_seconds": round(average),
        "power_usage": {power.value: count for power, count in powers},
        "total_xp": user.total_xp,
        "level": user.total_xp // 1000 + 1,
    }

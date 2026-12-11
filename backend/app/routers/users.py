from fastapi import APIRouter, Depends
from sqlalchemy import desc, func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user
from app.models import Match, MatchOutcome, User
from app.schemas import LeaderboardEntry, UserOut, UserUpdateIn

router = APIRouter(prefix="/users", tags=["users"])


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

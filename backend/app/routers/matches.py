from fastapi import APIRouter, Depends, Query
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user, require_admin
from app.models import Match, MatchOutcome, User
from app.schemas import AdminMatchOut, MatchCreate, MatchOut

router = APIRouter(prefix="/matches", tags=["matches"])


@router.get("/admin", response_model=list[AdminMatchOut])
def list_all_matches(
    limit: int = Query(default=100, ge=1, le=500),
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> list[dict]:
    rows = db.execute(
        select(Match, User.username, User.email)
        .join(User, User.id == Match.user_id)
        .order_by(desc(Match.created_at))
        .limit(limit)
    ).all()
    return [
        {
            "id": match.id,
            "outcome": match.outcome,
            "total_time": match.total_time,
            "power_type": match.power_type,
            "difficulty": match.difficulty,
            "xp_earned": match.xp_earned,
            "bot_model_version": match.bot_model_version,
            "move_history": match.move_history,
            "created_at": match.created_at,
            "username": username,
            "email": email,
        }
        for match, username, email in rows
    ]


def _xp_for(outcome: MatchOutcome, difficulty: int) -> int:
    rewards = {1: (100, 25), 2: (200, 50), 3: (300, 75)}
    win_xp, loss_xp = rewards[difficulty]
    if outcome == MatchOutcome.win:
        return win_xp
    # Draws and any non-win result receive the same reward as a loss.
    return loss_xp


@router.post("", response_model=MatchOut, status_code=201)
def create_match(
    payload: MatchCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> Match:
    xp = _xp_for(payload.outcome, payload.difficulty)
    match = Match(user_id=user.id, xp_earned=xp, **payload.model_dump())
    user.total_xp += xp
    db.add(match)
    db.commit()
    db.refresh(match)
    return match


@router.get("/me", response_model=list[MatchOut])
def list_my_matches(
    limit: int = Query(default=50, ge=1, le=100),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> list[Match]:
    return list(
        db.scalars(
            select(Match)
            .where(Match.user_id == user.id)
            .order_by(desc(Match.created_at))
            .limit(limit)
        )
    )

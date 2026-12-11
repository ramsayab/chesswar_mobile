from fastapi import APIRouter, Depends, Query
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user
from app.models import Match, MatchOutcome, User
from app.schemas import MatchCreate, MatchOut

router = APIRouter(prefix="/matches", tags=["matches"])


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

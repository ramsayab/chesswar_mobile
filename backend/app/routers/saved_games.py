from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user
from app.models import SavedGame, User
from app.schemas import SavedGameOut, SavedGameUpsert

router = APIRouter(prefix="/saved-game", tags=["saved games"])


@router.get("", response_model=SavedGameOut)
def get_saved_game(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> SavedGame:
    game = db.scalar(select(SavedGame).where(SavedGame.user_id == user.id))
    if game is None:
        raise HTTPException(status_code=404, detail="Tidak ada game yang disimpan")
    return game


@router.put("", response_model=SavedGameOut)
def save_game(
    payload: SavedGameUpsert,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedGame:
    game = db.scalar(select(SavedGame).where(SavedGame.user_id == user.id))
    if game is None:
        game = SavedGame(user_id=user.id, **payload.model_dump())
        db.add(game)
    else:
        for field, value in payload.model_dump().items():
            setattr(game, field, value)
    db.commit()
    db.refresh(game)
    return game


@router.delete("", status_code=204)
def delete_saved_game(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> None:
    game = db.scalar(select(SavedGame).where(SavedGame.user_id == user.id))
    if game is not None:
        db.delete(game)
        db.commit()

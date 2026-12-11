from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import require_admin
from app.models import ChessTip, User
from app.schemas import TipCreate, TipOut

router = APIRouter(prefix="/tips", tags=["chess tips"])


@router.get("", response_model=list[TipOut])
def list_tips(db: Session = Depends(get_db)) -> list[ChessTip]:
    return list(db.scalars(select(ChessTip).order_by(desc(ChessTip.created_at)).limit(100)))


@router.post("", response_model=TipOut, status_code=status.HTTP_201_CREATED)
def create_tip(
    payload: TipCreate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> ChessTip:
    tip = ChessTip(**payload.model_dump())
    db.add(tip)
    db.commit()
    db.refresh(tip)
    return tip


@router.delete("/{tip_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_tip(
    tip_id: int,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> None:
    tip = db.get(ChessTip, tip_id)
    if tip is None:
        raise HTTPException(status_code=404, detail="Tips tidak ditemukan")
    db.delete(tip)
    db.commit()

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.audit import record_admin_action
from app.dependencies import require_admin
from app.models import ChessTip, User
from app.schemas import TipCreate, TipOut, TipUpdate

router = APIRouter(prefix="/tips", tags=["chess tips"])


@router.get("", response_model=list[TipOut])
def list_tips(db: Session = Depends(get_db)) -> list[ChessTip]:
    return list(db.scalars(select(ChessTip).order_by(desc(ChessTip.created_at)).limit(100)))


@router.post("", response_model=TipOut, status_code=status.HTTP_201_CREATED)
def create_tip(
    payload: TipCreate,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> ChessTip:
    tip = ChessTip(**payload.model_dump())
    db.add(tip)
    record_admin_action(db, actor, action="create", target_type="tip", details={"author": tip.author})
    db.commit()
    db.refresh(tip)
    return tip


@router.delete("/{tip_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_tip(
    tip_id: int,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> None:
    tip = db.get(ChessTip, tip_id)
    if tip is None:
        raise HTTPException(status_code=404, detail="Tips tidak ditemukan")
    record_admin_action(db, actor, action="delete", target_type="tip", target_id=tip.id,
                        details={"author": tip.author})
    db.delete(tip)
    db.commit()


@router.patch("/{tip_id}", response_model=TipOut)
def update_tip(
    tip_id: int,
    payload: TipUpdate,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> ChessTip:
    tip = db.get(ChessTip, tip_id)
    if tip is None:
        raise HTTPException(status_code=404, detail="Tips tidak ditemukan")
    for field, value in payload.model_dump(exclude_unset=True, exclude_none=True).items():
        setattr(tip, field, value.strip())
    record_admin_action(db, actor, action="update", target_type="tip", target_id=tip.id,
                        details={"author": tip.author})
    db.commit()
    db.refresh(tip)
    return tip

from datetime import datetime, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user, require_admin
from app.models import Puzzle, PuzzleAttempt, User
from app.schemas import (
    PuzzleAttemptIn,
    PuzzleAttemptOut,
    PuzzleCreate,
    PuzzleOut,
    PuzzleMoveOut,
)

router = APIRouter(prefix="/puzzles", tags=["puzzles"])


@router.get("", response_model=list[PuzzleOut])
def list_puzzles(
    difficulty: str | None = Query(default=None, pattern="^(easy|medium|hard)$"),
    limit: int = Query(default=50, ge=1, le=100),
    db: Session = Depends(get_db),
) -> list[Puzzle]:
    query = select(Puzzle).order_by(desc(Puzzle.created_at)).limit(limit)
    if difficulty:
        query = query.where(Puzzle.difficulty == difficulty)
    return list(db.scalars(query))


@router.get("/{puzzle_id}", response_model=PuzzleOut)
def get_puzzle(puzzle_id: UUID, db: Session = Depends(get_db)) -> Puzzle:
    puzzle = db.get(Puzzle, puzzle_id)
    if puzzle is None:
        raise HTTPException(status_code=404, detail="Puzzle tidak ditemukan")
    return puzzle


@router.post("/{puzzle_id}/attempt", response_model=PuzzleMoveOut)
def record_attempt(
    puzzle_id: UUID,
    payload: PuzzleAttemptIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> PuzzleMoveOut:
    puzzle = db.get(Puzzle, puzzle_id)
    if puzzle is None:
        raise HTTPException(status_code=404, detail="Puzzle tidak ditemukan")
    user_moves = payload.moves
    solution = puzzle.solution
    correct = all(
        index * 2 < len(solution) and solution[index * 2] == move
        for index, move in enumerate(user_moves)
    )
    if not correct:
        _increment_attempt(db, user.id, puzzle_id, solved=False)
        return PuzzleMoveOut(correct=False, solved=False)

    response_index = len(user_moves) * 2 - 1
    response_move = solution[response_index] if response_index < len(solution) else None
    solved = len(user_moves) * 2 >= len(solution)
    if solved:
        _increment_attempt(db, user.id, puzzle_id, solved=True)
    return PuzzleMoveOut(correct=True, solved=solved, response_move=response_move)


def _increment_attempt(
    db: Session, user_id, puzzle_id: UUID, *, solved: bool
) -> None:
    attempt = db.scalar(
        select(PuzzleAttempt).where(
            PuzzleAttempt.user_id == user_id,
            PuzzleAttempt.puzzle_id == puzzle_id,
        )
    )
    if attempt is None:
        attempt = PuzzleAttempt(user_id=user_id, puzzle_id=puzzle_id, attempts=0)
        db.add(attempt)
    attempt.attempts += 1
    if solved:
        attempt.solved = True
        attempt.solved_at = datetime.now(timezone.utc)
    db.commit()


@router.get("/me/attempts", response_model=list[PuzzleAttemptOut])
def list_my_attempts(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> list[PuzzleAttempt]:
    return list(
        db.scalars(
            select(PuzzleAttempt)
            .where(PuzzleAttempt.user_id == user.id)
            .order_by(desc(PuzzleAttempt.updated_at))
        )
    )


@router.post("", response_model=PuzzleOut, status_code=status.HTTP_201_CREATED)
def create_puzzle(
    payload: PuzzleCreate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> Puzzle:
    puzzle = Puzzle(**payload.model_dump())
    db.add(puzzle)
    db.commit()
    db.refresh(puzzle)
    return puzzle


@router.delete("/{puzzle_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_puzzle(
    puzzle_id: UUID,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> None:
    puzzle = db.get(Puzzle, puzzle_id)
    if puzzle is not None:
        db.delete(puzzle)
        db.commit()

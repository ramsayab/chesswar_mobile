import json
import logging
from datetime import datetime, timezone
from uuid import UUID

import chess
import httpx
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.audit import record_admin_action
from app.config import settings
from app.dependencies import get_current_user, require_admin
from app.models import Puzzle, PuzzleAttempt, User
from app.schemas import (
    PuzzleAttemptIn,
    PuzzleAttemptOut,
    PuzzleCreate,
    PuzzleOut,
    PuzzleAdminOut,
    PuzzleMoveOut,
    PuzzleUpdate,
    PuzzleGenerateIn,
    PuzzleGeneratedDraft,
)

router = APIRouter(prefix="/puzzles", tags=["puzzles"])
logger = logging.getLogger(__name__)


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


@router.get("/admin", response_model=list[PuzzleAdminOut])
def list_puzzles_for_admin(
    db: Session = Depends(get_db), _: User = Depends(require_admin)
) -> list[Puzzle]:
    return list(db.scalars(select(Puzzle).order_by(desc(Puzzle.created_at)).limit(100)))


@router.post("/admin/generate", response_model=PuzzleGeneratedDraft)
def generate_admin_puzzle(
    payload: PuzzleGenerateIn,
    _: User = Depends(require_admin),
) -> PuzzleGeneratedDraft:
    if not settings.gemini_api_key:
        raise HTTPException(
            status_code=503,
            detail="Gemini belum dikonfigurasi. Isi GEMINI_API_KEY di backend/.env.",
        )

    schema = {
        "type": "OBJECT",
        "properties": {
            "candidates": {
                "type": "ARRAY",
                "items": {
                    "type": "OBJECT",
                    "properties": {
                        "name": {"type": "STRING"},
                        "diff_label": {"type": "STRING"},
                        "fen": {"type": "STRING"},
                        "description": {"type": "STRING"},
                        "side_to_move": {
                            "type": "STRING",
                            "enum": ["white", "black"],
                        },
                    },
                    "required": [
                        "name",
                        "diff_label",
                        "fen",
                        "description",
                        "side_to_move",
                    ],
                },
            }
        },
        "required": ["candidates"],
    }
    last_validation_error = "Respons Gemini tidak sesuai format puzzle."
    endpoint = (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        f"{settings.gemini_model}:generateContent"
    )
    # Keep this to one Gemini request per tap: retries consumed tokens and
    # doubled the wait even when a generated position failed local validation.
    for _attempt in range(1):
        prompt = (
            "Create eight distinct candidate standard-chess puzzle positions, "
            "ordered with the most certain candidate first. "
            f"Difficulty: {payload.difficulty.value}. The side to move should have a "
            f"forced checkmate in exactly {payload.moves_limit} of their moves. "
            "For each candidate return a valid six-field FEN and concise Indonesian name, difficulty label, "
            "and hint. Do not return a move sequence; the server independently finds "
            "and verifies the forced mating line. Before including a candidate, check "
            "that every legal defense still allows mate within the requested number "
            "of moves, and that the side to move has no shorter forced mate. "
            "Prefer simple sparse endgames with at most 5 pieces total: both kings "
            "and one or two queens or rooks. Ensure each FEN is legal, its active "
            "color matches side_to_move, and its side to move is not already in checkmate. "
            "Return all eight candidates with short descriptions. Do not include markdown."
        )
        try:
            response = httpx.post(
                endpoint,
                headers={"x-goog-api-key": settings.gemini_api_key},
                json={
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {
                        "responseMimeType": "application/json",
                        "responseSchema": schema,
                        "temperature": 0.35,
                        # Gemini 3.8 Flash defaults to medium thinking. That
                        # reasoning and the visible JSON share this output cap;
                        # lower the effort and reserve enough room for both.
                        "thinkingConfig": {"thinkingLevel": "LOW"},
                        "maxOutputTokens": 4096,
                    },
                },
                # Flash can take longer when it has to construct a chess
                # position. Keep a single request per tap.
                timeout=httpx.Timeout(90, connect=10),
            )
        except httpx.TimeoutException:
            raise HTTPException(status_code=504, detail="Gemini terlalu lama merespons.")
        except httpx.HTTPError:
            raise HTTPException(status_code=502, detail="Tidak dapat menghubungi Gemini.")

        if response.status_code == 429:
            raise HTTPException(status_code=429, detail="Kuota gratis Gemini sedang habis. Coba lagi nanti.")
        if response.status_code >= 400:
            try:
                upstream_detail = response.json().get("error", {}).get("message", "")
            except (ValueError, AttributeError):
                upstream_detail = ""
            detail = f"Gemini error {response.status_code}"
            if upstream_detail:
                detail += f": {upstream_detail[:240]}"
            raise HTTPException(status_code=502, detail=detail)
        try:
            result = response.json()
            if not isinstance(result, dict):
                raise ValueError("Respons Gemini bukan objek JSON")
            candidates = result.get("candidates")
            if not isinstance(candidates, list) or not candidates:
                raise ValueError("Gemini tidak mengembalikan kandidat puzzle")
            gemini_candidate = candidates[0]
            finish_reason = gemini_candidate.get("finishReason")
            usage = result.get("usageMetadata", {})
            logger.info(
                "Gemini puzzle response model=%s response_id=%s finish=%s "
                "prompt_tokens=%s output_tokens=%s thought_tokens=%s total_tokens=%s",
                result.get("modelVersion", settings.gemini_model),
                result.get("responseId"),
                finish_reason,
                usage.get("promptTokenCount"),
                usage.get("candidatesTokenCount"),
                usage.get("thoughtsTokenCount"),
                usage.get("totalTokenCount"),
            )
            if finish_reason == "MAX_TOKENS":
                raise ValueError(
                    "Gemini mencapai batas token saat berpikir atau menyusun puzzle; "
                    "coba lagi dengan batas langkah lebih rendah"
                )
            parts = gemini_candidate.get("content", {}).get("parts", [])
            text = "".join(
                part.get("text", "")
                for part in parts
                if isinstance(part, dict)
                and not part.get("thought")
                and isinstance(part.get("text"), str)
            )
            if not text:
                raise ValueError("Gemini mengembalikan konten kosong")
            # Structured output should be plain JSON. Some model responses
            # still wrap it in a code fence, so accept that harmless wrapper.
            cleaned_text = text.strip()
            if cleaned_text.startswith("```"):
                cleaned_text = cleaned_text.removeprefix("```json").removeprefix("```")
                cleaned_text = cleaned_text.removesuffix("```").strip()
            generated_data = json.loads(cleaned_text)
            if not isinstance(generated_data, dict):
                raise ValueError("Hasil Gemini harus berupa objek JSON")
            position_candidates = generated_data.get("candidates")
            if not isinstance(position_candidates, list) or not position_candidates:
                raise ValueError("Gemini tidak mengembalikan kandidat posisi puzzle")

            for position_data in position_candidates[:8]:
                try:
                    if not isinstance(position_data, dict):
                        raise ValueError("Kandidat posisi puzzle harus berupa objek")
                    draft_data = {
                        **position_data,
                        "difficulty": payload.difficulty.value,
                        "moves_limit": payload.moves_limit,
                        "source": "ai",
                    }
                    draft_data["solution"] = _generate_verified_solution(
                        draft_data["fen"],
                        draft_data["side_to_move"],
                        payload.moves_limit,
                    )
                    draft = PuzzleGeneratedDraft.model_validate(draft_data)
                    _validate_generated_line(draft)
                    return draft
                except Exception as exc:
                    last_validation_error = str(exc)[:300]
                    logger.warning("Gemini puzzle candidate rejected: %s", last_validation_error)
        except Exception as exc:
            last_validation_error = str(exc)[:300]
            logger.warning("Gemini puzzle draft rejected: %s", last_validation_error)

    raise HTTPException(
        status_code=502,
        detail=(
            "Hasil Gemini tidak lolos validasi catur: "
            f"{last_validation_error}. Coba generate ulang."
        ),
    )


def _validate_generated_line(draft: PuzzleGeneratedDraft) -> None:
    board = chess.Board(draft.fen)
    if not board.is_valid():
        raise ValueError("FEN tidak menggambarkan posisi catur yang legal")
    expected_turn = chess.WHITE if draft.side_to_move.value == "white" else chess.BLACK
    if board.turn != expected_turn:
        raise ValueError("Giliran pada FEN tidak sesuai side_to_move")
    if len(draft.solution) != draft.moves_limit * 2 - 1:
        raise ValueError("Jumlah langkah solusi tidak sesuai batas langkah")
    for move_uci in draft.solution:
        if board.is_game_over():
            raise ValueError("Solusi masih memiliki langkah setelah game selesai")
        board.push_uci(move_uci)
    if not board.is_checkmate():
        raise ValueError("Langkah terakhir solusi tidak menghasilkan skakmat")


def _generate_verified_solution(
    fen: str,
    side_to_move: str,
    moves_limit: int,
) -> list[str]:
    board = chess.Board(fen)
    if not board.is_valid():
        raise ValueError("FEN tidak menggambarkan posisi catur yang legal")
    expected_turn = chess.WHITE if side_to_move == "white" else chess.BLACK
    if board.turn != expected_turn:
        raise ValueError("Giliran pada FEN tidak sesuai side_to_move")
    piece_count = len(board.piece_map())
    if piece_count > 7:
        raise ValueError("Posisi Gemini terlalu padat untuk diverifikasi")
    expected_plies = moves_limit * 2 - 1
    solution = _find_mating_line(board, expected_plies)
    if solution is None:
        raise ValueError(
            "Backend tidak menemukan mate paksa dalam "
            f"{moves_limit} langkah pada posisi yang dibuat Gemini"
        )
    return solution


def _find_mating_line(
    board: chess.Board,
    plies: int,
    *,
    node_limit: int = 500_000,
) -> list[str] | None:
    """Find a forced mate strategy, returning its principal variation."""
    visited = 0
    mating_side = board.turn

    def search(remaining: int) -> list[str] | None:
        nonlocal visited
        visited += 1
        if visited > node_limit:
            return None
        if remaining == 0:
            return [] if board.is_checkmate() else None
        if board.is_game_over(claim_draw=False):
            return None

        legal_moves = list(board.legal_moves)
        if not legal_moves:
            return None
        legal_moves.sort(
            key=lambda move: (
                board.is_capture(move),
                board.gives_check(move),
                move.promotion is not None,
            ),
            reverse=True,
        )
        if board.turn == mating_side:
            # The solver needs one move that works against every defense.
            for move in legal_moves:
                board.push(move)
                continuation = search(remaining - 1)
                board.pop()
                if continuation is not None:
                    return [move.uci(), *continuation]
                if visited > node_limit:
                    break
            return None

        # The defending side may choose any legal reply. A candidate only
        # counts as a forced mate if every reply still has a mating strategy.
        principal_variation: list[str] | None = None
        for move in legal_moves:
            board.push(move)
            continuation = search(remaining - 1)
            board.pop()
            if continuation is None:
                return None
            if principal_variation is None:
                principal_variation = [move.uci(), *continuation]
            if visited > node_limit:
                return None
        return principal_variation

    return search(plies)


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
    actor: User = Depends(require_admin),
) -> Puzzle:
    puzzle = Puzzle(**payload.model_dump())
    db.add(puzzle)
    record_admin_action(db, actor, action="create", target_type="puzzle", details={"name": puzzle.name})
    db.commit()
    db.refresh(puzzle)
    return puzzle


@router.delete("/{puzzle_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_puzzle(
    puzzle_id: UUID,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> None:
    puzzle = db.get(Puzzle, puzzle_id)
    if puzzle is not None:
        record_admin_action(db, actor, action="delete", target_type="puzzle", target_id=puzzle.id,
                            details={"name": puzzle.name})
        db.delete(puzzle)
        db.commit()


@router.patch("/{puzzle_id}", response_model=PuzzleOut)
def update_puzzle(
    puzzle_id: UUID,
    payload: PuzzleUpdate,
    db: Session = Depends(get_db),
    actor: User = Depends(require_admin),
) -> Puzzle:
    puzzle = db.get(Puzzle, puzzle_id)
    if puzzle is None:
        raise HTTPException(status_code=404, detail="Puzzle tidak ditemukan")
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(puzzle, field, value)
    record_admin_action(db, actor, action="update", target_type="puzzle", target_id=puzzle.id,
                        details={"name": puzzle.name})
    db.commit()
    db.refresh(puzzle)
    return puzzle

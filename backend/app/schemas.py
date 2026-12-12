import re
import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

from app.models import MatchOutcome, PowerType, PuzzleDifficulty, PuzzleSide, PuzzleSource, UserRole


_UCI_MOVE_PATTERN = re.compile(r"^[a-h][1-8][a-h][1-8][qrbn]?$", re.IGNORECASE)


def _normalize_uci_moves(moves: list[str], error_message: str) -> list[str]:
    normalized = [move.lower() for move in moves]
    if any(_UCI_MOVE_PATTERN.fullmatch(move) is None for move in normalized):
        raise ValueError(error_message)
    return normalized


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    full_name: str
    username: str
    email: EmailStr
    avatar_url: str | None
    role: UserRole
    total_xp: int
    created_at: datetime

    @property
    def level(self) -> int:
        return self.total_xp // 1000 + 1


class RegisterIn(BaseModel):
    full_name: str = Field(min_length=2, max_length=120)
    username: str = Field(min_length=3, max_length=32, pattern=r"^[A-Za-z0-9_]+$")
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)


class LoginIn(BaseModel):
    identifier: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128)


class GoogleLoginIn(BaseModel):
    id_token: str = Field(min_length=100, max_length=10000)


class AuthOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class UserUpdateIn(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=120)
    avatar_url: str | None = Field(default=None, max_length=2048)


class AdminUserCreate(BaseModel):
    full_name: str = Field(min_length=2, max_length=120)
    username: str = Field(min_length=3, max_length=32, pattern=r"^[A-Za-z0-9_]+$")
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    role: UserRole = UserRole.user


class AdminUserUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=120)
    username: str | None = Field(default=None, min_length=3, max_length=32, pattern=r"^[A-Za-z0-9_]+$")
    email: EmailStr | None = None
    role: UserRole | None = None
    total_xp: int | None = Field(default=None, ge=0)
    password: str | None = Field(default=None, min_length=8, max_length=128)


class MatchCreate(BaseModel):
    outcome: MatchOutcome
    total_time: int = Field(ge=0, le=24 * 60 * 60)
    power_type: PowerType
    difficulty: int = Field(ge=1, le=3)
    bot_model_version: str = Field(default="local-onnx", max_length=64)
    move_history: list[str] = Field(default_factory=list, max_length=1000)


class MatchOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    outcome: MatchOutcome
    total_time: int
    power_type: PowerType
    difficulty: int
    xp_earned: int
    bot_model_version: str
    move_history: list[str]
    created_at: datetime


class AdminMatchOut(MatchOut):
    username: str
    email: EmailStr


class SavedGameUpsert(BaseModel):
    fen: str = Field(min_length=10, max_length=256)
    power_type: PowerType
    king_lives: int = Field(ge=0, le=2)
    difficulty: int = Field(ge=1, le=3)
    move_history: list[str] = Field(default_factory=list, max_length=1000)
    elapsed_time: int = Field(default=0, ge=0, le=24 * 60 * 60)


class SavedGameOut(SavedGameUpsert):
    model_config = ConfigDict(from_attributes=True)

    id: int
    created_at: datetime
    updated_at: datetime


class PuzzleCreate(BaseModel):
    name: str = Field(min_length=2, max_length=160)
    difficulty: PuzzleDifficulty
    diff_label: str = Field(min_length=2, max_length=80)
    fen: str = Field(min_length=10, max_length=256)
    description: str = Field(default="", max_length=5000)
    side_to_move: PuzzleSide
    solution: list[str] = Field(min_length=1, max_length=100)
    moves_limit: int = Field(ge=1, le=50)
    source: PuzzleSource = PuzzleSource.manual

    @field_validator("solution")
    @classmethod
    def validate_uci_moves(cls, moves: list[str]) -> list[str]:
        return _normalize_uci_moves(
            moves, "Setiap langkah solusi harus berupa UCI, contoh e2e4"
        )


class PuzzleGenerateIn(BaseModel):
    difficulty: PuzzleDifficulty
    moves_limit: int = Field(ge=1, le=4)


class PuzzleGeneratedDraft(PuzzleCreate):
    source: PuzzleSource = PuzzleSource.ai


class PuzzleUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=160)
    difficulty: PuzzleDifficulty | None = None
    diff_label: str | None = Field(default=None, min_length=2, max_length=80)
    fen: str | None = Field(default=None, min_length=10, max_length=256)
    description: str | None = Field(default=None, max_length=5000)
    side_to_move: PuzzleSide | None = None
    solution: list[str] | None = Field(default=None, min_length=1, max_length=100)
    moves_limit: int | None = Field(default=None, ge=1, le=50)
    source: PuzzleSource | None = None

    @field_validator("solution")
    @classmethod
    def validate_optional_uci_moves(cls, moves: list[str] | None) -> list[str] | None:
        if moves is None:
            return None
        return _normalize_uci_moves(
            moves, "Setiap langkah solusi harus berupa UCI, contoh e2e4"
        )


class PuzzleOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    difficulty: PuzzleDifficulty
    diff_label: str
    fen: str
    description: str
    side_to_move: PuzzleSide
    moves_limit: int
    source: PuzzleSource
    created_at: datetime


class PuzzleAdminOut(PuzzleOut):
    solution: list[str]


class PuzzleAttemptIn(BaseModel):
    moves: list[str] = Field(min_length=1, max_length=100)

    @field_validator("moves")
    @classmethod
    def validate_uci_moves(cls, moves: list[str]) -> list[str]:
        return _normalize_uci_moves(
            moves, "Setiap langkah harus berupa UCI, contoh e2e4"
        )


class PuzzleMoveOut(BaseModel):
    correct: bool
    solved: bool
    response_move: str | None = None


class PuzzleAttemptOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    puzzle_id: uuid.UUID
    solved: bool
    attempts: int
    solved_at: datetime | None


class TipCreate(BaseModel):
    tip: str = Field(min_length=5, max_length=5000)
    author: str = Field(min_length=2, max_length=120)


class TipUpdate(BaseModel):
    tip: str | None = Field(default=None, min_length=5, max_length=5000)
    author: str | None = Field(default=None, min_length=2, max_length=120)


class TipOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    tip: str
    author: str
    created_at: datetime


class AuditLogOut(BaseModel):
    id: int
    actor_username: str | None
    action: str
    target_type: str
    target_id: str | None
    details: dict
    created_at: datetime


class LeaderboardEntry(BaseModel):
    username: str
    avatar_url: str | None
    total_xp: int
    level: int

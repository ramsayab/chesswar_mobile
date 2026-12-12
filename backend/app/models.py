import enum
import uuid
from datetime import datetime

from sqlalchemy import (
    BigInteger,
    Boolean,
    DateTime,
    Enum as SqlEnum,
    ForeignKey,
    Index,
    Integer,
    JSON,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
    Uuid,
    func,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base

JsonType = JSON().with_variant(JSONB, "postgresql")


class UserRole(str, enum.Enum):
    user = "user"
    admin = "admin"
    super_admin = "super_admin"


class PowerType(str, enum.Enum):
    confused_pawn = "confused_pawn"
    blink_knight = "blink_knight"
    super_rook = "super_rook"
    undying_king = "undying_king"
    omni_queen = "omni_queen"
    grey_bishop = "grey_bishop"


class MatchOutcome(str, enum.Enum):
    win = "win"
    loss = "loss"
    draw = "draw"


class PuzzleDifficulty(str, enum.Enum):
    easy = "easy"
    medium = "medium"
    hard = "hard"


class PuzzleSide(str, enum.Enum):
    white = "white"
    black = "black"


class PuzzleSource(str, enum.Enum):
    manual = "manual"
    ai = "ai"


def enum_type(enum_class: type[enum.Enum], name: str) -> SqlEnum:
    return SqlEnum(
        enum_class,
        name=name,
        values_callable=lambda values: [item.value for item in values],
        native_enum=True,
        validate_strings=True,
    )


class TimestampMixin:
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )


class User(TimestampMixin, Base):
    __tablename__ = "users"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    username: Mapped[str] = mapped_column(String(32), unique=True, index=True, nullable=False)
    email: Mapped[str] = mapped_column(String(254), unique=True, index=True, nullable=False)
    password_hash: Mapped[str | None] = mapped_column(String(255))
    google_id: Mapped[str | None] = mapped_column(String(255), unique=True)
    avatar_url: Mapped[str | None] = mapped_column(Text)
    role: Mapped[UserRole] = mapped_column(
        enum_type(UserRole, "user_role"), default=UserRole.user, server_default="user", nullable=False
    )
    total_xp: Mapped[int] = mapped_column(Integer, default=0, server_default="0", nullable=False)

    matches: Mapped[list["Match"]] = relationship(back_populates="user", cascade="all, delete-orphan")
    saved_game: Mapped["SavedGame | None"] = relationship(
        back_populates="user", cascade="all, delete-orphan", uselist=False
    )
    puzzle_attempts: Mapped[list["PuzzleAttempt"]] = relationship(
        back_populates="user", cascade="all, delete-orphan"
    )


class Match(TimestampMixin, Base):
    __tablename__ = "matches"
    __table_args__ = (Index("ix_matches_user_created", "user_id", "created_at"),)

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    outcome: Mapped[MatchOutcome] = mapped_column(enum_type(MatchOutcome, "match_outcome"), nullable=False)
    total_time: Mapped[int] = mapped_column(Integer, default=0, server_default="0", nullable=False)
    power_type: Mapped[PowerType] = mapped_column(enum_type(PowerType, "power_type"), nullable=False)
    difficulty: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    xp_earned: Mapped[int] = mapped_column(Integer, default=0, server_default="0", nullable=False)
    bot_model_version: Mapped[str] = mapped_column(String(64), default="local-onnx", nullable=False)
    move_history: Mapped[list] = mapped_column(JsonType, default=list, nullable=False)

    user: Mapped[User] = relationship(back_populates="matches")


class SavedGame(TimestampMixin, Base):
    __tablename__ = "saved_games"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    fen: Mapped[str] = mapped_column(Text, nullable=False)
    power_type: Mapped[PowerType] = mapped_column(enum_type(PowerType, "saved_power_type"), nullable=False)
    king_lives: Mapped[int] = mapped_column(SmallInteger, default=2, nullable=False)
    difficulty: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    move_history: Mapped[list] = mapped_column(JsonType, default=list, nullable=False)
    elapsed_time: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    user: Mapped[User] = relationship(back_populates="saved_game")


class Puzzle(TimestampMixin, Base):
    __tablename__ = "puzzles"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name: Mapped[str] = mapped_column(String(160), nullable=False)
    difficulty: Mapped[PuzzleDifficulty] = mapped_column(enum_type(PuzzleDifficulty, "puzzle_difficulty"), nullable=False)
    diff_label: Mapped[str] = mapped_column(String(80), nullable=False)
    fen: Mapped[str] = mapped_column(Text, nullable=False)
    description: Mapped[str] = mapped_column(Text, default="", nullable=False)
    side_to_move: Mapped[PuzzleSide] = mapped_column(enum_type(PuzzleSide, "puzzle_side"), nullable=False)
    solution: Mapped[list] = mapped_column(JsonType, default=list, nullable=False)
    moves_limit: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    source: Mapped[PuzzleSource] = mapped_column(
        enum_type(PuzzleSource, "puzzle_source"), default=PuzzleSource.manual, nullable=False
    )

    attempts: Mapped[list["PuzzleAttempt"]] = relationship(
        back_populates="puzzle", cascade="all, delete-orphan"
    )


class PuzzleAttempt(TimestampMixin, Base):
    __tablename__ = "puzzle_attempts"
    __table_args__ = (
        UniqueConstraint("user_id", "puzzle_id", name="uq_puzzle_attempt_user_puzzle"),
    )

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    puzzle_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("puzzles.id", ondelete="CASCADE"), nullable=False
    )
    solved: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    solved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="puzzle_attempts")
    puzzle: Mapped[Puzzle] = relationship(back_populates="attempts")


class ChessTip(TimestampMixin, Base):
    __tablename__ = "chess_tips"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    tip: Mapped[str] = mapped_column(Text, nullable=False)
    author: Mapped[str] = mapped_column(String(120), nullable=False)


class AuditLog(Base):
    __tablename__ = "audit_logs"
    __table_args__ = (Index("ix_audit_logs_created", "created_at"),)

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    actor_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    action: Mapped[str] = mapped_column(String(80), nullable=False)
    target_type: Mapped[str] = mapped_column(String(80), nullable=False)
    target_id: Mapped[str | None] = mapped_column(String(128))
    details: Mapped[dict] = mapped_column(JsonType, default=dict, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

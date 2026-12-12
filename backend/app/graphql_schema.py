import enum
import logging
from datetime import date, datetime
from typing import Any
from uuid import UUID

import strawberry
from fastapi import Depends, HTTPException, Request
from graphql import GraphQLError
from sqlalchemy import func, select
from sqlalchemy.orm import Session
from starlette.concurrency import run_in_threadpool
from strawberry.fastapi import GraphQLRouter
from strawberry.scalars import JSON

from app import models, schemas
from app.database import get_db
from app.security import decode_access_token
from app.routers import auth, matches, puzzles, saved_games, tips, users

logger = logging.getLogger(__name__)


def _safe_json(value: Any) -> Any:
    if hasattr(value, "model_dump"):
        return value.model_dump(mode="json")
    if isinstance(value, enum.Enum):
        return value.value
    if isinstance(value, (datetime, date)):
        return value.isoformat()
    if isinstance(value, UUID):
        return str(value)
    if isinstance(value, dict):
        return {str(key): _safe_json(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [_safe_json(item) for item in value]
    return value


async def _run(function, *args, **kwargs):
    try:
        result = await run_in_threadpool(function, *args, **kwargs)
        return _safe_json(result)
    except HTTPException as error:
        raise GraphQLError(
            str(error.detail),
            extensions={"code": error.status_code},
        ) from error
    except GraphQLError:
        raise
    except Exception as error:
        logger.exception("GraphQL resolver failed: %s", getattr(function, "__name__", function))
        raise GraphQLError("Terjadi kesalahan pada server.") from error


def _context_user(info: strawberry.Info) -> models.User:
    user = info.context["user"]
    if user is None:
        raise GraphQLError("Silakan masuk untuk melanjutkan", extensions={"code": 401})
    return user


def _context_admin(info: strawberry.Info) -> models.User:
    user = _context_user(info)
    if user.role not in (models.UserRole.admin, models.UserRole.super_admin):
        raise GraphQLError("Akses admin diperlukan", extensions={"code": 403})
    return user


def _validate(model, values: JSON):
    if not isinstance(values, dict):
        raise GraphQLError("Input harus berupa objek", extensions={"code": 422})
    try:
        return model.model_validate(values)
    except Exception as error:
        raise GraphQLError(str(error), extensions={"code": 422}) from error


async def get_graphql_context(
    request: Request,
    db: Session = Depends(get_db),
) -> dict[str, Any]:
    user = None
    authorization = request.headers.get("Authorization", "")
    scheme, _, token = authorization.partition(" ")
    if scheme.lower() == "bearer" and token:
        try:
            claims = decode_access_token(token)
            user_id = UUID(claims["sub"])
            user = db.get(models.User, user_id)
        except (ValueError, KeyError, TypeError):
            user = None
    return {"db": db, "user": user}


@strawberry.type
class UserNode:
    id: strawberry.ID
    full_name: str
    username: str
    email: str
    avatar_url: str | None
    role: str
    total_xp: int
    created_at: str


@strawberry.type
class AuthNode:
    access_token: str
    token_type: str
    user: UserNode


@strawberry.type
class MatchNode:
    id: strawberry.ID
    outcome: str
    total_time: int
    power_type: str
    difficulty: int
    xp_earned: int
    bot_model_version: str
    move_history: list[str]
    created_at: str
    username: str | None = None
    email: str | None = None


@strawberry.type
class SavedGameNode:
    id: strawberry.ID
    fen: str
    power_type: str
    king_lives: int
    difficulty: int
    move_history: list[str]
    elapsed_time: int
    created_at: str
    updated_at: str


@strawberry.type
class PuzzleNode:
    id: strawberry.ID
    name: str
    difficulty: str
    diff_label: str
    fen: str
    description: str
    side_to_move: str
    moves_limit: int
    source: str
    created_at: str
    solution: list[str] | None = None


@strawberry.type
class TipNode:
    id: int
    tip: str
    author: str
    created_at: str


@strawberry.type
class LeaderboardNode:
    username: str
    avatar_url: str | None
    total_xp: int
    level: int


@strawberry.type
class StatsNode:
    total_matches: int
    wins: int
    losses: int
    draws: int
    win_rate: float
    average_seconds: int
    power_usage: JSON
    total_xp: int
    level: int


@strawberry.type
class AdminStatsNode:
    total_users: int
    total_matches: int
    total_puzzles: int
    total_tips: int


def _admin_stats_data(db: Session) -> dict[str, int]:
    return {
        "total_users": db.scalar(select(func.count()).select_from(models.User)) or 0,
        "total_matches": db.scalar(select(func.count()).select_from(models.Match)) or 0,
        "total_puzzles": db.scalar(select(func.count()).select_from(models.Puzzle)) or 0,
        "total_tips": db.scalar(select(func.count()).select_from(models.ChessTip)) or 0,
    }


@strawberry.type
class AuditLogNode:
    id: int
    actor_username: str | None
    action: str
    target_type: str
    target_id: str | None
    details: JSON
    created_at: str


@strawberry.type
class PuzzleAttemptNode:
    correct: bool
    solved: bool
    response_move: str | None


@strawberry.type
class PuzzleDraftNode:
    name: str
    difficulty: str
    diff_label: str
    fen: str
    description: str
    side_to_move: str
    solution: list[str]
    moves_limit: int
    source: str


def _draft_node(value: Any) -> PuzzleDraftNode:
    data = schemas.PuzzleGeneratedDraft.model_validate(value).model_dump(mode="json")
    return PuzzleDraftNode(**data)


def _user_node(value: Any) -> UserNode:
    data = schemas.UserOut.model_validate(value).model_dump(mode="json")
    return UserNode(id=strawberry.ID(data["id"]), **{k: v for k, v in data.items() if k != "id"})


def _auth_node(value: Any) -> AuthNode:
    data = schemas.AuthOut.model_validate(value).model_dump(mode="json")
    return AuthNode(
        access_token=data["access_token"],
        token_type=data["token_type"],
        user=_user_node(data["user"]),
    )


def _match_node(value: Any) -> MatchNode:
    if isinstance(value, dict):
        data = _safe_json(value)
    else:
        data = schemas.MatchOut.model_validate(value).model_dump(mode="json")
    return MatchNode(
        id=strawberry.ID(str(data["id"])),
        outcome=data["outcome"],
        total_time=data["total_time"],
        power_type=data["power_type"],
        difficulty=data["difficulty"],
        xp_earned=data["xp_earned"],
        bot_model_version=data["bot_model_version"],
        move_history=data["move_history"],
        created_at=data["created_at"],
        username=data.get("username"),
        email=data.get("email"),
    )


def _saved_game_node(value: Any) -> SavedGameNode:
    data = schemas.SavedGameOut.model_validate(value).model_dump(mode="json")
    return SavedGameNode(id=strawberry.ID(data["id"]), **{k: v for k, v in data.items() if k != "id"})


def _puzzle_node(value: Any, *, admin: bool = False) -> PuzzleNode:
    model = schemas.PuzzleAdminOut if admin else schemas.PuzzleOut
    data = model.model_validate(value).model_dump(mode="json")
    return PuzzleNode(
        id=strawberry.ID(data["id"]),
        **{key: item for key, item in data.items() if key != "id"},
    )


def _tip_node(value: Any) -> TipNode:
    data = schemas.TipOut.model_validate(value).model_dump(mode="json")
    return TipNode(**data)


def _leaderboard_node(value: Any) -> LeaderboardNode:
    data = schemas.LeaderboardEntry.model_validate(value).model_dump(mode="json")
    return LeaderboardNode(**data)


@strawberry.type
class Query:
    @strawberry.field
    async def admin_stats(self, info: strawberry.Info) -> AdminStatsNode:
        _context_admin(info)
        data = await _run(_admin_stats_data, info.context["db"])
        return AdminStatsNode(**data)

    @strawberry.field
    async def me(self, info: strawberry.Info) -> UserNode:
        user = _context_user(info)
        value = await _run(auth.me, user)
        return _user_node(value)

    @strawberry.field
    async def my_matches(self, info: strawberry.Info, limit: int = 50) -> list[MatchNode]:
        user = _context_user(info)
        db = info.context["db"]
        values = await _run(matches.list_my_matches, limit, db, user)
        return [_match_node(item) for item in values]

    @strawberry.field
    async def my_stats(self, info: strawberry.Info) -> StatsNode:
        data = await _run(users.get_my_stats, info.context["db"], _context_user(info))
        return StatsNode(**data)

    @strawberry.field
    async def saved_game(self, info: strawberry.Info) -> SavedGameNode | None:
        try:
            value = await _run(
                saved_games.get_saved_game,
                info.context["db"],
                _context_user(info),
            )
            return _saved_game_node(value)
        except GraphQLError as error:
            if error.extensions and error.extensions.get("code") == 404:
                return None
            raise

    @strawberry.field
    async def puzzles(
        self,
        info: strawberry.Info,
        difficulty: str | None = None,
        limit: int = 50,
    ) -> list[PuzzleNode]:
        values = await _run(puzzles.list_puzzles, difficulty, limit, info.context["db"])
        return [_puzzle_node(item) for item in values]

    @strawberry.field
    async def puzzle(self, info: strawberry.Info, puzzle_id: strawberry.ID) -> PuzzleNode:
        value = await _run(puzzles.get_puzzle, UUID(str(puzzle_id)), info.context["db"])
        return _puzzle_node(value)

    @strawberry.field
    async def tips(self, info: strawberry.Info) -> list[TipNode]:
        values = await _run(tips.list_tips, info.context["db"])
        return [_tip_node(item) for item in values]

    @strawberry.field
    async def leaderboard(self, info: strawberry.Info, limit: int = 20) -> list[LeaderboardNode]:
        values = await _run(users.leaderboard, limit, info.context["db"])
        return [_leaderboard_node(item) for item in values]

    @strawberry.field
    async def admin_matches(self, info: strawberry.Info, limit: int = 100) -> list[MatchNode]:
        actor = _context_admin(info)
        values = await _run(matches.list_all_matches, limit, info.context["db"], actor)
        return [_match_node(item) for item in values]

    @strawberry.field
    async def admin_users(self, info: strawberry.Info) -> list[UserNode]:
        actor = _context_admin(info)
        values = await _run(users.admin_list_users, info.context["db"], actor)
        return [_user_node(item) for item in values]

    @strawberry.field
    async def admin_puzzles(self, info: strawberry.Info) -> list[PuzzleNode]:
        actor = _context_admin(info)
        values = await _run(puzzles.list_puzzles_for_admin, info.context["db"], actor)
        return [_puzzle_node(item, admin=True) for item in values]

    @strawberry.field
    async def audit_logs(self, info: strawberry.Info, limit: int = 100) -> list[AuditLogNode]:
        actor = _context_admin(info)
        values = await _run(users.admin_audit_logs, limit, info.context["db"], actor)
        return [AuditLogNode(**item) for item in values]


@strawberry.type
class Mutation:
    @strawberry.mutation
    async def register(self, info: strawberry.Info, input: JSON) -> AuthNode:
        payload = _validate(schemas.RegisterIn, input)
        return _auth_node(await _run(auth.register, payload, info.context["db"]))

    @strawberry.mutation
    async def login(self, info: strawberry.Info, input: JSON) -> AuthNode:
        payload = _validate(schemas.LoginIn, input)
        return _auth_node(await _run(auth.login, payload, info.context["db"]))

    @strawberry.mutation
    async def google_login(self, info: strawberry.Info, id_token: str) -> AuthNode:
        payload = schemas.GoogleLoginIn(id_token=id_token)
        return _auth_node(await _run(auth.login_with_google, payload, info.context["db"]))

    @strawberry.mutation
    async def update_profile(self, info: strawberry.Info, input: JSON) -> UserNode:
        payload = _validate(schemas.UserUpdateIn, input)
        value = await _run(
            users.update_profile,
            payload,
            info.context["db"],
            _context_user(info),
        )
        return _user_node(value)

    @strawberry.mutation
    async def create_match(self, info: strawberry.Info, input: JSON) -> MatchNode:
        payload = _validate(schemas.MatchCreate, input)
        value = await _run(matches.create_match, payload, info.context["db"], _context_user(info))
        return _match_node(value)

    @strawberry.mutation
    async def save_game(self, info: strawberry.Info, input: JSON) -> SavedGameNode:
        payload = _validate(schemas.SavedGameUpsert, input)
        value = await _run(saved_games.save_game, payload, info.context["db"], _context_user(info))
        return _saved_game_node(value)

    @strawberry.mutation
    async def delete_saved_game(self, info: strawberry.Info) -> bool:
        await _run(saved_games.delete_saved_game, info.context["db"], _context_user(info))
        return True

    @strawberry.mutation
    async def record_puzzle_attempt(
        self,
        info: strawberry.Info,
        puzzle_id: strawberry.ID,
        moves: list[str],
    ) -> PuzzleAttemptNode:
        payload = schemas.PuzzleAttemptIn(moves=moves)
        value = await _run(
            puzzles.record_attempt,
            UUID(str(puzzle_id)),
            payload,
            info.context["db"],
            _context_user(info),
        )
        return PuzzleAttemptNode(**_safe_json(value))

    @strawberry.mutation
    async def create_puzzle(self, info: strawberry.Info, input: JSON) -> PuzzleNode:
        payload = _validate(schemas.PuzzleCreate, input)
        actor = _context_admin(info)
        value = await _run(puzzles.create_puzzle, payload, info.context["db"], actor)
        return _puzzle_node(value, admin=True)

    @strawberry.mutation
    async def update_puzzle(
        self, info: strawberry.Info, puzzle_id: strawberry.ID, input: JSON
    ) -> PuzzleNode:
        payload = _validate(schemas.PuzzleUpdate, input)
        actor = _context_admin(info)
        value = await _run(
            puzzles.update_puzzle,
            UUID(str(puzzle_id)),
            payload,
            info.context["db"],
            actor,
        )
        return _puzzle_node(value, admin=True)

    @strawberry.mutation
    async def delete_puzzle(self, info: strawberry.Info, puzzle_id: strawberry.ID) -> bool:
        await _run(
            puzzles.delete_puzzle,
            UUID(str(puzzle_id)),
            info.context["db"],
            _context_admin(info),
        )
        return True

    @strawberry.mutation
    async def generate_puzzle(
        self, info: strawberry.Info, difficulty: str, moves_limit: int
    ) -> PuzzleDraftNode:
        payload = schemas.PuzzleGenerateIn(
            difficulty=difficulty,
            moves_limit=moves_limit,
        )
        value = await _run(
            puzzles.generate_admin_puzzle,
            payload,
            _context_admin(info),
        )
        return _draft_node(value)

    @strawberry.mutation
    async def create_tip(self, info: strawberry.Info, input: JSON) -> TipNode:
        payload = _validate(schemas.TipCreate, input)
        value = await _run(tips.create_tip, payload, info.context["db"], _context_admin(info))
        return _tip_node(value)

    @strawberry.mutation
    async def update_tip(self, info: strawberry.Info, tip_id: int, input: JSON) -> TipNode:
        payload = _validate(schemas.TipUpdate, input)
        value = await _run(
            tips.update_tip,
            tip_id,
            payload,
            info.context["db"],
            _context_admin(info),
        )
        return _tip_node(value)

    @strawberry.mutation
    async def delete_tip(self, info: strawberry.Info, tip_id: int) -> bool:
        await _run(tips.delete_tip, tip_id, info.context["db"], _context_admin(info))
        return True

    @strawberry.mutation
    async def create_admin_user(self, info: strawberry.Info, input: JSON) -> UserNode:
        payload = _validate(schemas.AdminUserCreate, input)
        value = await _run(users.admin_create_user, payload, info.context["db"], _context_admin(info))
        return _user_node(value)

    @strawberry.mutation
    async def update_admin_user(
        self, info: strawberry.Info, user_id: strawberry.ID, input: JSON
    ) -> UserNode:
        payload = _validate(schemas.AdminUserUpdate, input)
        value = await _run(
            users.admin_update_user,
            str(user_id),
            payload,
            info.context["db"],
            _context_admin(info),
        )
        return _user_node(value)

    @strawberry.mutation
    async def delete_admin_user(self, info: strawberry.Info, user_id: strawberry.ID) -> bool:
        await _run(
            users.admin_delete_user,
            str(user_id),
            info.context["db"],
            _context_admin(info),
        )
        return True


schema = strawberry.Schema(query=Query, mutation=Mutation)
graphql_router = GraphQLRouter(
    schema,
    context_getter=get_graphql_context,
    graphql_ide="graphiql",
)

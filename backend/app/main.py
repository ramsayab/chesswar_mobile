import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import Base, SessionLocal, engine
from app.graphql_schema import graphql_router
from app.models import Puzzle, PuzzleDifficulty, PuzzleSide, PuzzleSource, User, UserRole
from app.routers import auth, matches, puzzles, saved_games, tips, users
from app.security import hash_password

logger = logging.getLogger(__name__)


def initialize_database() -> None:
    Base.metadata.create_all(bind=engine)
    email = settings.bootstrap_admin_email
    username = settings.bootstrap_admin_username
    password = settings.bootstrap_admin_password
    with SessionLocal() as db:
        if email and username and password:
            normalized_email = email.strip().lower()
            normalized_username = username.strip().lower()
            matching_users = (
                db.query(User)
                .filter(
                    (User.email == normalized_email)
                    | (User.username == normalized_username)
                )
                .all()
            )
            if len(matching_users) > 1:
                raise RuntimeError(
                    "BOOTSTRAP_ADMIN_EMAIL dan BOOTSTRAP_ADMIN_USERNAME mengarah "
                    "ke dua akun berbeda. Samakan konfigurasi dengan satu akun admin."
                )
            admin = matching_users[0] if matching_users else None
            if admin is None:
                admin = User(
                    full_name="ChessWar Admin",
                )
                db.add(admin)
            # The explicit bootstrap settings are the recovery source of truth:
            # this also repairs a matching Google-only account with no password.
            admin.full_name = "ChessWar Admin"
            admin.username = normalized_username
            admin.email = normalized_email
            admin.password_hash = hash_password(password)
            admin.role = UserRole.super_admin
            logger.info("Bootstrap super-admin account is ready: %s", normalized_email)
        else:
            logger.warning(
                "No bootstrap admin configured. Set BOOTSTRAP_ADMIN_EMAIL, "
                "BOOTSTRAP_ADMIN_USERNAME, and BOOTSTRAP_ADMIN_PASSWORD in backend/.env."
            )
        seeds = [
            ("Mate dalam Satu: Ratu dan Raja", PuzzleDifficulty.easy,
             "7k/8/5KQ1/8/8/8/8/8 w - - 0 1", "g6g7"),
            ("Mate dalam Satu: Serangan dari Samping", PuzzleDifficulty.medium,
             "k7/8/1QK5/8/8/8/8/8 w - - 0 1", "b6b7"),
            ("Mate dalam Satu: Raja Terpojok", PuzzleDifficulty.hard,
             "8/8/8/8/8/1qk5/8/K7 b - - 0 1", "b3b2"),
        ]
        for name, difficulty, fen, move in seeds:
            if db.query(Puzzle).filter(Puzzle.name == name).first() is None:
                db.add(Puzzle(
                    name=name,
                    difficulty=difficulty,
                    diff_label="Mate dalam 1",
                    fen=fen,
                    description="Temukan langkah skakmat dalam satu langkah.",
                    side_to_move=PuzzleSide.black if " b " in fen else PuzzleSide.white,
                    solution=[move],
                    moves_limit=1,
                    source=PuzzleSource.manual,
                ))
        db.commit()


@asynccontextmanager
async def lifespan(_: FastAPI):
    initialize_database()
    yield


app = FastAPI(
    title="ChessWar API",
    version="1.0.0",
    description="API akun, pertandingan, puzzle, tips, dan game tersimpan ChessWar.",
    lifespan=lifespan,
)

origins = settings.allowed_origins
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials="*" not in origins,
    allow_methods=["*"],
    allow_headers=["*"],
)

api = "/api/v1"
app.include_router(auth.router, prefix=api)
app.include_router(users.router, prefix=api)
app.include_router(matches.router, prefix=api)
app.include_router(saved_games.router, prefix=api)
app.include_router(puzzles.router, prefix=api)
app.include_router(tips.router, prefix=api)
app.include_router(graphql_router, prefix=f"{api}/graphql", tags=["graphql"])


@app.get("/health", tags=["health"])
def health() -> dict[str, str]:
    return {"status": "ok"}

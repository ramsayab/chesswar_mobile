from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import Base, SessionLocal, engine
from app.models import User, UserRole
from app.routers import auth, matches, puzzles, saved_games, tips, users
from app.security import hash_password


def initialize_database() -> None:
    Base.metadata.create_all(bind=engine)
    email = settings.bootstrap_admin_email
    username = settings.bootstrap_admin_username
    password = settings.bootstrap_admin_password
    if not (email and username and password):
        return

    with SessionLocal() as db:
        admin = db.query(User).filter(User.email == email.strip().lower()).one_or_none()
        if admin is None:
            admin = User(
                full_name="ChessWar Admin",
                username=username.strip().lower(),
                email=email.strip().lower(),
                password_hash=hash_password(password),
                role=UserRole.super_admin,
            )
            db.add(admin)
        else:
            admin.role = UserRole.super_admin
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


@app.get("/health", tags=["health"])
def health() -> dict[str, str]:
    return {"status": "ok"}

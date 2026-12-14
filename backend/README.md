# ChessWar backend

FastAPI API and PostgreSQL database for the ChessWar Flutter app. The API creates the initial database schema at startup. Registering through the public API always creates a `user` role; admin access can only be bootstrapped with server environment variables.

## Run with Docker

```sh
cd backend
cp .env.example .env
# Replace POSTGRES_PASSWORD and JWT_SECRET in .env with separate values from:
openssl rand -hex 32
docker compose up --build
```

The Compose setup keeps PostgreSQL private to the Docker network and binds the API only to `127.0.0.1:8000` on the host. This allows a local reverse proxy or Cloudflare Tunnel to reach the API without exposing the application or database ports publicly. `POSTGRES_PASSWORD` and `JWT_SECRET` are required; do not use the example placeholder values in production.

Health check: <http://127.0.0.1:8000/health>

API docs: <http://127.0.0.1:8000/docs>

For the deployed Laravel site, route `/api/v1/` to this API and leave other paths routed to Laravel. The Flutter client can use `https://chesswar.my.id/api/v1` as `API_BASE_URL` once that reverse-proxy rule is in place.

Set `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_USERNAME`, and `BOOTSTRAP_ADMIN_PASSWORD` in `backend/.env` before starting to create or recover the super-admin account. On API startup, these values create the account if missing, promote a matching account, and synchronize its login credentials. Keep this password private. After changing these variables, recreate the API with `docker compose up --build -d api`.

## Run locally

Start PostgreSQL, create a database, then install and run:

```sh
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
copy .env.example .env  # PowerShell; use cp on macOS/Linux
uvicorn app.main:app --reload
```

Set `DATABASE_URL` in `.env` to the local PostgreSQL connection. Tables are created automatically when the API starts. A bootstrap super admin is optional.

Google sign-in uses the Web application OAuth Client ID as `GOOGLE_CLIENT_ID`. The Flutter Android app sends a Google ID token to the API; keep the Web client secret out of both Flutter and the repository.

## API overview

- `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/google`, `GET /api/v1/auth/me`
- `GET/PATCH /api/v1/users/me`, `GET /api/v1/users/me/stats`, `GET /api/v1/users/leaderboard`
- `POST /api/v1/matches`, `GET /api/v1/matches/me`
- `GET/PUT/DELETE /api/v1/saved-game`
- `GET /api/v1/puzzles`, `GET /api/v1/puzzles/{id}`, `POST /api/v1/puzzles/{id}/attempt`
- `POST/DELETE /api/v1/puzzles` (admin)
- `GET /api/v1/tips`, `POST/DELETE /api/v1/tips` (admin)

Authenticated endpoints use `Authorization: Bearer <access_token>`. Match XP is awarded by the server according to difficulty and outcome. Puzzle solutions are never included in public API responses.

# Gemini puzzle generator

Create a Gemini API key in Google AI Studio and put it only in this backend's
`.env` file. The free tier has model-specific quotas and may change; requests
that exceed quota are rejected without switching to paid usage automatically.

```env
GEMINI_API_KEY=your-private-key
GEMINI_MODEL=gemini-3.8-flash
```

Restart/rebuild the API after changing `.env` with `docker compose up --build -d api`.

The admin endpoint asks Gemini for a sparse position and puzzle text, then uses
python-chess to search for and verify a forced mate in the requested number of
moves. It only returns a draft when the position and mating line are valid. An
admin must review and save it.
The key is never sent to the Flutter app. Puzzle generation needs outbound
internet access from the backend.

## GraphQL

The mobile API client uses `POST /api/v1/graphql` for account, match, saved-game,
puzzle, tips, leaderboard, and admin operations. Send the existing bearer token
in the `Authorization` header for authenticated fields. GraphiQL is available
at `/api/v1/graphql` for development. Existing REST endpoints remain available
for compatibility.

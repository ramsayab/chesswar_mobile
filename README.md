# ChessWar

ChessWar is organized as a Flutter client and FastAPI/PostgreSQL backend:

- [`mobile/`](mobile/): Flutter application and its platform projects
- [`backend/`](backend/): REST API, account authentication, and PostgreSQL data
- [`docs/`](docs/): product and business requirements

Start the backend by following [backend/README.md](backend/README.md). Run the Flutter client from `mobile/`; configure its API address with `--dart-define=API_BASE_URL=...`.

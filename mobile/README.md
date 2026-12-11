# ChessWar mobile

Flutter client for ChessWar. The matching FastAPI/PostgreSQL service is in [`../backend`](../backend/).

## Run the client

Requirements: Flutter with Dart 3.7 or newer. The default API URL is `http://10.0.2.2:8000/api/v1`, which targets a backend on the host from an Android emulator. Android's cleartext network policy may require a local HTTPS endpoint or a debug-only networking configuration. Override the API URL for another target or an HTTPS deployment:

```sh
flutter pub get
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

For Flutter Web or desktop, use the host URL such as `http://localhost:8000/api/v1` and configure `CORS_ORIGINS` in the backend. Native authentication tokens are stored with `flutter_secure_storage`.

The client handles sign-in, registration, profiles, match history, saved games, puzzles, puzzle move validation, and leaderboard data through `/api/v1`. Local Easy, Medium, and Hard ONNX models remain bundled in `model/`.

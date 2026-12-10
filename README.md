# ChessWar Mobile

Flutter application for a chess RPG with custom power cards. This repository currently contains the mobile client only. Authentication, server-authoritative chess rules, cloud saves, and admin APIs need a backend and are not implemented yet.

## Current state

The app has navigable Flutter screens for home, arena setup, card draft, gameplay, puzzles, leaderboard, profile, and admin concepts. Some screens still use sample content. Gameplay currently enforces standard chess rules locally and runs the bundled Easy or Hard ONNX policy model in the client on Android, iOS, desktop, and Web. Custom power cards are not applied to the rules engine. Do not treat sample profiles, ranks, puzzle results, or game outcomes as real user data.

## Local chess models

Arena levels 1–3 use `model/easy_int8.onnx`; levels 4–5 use `model/hard_int8.onnx`. The client builds the 19-plane float32 board tensor and selects the highest-scoring legal move from the rules engine. The bundled models are trained for standard chess.

## Flutter setup

Requirements: Flutter SDK compatible with Dart 3.7 or newer, plus Android Studio or Xcode for device builds. The ONNX Runtime plugin requires iOS 16 or newer.

```sh
flutter pub get
flutter run
flutter analyze
```

## Code layout

```text
lib/
  main.dart                 App startup and top-level navigation
  theme/app_theme.dart      Shared colors and Material theme
  widgets/                  Reusable presentation widgets
  screens/                  Feature screen widgets
```

`AppShell` owns top-level navigation. Screens receive callbacks for navigation, so feature UI remains independent from the app shell. Shared styling belongs in `app_theme.dart`; reusable UI belongs in `widgets/`.

## Development milestones

1. Define domain models and repositories for accounts, games, puzzles, and player statistics.
2. Build a chess rules service and replace the permissive demo board with legal move validation, turn tracking, check, and game outcomes.
3. Add local persistence and resume support.
4. Add a backend API for accounts, server-authoritative games, bot moves, and synced player data.
5. Connect each screen to repositories and provide loading, empty, and error states.

The planned production architecture is Flutter client → HTTPS API → FastAPI and PostgreSQL. Bot and AI credentials must remain on the server. No API endpoint or secret is configured in this repository yet.

## Product documents

- [Business requirements](docs/BRD_ChessWar_Mobile.pdf)
- [Product requirements](docs/PRD_ChessWar_Mobile.pdf)

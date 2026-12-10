import 'package:flutter/material.dart';

import 'screens/admin_screen.dart';
import 'screens/ai_puzzle_generator_screen.dart';
import 'screens/arena_screen.dart';
import 'screens/draft_screen.dart';
import 'screens/game_over_screen.dart';
import 'screens/gameplay_screen.dart';
import 'screens/home_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/power_reveal_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/puzzle_detail_screen.dart';
import 'screens/puzzles_screen.dart';
import 'screens/register_screen.dart';
import 'screens/stats_history_screen.dart';
import 'models/custom_power.dart';
import 'models/match_result.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';
import 'services/chess_ai_service.dart';

void main() => runApp(const ChessWarApp());

class ChessWarApp extends StatelessWidget {
  const ChessWarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ChessWar',
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}

enum AppPage {
  home,
  statistics,
  arena,
  draft,
  powerReveal,
  game,
  gameOver,
  puzzles,
  puzzle,
  leaderboard,
  profile,
  admin,
  puzzleGenerator,
  register,
  login,
}

/// Owns top-level app navigation. Feature screens receive callbacks and do not
/// need to know how other screens are constructed.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppPage _page = AppPage.home;
  String _puzzleTitle = '';
  ChessAiDifficulty _difficulty = ChessAiDifficulty.easy;
  List<CustomPower> _offeredPowers = CustomPower.deal();
  CustomPower _selectedPower = CustomPower.all.first;
  MatchResult _gameResult = const MatchResult(
    outcome: MatchOutcome.draw,
    reason: 'Pertandingan selesai.',
  );

  static const _tabs = [
    AppPage.home,
    AppPage.arena,
    AppPage.puzzles,
    AppPage.leaderboard,
    AppPage.profile,
  ];

  void _go(AppPage page) => setState(() => _page = page);

  Widget _buildPage() {
    switch (_page) {
      case AppPage.home:
        return HomeScreen(
          onPlayNow: () => _go(AppPage.arena),
          onOpenPuzzles: () => _go(AppPage.puzzles),
          onOpenLeaderboard: () => _go(AppPage.leaderboard),
        );
      case AppPage.statistics:
        return StatsHistoryScreen(
          onBack: () => _go(AppPage.home),
          onResumeGame: () => _go(AppPage.game),
        );
      case AppPage.arena:
        return ArenaScreen(onContinueToDraft: (level) {
          final levelId = level['id'] as int;
          setState(() {
            _difficulty =
                levelId >= 4 ? ChessAiDifficulty.hard : ChessAiDifficulty.easy;
            _offeredPowers = CustomPower.deal();
            _page = AppPage.draft;
          });
        });
      case AppPage.draft:
        return DraftScreen(
          onBack: () => _go(AppPage.arena),
          onRevealPower: (cardNumber) {
            setState(() {
              _selectedPower = _offeredPowers[cardNumber - 1];
              _page = AppPage.powerReveal;
            });
          },
        );
      case AppPage.powerReveal:
        return PowerRevealScreen(
          power: _selectedPower,
          difficulty: _difficulty,
          onStartMatch: () => _go(AppPage.game),
        );
      case AppPage.game:
        return GameplayScreen(
          onBack: () => _go(AppPage.arena),
          onGameOver: (result) {
            setState(() {
              _gameResult = result;
              _page = AppPage.gameOver;
            });
          },
          difficulty: _difficulty,
          power: _selectedPower,
        );
      case AppPage.gameOver:
        return GameOverScreen(
          power: _selectedPower,
          difficulty: _difficulty,
          result: _gameResult,
          onPlayAgain: () {
            setState(() {
              _offeredPowers = CustomPower.deal();
              _page = AppPage.draft;
            });
          },
          onGoHome: () => _go(AppPage.home),
        );
      case AppPage.puzzles:
        return PuzzlesScreen(onSelectPuzzle: (title) {
          setState(() {
            _puzzleTitle = title;
            _page = AppPage.puzzle;
          });
        });
      case AppPage.puzzle:
        return PuzzleDetailScreen(
          puzzleTitle: _puzzleTitle,
          onBack: () => _go(AppPage.puzzles),
        );
      case AppPage.leaderboard:
        return const LeaderboardScreen();
      case AppPage.profile:
        return ProfileScreen(onOpenLogin: () => _go(AppPage.login));
      case AppPage.admin:
        return AdminScreen(
          onBack: () => _go(AppPage.profile),
          onOpenAiPuzzleGenerator: () => _go(AppPage.puzzleGenerator),
        );
      case AppPage.puzzleGenerator:
        return AiPuzzleGeneratorScreen(onBack: () => _go(AppPage.admin));
      case AppPage.register:
        return RegisterScreen(
          onBack: () => _go(AppPage.login),
          onGoToLogin: () => _go(AppPage.login),
        );
      case AppPage.login:
        return LoginScreen(
          onGoToRegister: () => _go(AppPage.register),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabIndex = _tabs.indexOf(_page);
    final showNavigation = tabIndex >= 0;
    return Scaffold(
      body: SafeArea(child: _buildPage()),
      bottomNavigationBar: showNavigation
          ? AppBottomNavigationBar(
              currentIndex: tabIndex,
              onTap: (index) => _go(_tabs[index]),
            )
          : null,
    );
  }
}

  import 'package:flutter/material.dart';

import 'screens/admin_screen.dart';
import 'screens/admin_users_screen.dart';
import 'screens/admin_puzzles_screen.dart';
import 'screens/admin_matches_screen.dart';
import 'screens/admin_tips_screen.dart';
import 'screens/admin_audit_screen.dart';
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
import 'models/app_user.dart';
import 'models/match_result.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';
import 'services/chess_ai_service.dart';
import 'services/auth_service.dart';
import 'services/chesswar_api.dart';
import 'services/api_client.dart';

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
  adminUsers,
  adminPuzzles,
  adminMatches,
  adminTips,
  adminAudit,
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
  static const _emptyHomeStats = <String, dynamic>{
    'total_matches': 0,
    'wins': 0,
    'losses': 0,
    'draws': 0,
    'win_rate': 0,
    'total_xp': 0,
  };

  final AuthService _authService = AuthService();
  final ChessWarApi _api = ChessWarApi();
  AppPage _page = AppPage.home;
  AppUser? _user;
  String _puzzleTitle = '';
  ChessAiDifficulty _difficulty = ChessAiDifficulty.easy;
  List<CustomPower> _offeredPowers = _dealOfferedPowers();
  CustomPower _selectedPower = CustomPower.all.first;
  MatchResult _gameResult = const MatchResult(
    outcome: MatchOutcome.draw,
    reason: 'Pertandingan selesai.',
  );
  bool _adminGame = false;
  Map<String, dynamic>? _initialGameState;
  bool _hasSavedGame = false;
  Map<String, dynamic>? _homeStats = _emptyHomeStats;

  static List<CustomPower> _dealOfferedPowers() =>
      CustomPower.deal().take(3).toList();

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _authService.restoreSession();
      if (mounted && user != null) {
        setState(() => _user = user);
        await Future.wait([_refreshSavedGame(), _refreshHomeStats()]);
      }
    } catch (_) {
      // A failed network check leaves the local guest experience available.
    }
  }

  void _onAuthenticated(AppUser user) {
    setState(() {
      _user = user;
      _page = AppPage.home;
    });
    _refreshSavedGame();
    _refreshHomeStats();
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) {
      setState(() {
        _user = null;
        _adminGame = false;
        _offeredPowers = _dealOfferedPowers();
        _hasSavedGame = false;
        _homeStats = _emptyHomeStats;
        _initialGameState = null;
      });
    }
  }

  Future<void> _refreshSavedGame() async {
    if (_user == null) {
      if (mounted) setState(() => _hasSavedGame = false);
      return;
    }
    var exists = false;
    try {
      exists = await _api.savedGame() != null;
    } on ApiException catch (error) {
      exists = error.statusCode == 404 ? false : _hasSavedGame;
    } catch (_) {
      // Keep the Resume option available if a temporary network issue occurs.
      exists = _hasSavedGame;
    }
    if (mounted) setState(() => _hasSavedGame = exists);
  }

  Future<void> _refreshHomeStats() async {
    if (_user == null) {
      if (mounted) setState(() => _homeStats = _emptyHomeStats);
      return;
    }
    try {
      final stats = await _api.myStats();
      if (mounted) setState(() => _homeStats = stats);
    } catch (_) {
      // Keep the most recent stats visible if the network is temporarily down.
    }
  }

  Future<void> _clearSavedGame() async {
    try {
      await _api.deleteSavedGame();
      if (mounted) {
        setState(() {
          _hasSavedGame = false;
          _initialGameState = null;
        });
      }
    } catch (_) {
      if (mounted) _refreshSavedGame();
    }
  }

  static const _tabs = [
    AppPage.home,
    AppPage.arena,
    AppPage.puzzles,
    AppPage.leaderboard,
    AppPage.profile,
  ];

  void _go(AppPage page) => setState(() => _page = page);

  Widget _adminAccessFallback() => ProfileScreen(
    user: _user,
    onOpenLogin: () => _go(AppPage.login),
    onOpenAdmin: () => _go(AppPage.admin),
    onLogout: _logout,
  );

  Widget _buildPage() {
    switch (_page) {
      case AppPage.home:
        return HomeScreen(
          onPlayNow: () => _go(AppPage.arena),
          onOpenPuzzles: () => _go(AppPage.puzzles),
          onOpenLeaderboard: () => _go(AppPage.leaderboard),
          hasSavedGame: _hasSavedGame,
          onResumeGame: _resumeSavedGame,
          stats: _homeStats,
          onOpenStats: _user == null ? null : () => _go(AppPage.statistics),
        );
      case AppPage.statistics:
        return StatsHistoryScreen(
          onBack: () => _go(AppPage.home),
          onResumeGame: _resumeSavedGame,
          api: _api,
        );
      case AppPage.arena:
        return ArenaScreen(
          adminMode: _adminGame,
          onContinueToDraft: (level) {
            final levelId = level['id'] as int;
            setState(() {
              _difficulty =
                  ChessAiDifficulty.values[levelId.clamp(0, 2).toInt()];
              if (!_adminGame) _adminGame = false;
              _initialGameState = null;
              _offeredPowers =
                  _adminGame ? CustomPower.all : _dealOfferedPowers();
              _page = AppPage.draft;
            });
          },
        );
      case AppPage.draft:
        return DraftScreen(
          adminMode: _adminGame,
          powers: _offeredPowers,
          onBack: () => _go(_adminGame ? AppPage.admin : AppPage.arena),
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
          onBack: () => _go(_adminGame ? AppPage.admin : AppPage.arena),
          onGameOver: (result) {
            setState(() {
              _gameResult = result;
              _page = AppPage.gameOver;
            });
          },
          difficulty: _difficulty,
          power: _selectedPower,
          isAdmin: _adminGame,
          initialGameState: _initialGameState,
          onSaveGame:
              _user == null
                  ? null
                  : (game) async {
                    await _api.saveGame(game);
                    await _refreshSavedGame();
                  },
          onClearSavedGame: _user == null ? null : _clearSavedGame,
          onMatchComplete: _user == null ? null : _saveMatch,
        );
      case AppPage.gameOver:
        return GameOverScreen(
          power: _selectedPower,
          difficulty: _difficulty,
          result: _gameResult,
          onPlayAgain: () {
            setState(() {
              _offeredPowers =
                  _adminGame ? CustomPower.all : _dealOfferedPowers();
              _page = AppPage.draft;
            });
          },
          onGoHome: () => _go(_adminGame ? AppPage.admin : AppPage.home),
        );
      case AppPage.puzzles:
        return PuzzlesScreen(
          api: _api,
          onSelectPuzzle: (puzzleId) {
            setState(() {
              _puzzleTitle = puzzleId;
              _page = AppPage.puzzle;
            });
          },
        );
      case AppPage.puzzle:
        return PuzzleDetailScreen(
          puzzleTitle: _puzzleTitle,
          onBack: () => _go(AppPage.puzzles),
          api: _api,
        );
      case AppPage.leaderboard:
        return LeaderboardScreen(api: _api);
      case AppPage.profile:
        return ProfileScreen(
          user: _user,
          onOpenLogin: () => _go(AppPage.login),
          onOpenAdmin: () => _go(AppPage.admin),
          onLogout: _logout,
        );
      case AppPage.admin:
        if (!(_user?.isAdmin ?? false)) {
          return ProfileScreen(
            user: _user,
            onOpenLogin: () => _go(AppPage.login),
            onOpenAdmin: () => _go(AppPage.admin),
            onLogout: _logout,
          );
        }
        return AdminScreen(
          api: _api,
          onBack: () => _go(AppPage.profile),
          onOpenAiPuzzleGenerator: () => _go(AppPage.puzzleGenerator),
          onManageUsers: () => _go(AppPage.adminUsers),
          onManagePuzzles: () => _go(AppPage.adminPuzzles),
          onManageMatches: () => _go(AppPage.adminMatches),
          onManageTips: () => _go(AppPage.adminTips),
          onOpenAudit: () => _go(AppPage.adminAudit),
          onStartAdminGame:
              () => setState(() {
                _adminGame = true;
                _initialGameState = null;
                _offeredPowers = CustomPower.all;
                _difficulty = ChessAiDifficulty.easy;
                _page = AppPage.arena;
              }),
        );
      case AppPage.puzzleGenerator:
        if (!(_user?.isAdmin ?? false)) {
          return ProfileScreen(
            user: _user,
            onOpenLogin: () => _go(AppPage.login),
            onOpenAdmin: () => _go(AppPage.admin),
            onLogout: _logout,
          );
        }
        return AiPuzzleGeneratorScreen(
          onBack: () => _go(AppPage.admin),
          api: _api,
        );
      case AppPage.adminUsers:
        if (!(_user?.isAdmin ?? false)) {
          return ProfileScreen(
            user: _user,
            onOpenLogin: () => _go(AppPage.login),
            onOpenAdmin: () => _go(AppPage.admin),
            onLogout: _logout,
          );
        }
        return AdminUsersScreen(api: _api, onBack: () => _go(AppPage.admin));
      case AppPage.adminPuzzles:
        if (!(_user?.isAdmin ?? false)) {
          return ProfileScreen(
            user: _user,
            onOpenLogin: () => _go(AppPage.login),
            onOpenAdmin: () => _go(AppPage.admin),
            onLogout: _logout,
          );
        }
        return AdminPuzzlesScreen(api: _api, onBack: () => _go(AppPage.admin));
      case AppPage.adminMatches:
        if (!(_user?.isAdmin ?? false)) return _adminAccessFallback();
        return AdminMatchesScreen(api: _api, onBack: () => _go(AppPage.admin));
      case AppPage.adminTips:
        if (!(_user?.isAdmin ?? false)) return _adminAccessFallback();
        return AdminTipsScreen(api: _api, onBack: () => _go(AppPage.admin));
      case AppPage.adminAudit:
        if (!(_user?.isAdmin ?? false)) return _adminAccessFallback();
        return AdminAuditScreen(api: _api, onBack: () => _go(AppPage.admin));
      case AppPage.register:
        return RegisterScreen(
          onBack: () => _go(AppPage.login),
          onGoToLogin: () => _go(AppPage.login),
          authService: _authService,
          onAuthenticated: _onAuthenticated,
        );
      case AppPage.login:
        return LoginScreen(
          onGoToRegister: () => _go(AppPage.register),
          authService: _authService,
          onAuthenticated: _onAuthenticated,
        );
    }
  }

  Future<void> _resumeSavedGame() async {
    try {
      final savedGame = await _api.savedGame();
      if (savedGame == null) throw StateError('Game tersimpan tidak ditemukan');
      _initialGameState = savedGame;
      _hasSavedGame = true;
      final difficulty = (_initialGameState!['difficulty'] as int? ?? 1) - 1;
      final savedPower = switch (_initialGameState!['power_type'] as String?) {
        'blink_knight' => CustomPowerId.blinkKnight,
        'super_rook' => CustomPowerId.superRook,
        'undying_king' => CustomPowerId.undyingKing,
        'omni_queen' => CustomPowerId.omniQueen,
        'grey_bishop' => CustomPowerId.greyBishop,
        _ => CustomPowerId.confusedPawn,
      };
      setState(() {
        _difficulty = ChessAiDifficulty.values[difficulty.clamp(0, 2).toInt()];
        _selectedPower = CustomPower.byId(savedPower);
        _adminGame = false;
        _page = AppPage.game;
      });
    } catch (_) {
      if (mounted) setState(() => _hasSavedGame = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game tersimpan tidak dapat dimuat.')),
        );
      }
    }
  }

  Future<void> _saveMatch(Map<String, dynamic> match) async {
    try {
      final savedMatch = await _api.createMatch(match);
      final updatedUser = await _authService.restoreSession();
      if (mounted && updatedUser != null) {
        setState(() => _user = updatedUser);
        await _refreshHomeStats();
        if (!mounted) return;
        final earnedXp = savedMatch['xp_earned'] as int?;
        if (earnedXp != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'XP pertandingan: +$earnedXp · Total XP: ${updatedUser.totalXp}',
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hasil pertandingan gagal disimpan: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabIndex = _tabs.indexOf(_page);
    final showNavigation = tabIndex >= 0;
    return Scaffold(
      body: SafeArea(child: _buildPage()),
      bottomNavigationBar:
          showNavigation
              ? AppBottomNavigationBar(
                currentIndex: tabIndex,
                onTap: (index) => _go(_tabs[index]),
              )
              : null,
    );
  }
}

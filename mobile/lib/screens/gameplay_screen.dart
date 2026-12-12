import 'dart:async';

import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as chess;
import '../models/custom_power.dart';
import '../models/match_result.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chess_widgets.dart';
import '../services/chess_ai_service.dart';
import '../services/api_client.dart';

class GameplayScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<MatchResult> onGameOver;
  final ChessAiDifficulty difficulty;
  final CustomPower power;
  final bool isAdmin;
  final ValueChanged<Map<String, dynamic>>? onMatchComplete;
  final Future<void> Function(Map<String, dynamic>)? onSaveGame;
  final Future<void> Function()? onClearSavedGame;
  final Map<String, dynamic>? initialGameState;

  const GameplayScreen({
    super.key,
    required this.onBack,
    required this.onGameOver,
    required this.power,
    this.isAdmin = false,
    this.onMatchComplete,
    this.onSaveGame,
    this.onClearSavedGame,
    this.initialGameState,
    this.difficulty = ChessAiDifficulty.easy,
  });

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  late CustomPower _power = widget.power;
  String get _powerGlyph => switch (_power.id) {
    CustomPowerId.confusedPawn => 'P',
    CustomPowerId.blinkKnight => 'N',
    CustomPowerId.superRook => 'R',
    CustomPowerId.undyingKing => 'K',
    CustomPowerId.omniQueen => 'Q',
    CustomPowerId.greyBishop => 'B',
  };

  bool isFlipped = false;
  int? selectedSquare;
  List<int> moveDots = [];
  List<int> specialMoveDots = [];
  List<int> captureRings = [];
  final chess.Chess _game = chess.Chess();
  final ChessAiService _ai = ChessAiService();
  Map<int, String> boardPieces = {};
  bool _botThinking = false;
  int _kingLives = 2;
  bool _endDispatched = false;
  MatchResult? _finalResult;
  final List<String> _moveLog = [];
  final List<String> _fenHistory = [];
  final Map<String, int> _positionCounts = {};
  final Stopwatch _elapsed = Stopwatch();
  final Stopwatch _turnClock = Stopwatch();
  Timer? _clockTicker;
  Duration _whiteClockTime = Duration.zero;
  Duration _blackClockTime = Duration.zero;
  int _elapsedBeforeResume = 0;
  bool _savingGame = false;
  bool _boardPointerActive = false;

  void _setBoardPointerActive(bool active) {
    if (!mounted || _boardPointerActive == active) return;
    setState(() => _boardPointerActive = active);
  }

  @override
  void initState() {
    super.initState();
    final saved = widget.initialGameState;
    if (saved != null) {
      _game.load(saved['fen'] as String, check_validity: false);
      _power = CustomPower.byId(_powerIdFromApi(saved['power_type'] as String));
      _kingLives = saved['king_lives'] as int? ?? 2;
      _elapsedBeforeResume = saved['elapsed_time'] as int? ?? 0;
      _whiteClockTime = Duration(seconds: _elapsedBeforeResume ~/ 2);
      _blackClockTime = Duration(
        seconds: _elapsedBeforeResume - _whiteClockTime.inSeconds,
      );
      _moveLog.addAll((saved['move_history'] as List?)?.cast<String>() ?? []);
    }
    _syncBoardPieces();
    _fenHistory.add(_game.fen);
    _recordPosition();
    _elapsed.start();
    _turnClock.start();
    _clockTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_finishedPosition) {
        _finishGame();
      } else if (_game.turn == chess.Chess.BLACK) {
        _playBotMove();
      }
    });
  }

  void _resetBoard() {
    _game.reset();
    selectedSquare = null;
    moveDots = [];
    specialMoveDots = [];
    captureRings = [];
    _kingLives = 2;
    _whiteClockTime = Duration.zero;
    _blackClockTime = Duration.zero;
    _turnClock
      ..reset()
      ..start();
    _elapsedBeforeResume = 0;
    _elapsed
      ..reset()
      ..start();
    _endDispatched = false;
    _finalResult = null;
    _moveLog.clear();
    _fenHistory
      ..clear()
      ..add(_game.fen);
    _positionCounts.clear();
    _syncBoardPieces();
    _recordPosition();
  }

  void _undoLastTurn() {
    if (_moveLog.isEmpty || _fenHistory.length < 2) return;
    setState(() {
      final undoCount =
          _game.turn == chess.Chess.WHITE && _fenHistory.length > 2 ? 2 : 1;
      for (var index = 0; index < undoCount; index++) {
        _fenHistory.removeLast();
        if (_moveLog.isNotEmpty) _moveLog.removeLast();
      }
      _game.load(_fenHistory.last, check_validity: false);
      _turnClock
        ..stop()
        ..reset()
        ..start();
      selectedSquare = null;
      moveDots = [];
      specialMoveDots = [];
      captureRings = [];
      _endDispatched = false;
      _positionCounts.clear();
      _recordPosition();
      _syncBoardPieces();
    });
  }

  void _switchClockAfterMove() {
    final elapsed = _turnClock.elapsed;
    if (_game.turn == chess.Chess.WHITE) {
      _whiteClockTime += elapsed;
    } else {
      _blackClockTime += elapsed;
    }
    _turnClock
      ..stop()
      ..reset()
      ..start();
  }

  String _clockText(bool white) {
    var duration = white ? _whiteClockTime : _blackClockTime;
    if (!_endDispatched &&
        _turnClock.isRunning &&
        (_game.turn == chess.Chess.WHITE) == white) {
      duration += _turnClock.elapsed;
    }
    final seconds = duration.inSeconds;
    final minutesText = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsText = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesText:$secondsText';
  }

  void _stopActiveClock() {
    if (!_turnClock.isRunning) return;
    final elapsed = _turnClock.elapsed;
    if (_game.turn == chess.Chess.WHITE) {
      _whiteClockTime += elapsed;
    } else {
      _blackClockTime += elapsed;
    }
    _turnClock
      ..stop()
      ..reset();
  }

  void _syncBoardPieces() {
    final pieces = <int, String>{};
    final ranks = _game.fen.split(' ').first.split('/');
    for (var fenRow = 0; fenRow < 8; fenRow++) {
      var file = 0;
      final rank = 7 - fenRow;
      for (final char in ranks[fenRow].split('')) {
        final emptyCount = int.tryParse(char);
        if (emptyCount != null) {
          file += emptyCount;
        } else {
          pieces[rank * 8 + file] = char;
          file++;
        }
      }
    }
    boardPieces = pieces;
  }

  String _squareName(int square) =>
      '${String.fromCharCode(97 + square % 8)}${square ~/ 8 + 1}';

  bool get _canClaimDraw =>
      _game.turn == chess.Chess.WHITE &&
      ((_positionCounts[_positionKey()] ?? 0) >= 3 || _game.half_moves >= 100);

  bool get _automaticDraw =>
      _game.insufficient_material ||
      _game.half_moves >= 150 ||
      (_positionCounts[_positionKey()] ?? 0) >= 5;

  bool get _finishedPosition =>
      _game.in_checkmate || _game.in_stalemate || _automaticDraw;

  void _onSquareTap(int square) {
    if (_endDispatched ||
        _game.turn != chess.Chess.WHITE ||
        _finishedPosition) {
      return;
    }
    final legalMoves = _game.moves({'verbose': true});
    if (selectedSquare != null) {
      final move =
          legalMoves
              .cast<Map>()
              .where(
                (candidate) =>
                    candidate['from'] == _squareName(selectedSquare!) &&
                    candidate['to'] == _squareName(square),
              )
              .toList();
      if (move.isNotEmpty) {
        setState(() {
          final from = selectedSquare!;
          final promote = boardPieces[from] == 'P' && square ~/ 8 == 7;
          final selectedMove = move.first;
          _switchClockAfterMove();
          _moveLog.add(
            selectedMove['san'] as String? ??
                '${_squareName(from)}-${_squareName(square)}',
          );
          _game.move({
            'from': _squareName(from),
            'to': _squareName(square),
            if (promote) 'promotion': 'q',
          });
          selectedSquare = null;
          moveDots = [];
          specialMoveDots = [];
          captureRings = [];
          _syncBoardPieces();
        });
        _afterPositionChanged();
        return;
      }
      if (_customDestinations(selectedSquare!).contains(square)) {
        setState(() => _applyCustomMove(selectedSquare!, square));
        _afterPositionChanged();
        return;
      }
    }

    if (boardPieces[square]?.toUpperCase() == boardPieces[square] &&
        boardPieces.containsKey(square)) {
      final destinations =
          legalMoves
              .cast<Map>()
              .where((move) => move['from'] == _squareName(square))
              .map((move) => _squareIndex(move['to'] as String))
              .toSet();
      final specialDestinations = _customDestinations(
        square,
      ).difference(destinations);
      setState(() {
        selectedSquare = square;
        moveDots = destinations.toList();
        specialMoveDots = specialDestinations.toList();
        captureRings = destinations.where(boardPieces.containsKey).toList();
      });
    } else if (selectedSquare != null) {
      setState(() {
        selectedSquare = null;
        moveDots = [];
        specialMoveDots = [];
        captureRings = [];
      });
    }
  }

  int _squareIndex(String square) =>
      (int.parse(square.substring(1)) - 1) * 8 + square.codeUnitAt(0) - 97;

  Set<int> _customDestinations(int from) {
    final piece = boardPieces[from];
    if (piece == null || piece != piece.toUpperCase()) return {};
    if (_power.id == CustomPowerId.undyingKing) {
      return piece == 'K' && _kingLives == 2
          ? _undyingKingDestinations(from)
          : <int>{};
    }
    final result = <int>{};
    final file = from % 8;
    final rank = from ~/ 8;
    final offsets = switch (_power.id) {
      CustomPowerId.confusedPawn when piece == 'P' => [(0, -1)],
      CustomPowerId.superRook when piece == 'R' => [(-1, 1), (1, 1)],
      CustomPowerId.omniQueen when piece == 'Q' => [
        (1, 2),
        (2, 1),
        (2, -1),
        (1, -2),
        (-1, -2),
        (-2, -1),
        (-2, 1),
        (-1, 2),
      ],
      CustomPowerId.blinkKnight when piece == 'N' => [
        (2, 4),
        (4, 2),
        (-2, 4),
        (-4, 2),
        (2, -4),
        (4, -2),
        (-2, -4),
        (-4, -2),
      ],
      _ => const <(int, int)>[],
    };
    for (final (dx, dy) in offsets) {
      final targetFile = file + dx;
      final targetRank = rank + dy;
      if (targetFile < 0 ||
          targetFile > 7 ||
          targetRank < 0 ||
          targetRank > 7) {
        continue;
      }
      final target = targetRank * 8 + targetFile;
      if (target == from || !_isCapturableByWhite(target)) continue;
      if (_isCustomMoveLegal(from, target)) result.add(target);
    }
    if (_power.id == CustomPowerId.greyBishop && piece == 'B') {
      result.addAll(_greyBishopDestinations(from));
    }
    return result;
  }

  Set<int> _undyingKingDestinations(int from) {
    final result = <int>{};
    final file = from % 8;
    final rank = from ~/ 8;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        if (dx == 0 && dy == 0) continue;
        final x = file + dx;
        final y = rank + dy;
        if (x < 0 || x > 7 || y < 0 || y > 7) continue;
        final target = y * 8 + x;
        if (!_isCapturableByWhite(target)) continue;
        if (_isCustomMoveLegal(from, target, allowKingInCheck: true)) {
          result.add(target);
        }
      }
    }
    return result;
  }

  Set<int> _greyBishopDestinations(int from) {
    final result = <int>{};
    final file = from % 8;
    final rank = from ~/ 8;
    for (final shift in [-1, 1]) {
      final shiftedFile = file + shift;
      if (shiftedFile < 0 || shiftedFile > 7) continue;
      final shiftSquare = rank * 8 + shiftedFile;
      if (!_isCapturableByWhite(shiftSquare)) continue;
      if (_isCustomMoveLegal(from, shiftSquare)) result.add(shiftSquare);

      // After the sideways shift, the bishop slides along a clear diagonal.
      if (boardPieces.containsKey(shiftSquare)) continue;
      for (final (dx, dy) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
        var x = shiftedFile + dx;
        var y = rank + dy;
        while (x >= 0 && x < 8 && y >= 0 && y < 8) {
          final target = y * 8 + x;
          final occupant = boardPieces[target];
          if (occupant == null) {
            if (_isCustomMoveLegal(from, target)) result.add(target);
          } else {
            if (occupant != occupant.toUpperCase() &&
                occupant.toLowerCase() != 'k' &&
                _isCustomMoveLegal(from, target)) {
              result.add(target);
            }
            break;
          }
          x += dx;
          y += dy;
        }
      }
    }
    return result;
  }

  bool _isCapturableByWhite(int square) {
    final occupant = boardPieces[square];
    return occupant == null ||
        (occupant != occupant.toUpperCase() && occupant.toLowerCase() != 'k');
  }

  bool _isCustomMoveLegal(int from, int to, {bool allowKingInCheck = false}) =>
      _customMoveFen(from, to, allowKingInCheck: allowKingInCheck) != null;

  String? _customMoveFen(int from, int to, {bool allowKingInCheck = false}) {
    final next = Map<int, String>.from(boardPieces);
    final moving = next.remove(from);
    if (moving == null || !_isCapturableByWhite(to)) return null;
    next.remove(to);
    next[to] = moving;

    final fields = _game.fen.split(' ');
    var castling = fields[2] == '-' ? '' : fields[2];
    if (moving == 'K') castling = castling.replaceAll(RegExp('[KQ]'), '');
    if (moving == 'R' && from == 0) castling = castling.replaceAll('Q', '');
    if (moving == 'R' && from == 7) castling = castling.replaceAll('K', '');
    if (to == 56) castling = castling.replaceAll('q', '');
    if (to == 63) castling = castling.replaceAll('k', '');
    final halfMoves =
        moving.toLowerCase() == 'p' || boardPieces.containsKey(to)
            ? 0
            : int.parse(fields[4]) + 1;
    final boardFen = _boardFen(next);
    final fen =
        '$boardFen b ${castling.isEmpty ? '-' : castling} - $halfMoves ${fields[5]}';
    final candidate = chess.Chess.fromFEN(fen, check_validity: false);
    candidate.turn = chess.Chess.WHITE;
    if (candidate.in_check && !allowKingInCheck) return null;
    return fen;
  }

  String _boardFen(Map<int, String> pieces) {
    final rows = <String>[];
    for (var rank = 7; rank >= 0; rank--) {
      final row = StringBuffer();
      var empty = 0;
      for (var file = 0; file < 8; file++) {
        final piece = pieces[rank * 8 + file];
        if (piece == null) {
          empty++;
        } else {
          if (empty > 0) row.write(empty);
          empty = 0;
          row.write(piece);
        }
      }
      if (empty > 0) row.write(empty);
      rows.add(row.toString());
    }
    return rows.join('/');
  }

  void _applyCustomMove(int from, int to) {
    final fen = _customMoveFen(
      from,
      to,
      allowKingInCheck:
          _power.id == CustomPowerId.undyingKing && _kingLives == 2,
    );
    if (fen == null) return;
    _switchClockAfterMove();
    final name = _squareName(from);
    final destination = _squareName(to);
    _game.load(fen, check_validity: false);
    _moveLog.add('$name (power) $destination');
    selectedSquare = null;
    moveDots = [];
    specialMoveDots = [];
    captureRings = [];
    _syncBoardPieces();
  }

  void _resolveUndyingKingHit() {
    if (_kingLives != 2 || !_whiteKingIsInCheck()) return;
    final kings = boardPieces.entries
        .where((entry) => entry.value == 'K')
        .map((entry) => entry.key);
    if (kings.isEmpty) return;
    final kingSquare = kings.first;

    final turnToRestore = _game.turn;
    final revived = chess.Chess.fromFEN(_game.fen, check_validity: false);
    revived.turn = chess.Chess.WHITE;
    var currentPieces = Map<int, String>.from(boardPieces);
    var attempts = 0;
    while (revived.in_check && attempts++ < 16) {
      final attackers =
          currentPieces.entries
              .where(
                (entry) =>
                    entry.value == entry.value.toLowerCase() &&
                    entry.value != 'k' &&
                    _pieceAttacks(
                      entry.key,
                      kingSquare,
                      entry.value,
                      currentPieces,
                    ),
              )
              .map((entry) => entry.key)
              .toList();
      if (attackers.isEmpty) return;
      for (final square in attackers) {
        revived.remove(_squareName(square));
        currentPieces.remove(square);
      }
    }
    if (revived.in_check) return;
    revived.turn = turnToRestore;

    setState(() {
      _game.load(revived.fen, check_validity: false);
      _kingLives = 1;
      _moveLog.add('Undying King menyerap satu serangan');
      _syncBoardPieces();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Raja menyerap serangan. Sisa 1 nyawa.')),
    );
  }

  bool _whiteKingIsInCheck() {
    final position = chess.Chess.fromFEN(_game.fen, check_validity: false);
    position.turn = chess.Chess.WHITE;
    return position.in_check;
  }

  bool _pieceAttacks(int from, int to, String piece, Map<int, String> pieces) {
    final dx = (to % 8) - (from % 8);
    final dy = (to ~/ 8) - (from ~/ 8);
    final absX = dx.abs();
    final absY = dy.abs();
    final type = piece.toLowerCase();
    if (type == 'n')
      return (absX == 1 && absY == 2) || (absX == 2 && absY == 1);
    if (type == 'k') return absX <= 1 && absY <= 1 && (absX + absY > 0);
    if (type == 'p') return absX == 1 && dy == -1;

    final diagonal = absX == absY && absX > 0;
    final straight = (dx == 0) != (dy == 0);
    if (type == 'b' && !diagonal) return false;
    if (type == 'r' && !straight) return false;
    if (type == 'q' && !diagonal && !straight) return false;
    if (!diagonal && !straight) return false;

    final stepX = dx == 0 ? 0 : dx.sign.toInt();
    final stepY = dy == 0 ? 0 : dy.sign.toInt();
    var x = from % 8 + stepX;
    var y = from ~/ 8 + stepY;
    while (x != to % 8 || y != to ~/ 8) {
      if (pieces.containsKey(y * 8 + x)) return false;
      x += stepX;
      y += stepY;
    }
    return true;
  }

  String _notationText() {
    final history = _moveLog;
    if (history.isEmpty) return 'Belum ada langkah';
    final notation = StringBuffer();
    for (var index = 0; index < history.length; index++) {
      if (index.isEven) {
        if (index > 0) notation.write('   ');
        notation.write('${index ~/ 2 + 1}. ');
      } else {
        notation.write(' ');
      }
      notation.write(history[index]);
    }
    return notation.toString();
  }

  void _afterPositionChanged() {
    // A regular check gives the player a chance to answer it. The power only
    // absorbs the attack if the player's move leaves the king threatened.
    if (_game.turn == chess.Chess.BLACK &&
        _power.id == CustomPowerId.undyingKing &&
        _kingLives == 2 &&
        _whiteKingIsInCheck()) {
      _resolveUndyingKingHit();
    }
    if (_fenHistory.isEmpty || _fenHistory.last != _game.fen) {
      _fenHistory.add(_game.fen);
    }
    _recordPosition();
    if (_finishedPosition) {
      _finishGame();
    } else if (_game.turn == chess.Chess.BLACK) {
      _playBotMove();
    }
  }

  String _positionKey() => _game.fen.split(' ').take(4).join(' ');

  int get _elapsedSeconds => _elapsedBeforeResume + _elapsed.elapsed.inSeconds;

  String _powerIdForApi() => switch (_power.id) {
    CustomPowerId.confusedPawn => 'confused_pawn',
    CustomPowerId.blinkKnight => 'blink_knight',
    CustomPowerId.superRook => 'super_rook',
    CustomPowerId.undyingKing => 'undying_king',
    CustomPowerId.omniQueen => 'omni_queen',
    CustomPowerId.greyBishop => 'grey_bishop',
  };

  CustomPowerId _powerIdFromApi(String value) => switch (value) {
    'confused_pawn' => CustomPowerId.confusedPawn,
    'blink_knight' => CustomPowerId.blinkKnight,
    'super_rook' => CustomPowerId.superRook,
    'undying_king' => CustomPowerId.undyingKing,
    'omni_queen' => CustomPowerId.omniQueen,
    'grey_bishop' => CustomPowerId.greyBishop,
    _ => CustomPowerId.confusedPawn,
  };

  Map<String, dynamic> _gameStatePayload() => {
    'fen': _game.fen,
    'power_type': _powerIdForApi(),
    'king_lives': _kingLives,
    'difficulty': widget.difficulty.index + 1,
    'move_history': List<String>.from(_moveLog),
    'elapsed_time': _elapsedSeconds,
  };

  Future<void> _saveCurrentGame() async {
    final save = widget.onSaveGame;
    if (save == null || _savingGame) return;
    setState(() => _savingGame = true);
    try {
      await save(_gameStatePayload());
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Game berhasil disimpan')));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _savingGame = false);
    }
  }

  void _recordPosition() {
    final key = _positionKey();
    _positionCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
  }

  void _finishGame({MatchOutcome? forcedOutcome, String? forcedReason}) {
    if (_endDispatched) return;
    final MatchResult result;
    if (forcedOutcome != null) {
      result = MatchResult(
        outcome: forcedOutcome,
        reason: forcedReason ?? 'Pertandingan berakhir.',
      );
    } else if (_game.in_checkmate) {
      result = MatchResult(
        outcome:
            _game.turn == chess.Chess.BLACK
                ? MatchOutcome.win
                : MatchOutcome.loss,
        reason:
            _game.turn == chess.Chess.BLACK
                ? 'Skakmat. Raja bot tidak punya langkah aman.'
                : 'Skakmat. Raja kehabisan langkah aman.',
      );
    } else if (_game.in_stalemate) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Remis karena stalemate.',
      );
    } else if (_game.insufficient_material) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Remis karena bidak yang tersisa tidak cukup.',
      );
    } else if (_game.half_moves >= 150) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason:
            'Remis otomatis setelah 75 langkah tanpa gerakan pion atau tangkapan.',
      );
    } else if ((_positionCounts[_positionKey()] ?? 0) >= 5) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Remis otomatis karena posisi yang sama terulang lima kali.',
      );
    } else {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Pertandingan berakhir remis.',
      );
    }
    _endDispatched = true;
    _finalResult = result;
    _stopActiveClock();
    if (widget.initialGameState != null) {
      widget.onClearSavedGame?.call();
    }
    widget.onMatchComplete?.call({
      'outcome': result.outcome.name,
      'total_time': _elapsedSeconds,
      'power_type': _powerIdForApi(),
      'difficulty': widget.difficulty.index + 1,
      'bot_model_version': '${widget.difficulty.name}-onnx',
      'move_history': List<String>.from(_moveLog),
    });
    _elapsed.stop();
    // Keep the final position mounted for analysis after every result.
    // Let the board's 240 ms piece transition finish before showing the result.
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _showGameResultDialog(result);
    });
  }

  Future<void> _showGameResultDialog(MatchResult result) async {
    final resultColor = switch (result.outcome) {
      MatchOutcome.win => AppColors.lime,
      MatchOutcome.loss => AppColors.danger,
      MatchOutcome.draw => AppColors.goldDark,
    };
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder:
          (dialogContext) => AlertDialog(
            icon: Icon(
              result.outcome == MatchOutcome.draw
                  ? Icons.handshake_rounded
                  : result.outcome == MatchOutcome.win
                  ? Icons.emoji_events_rounded
                  : Icons.flag_rounded,
              color: resultColor,
            ),
            title: Text(result.title, textAlign: TextAlign.center),
            content: Text(
              '${result.reason}\n\nTekan OKE untuk melihat papan akhir.',
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OKE'),
              ),
            ],
          ),
    );
  }

  void _handleBack() {
    final result = _finalResult;
    if (result != null) {
      widget.onGameOver(result);
    } else {
      widget.onBack();
    }
  }

  Future<void> _playBotMove() async {
    if (_botThinking || _game.turn != chess.Chess.BLACK || _finishedPosition) {
      return;
    }
    _botThinking = true;
    final positionFen = _game.fen;
    try {
      final move = await _ai.chooseMove(_game, widget.difficulty);
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted || _game.fen != positionFen) return;
      if (move == null) {
        _finishGame();
        return;
      }
      final moveSan = _game.move_to_san(move);
      _switchClockAfterMove();
      setState(() {
        _game.move(move);
        _moveLog.add(moveSan);
        _syncBoardPieces();
      });
      if (_game.in_checkmate &&
          _power.id == CustomPowerId.undyingKing &&
          _kingLives == 2) {
        _resolveUndyingKingHit();
      }
      _afterPositionChanged();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Bot gagal melangkah: $error')));
    } finally {
      _botThinking = false;
    }
  }

  @override
  void dispose() {
    _clockTicker?.cancel();
    _turnClock.stop();
    _elapsed.stop();
    super.dispose();
  }

  void _openMenuArena() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => _MenuArenaSheet(
            onSurrender: () {
              Navigator.pop(context);
              _finishGame(
                forcedOutcome: MatchOutcome.loss,
                forcedReason: 'Kamu menyerah.',
              );
            },
            onFlip: () {
              Navigator.pop(context);
              setState(() => isFlipped = !isFlipped);
            },
            onUndo: () {
              Navigator.pop(context);
              _undoLastTurn();
            },
            onNewGame: () {
              Navigator.pop(context);
              setState(() => _resetBoard());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Game baru dimulai')),
              );
            },
            onSaveAndExit: () {
              Navigator.pop(context);
              _handleBack();
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boardSize =
        (MediaQuery.sizeOf(context).width - 40).clamp(260.0, 420.0).toDouble();
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Column(
        children: [
          // Header with more_vert icon
          AppHeader(
            title:
                'Bot ${widget.difficulty.name[0].toUpperCase()}${widget.difficulty.name.substring(1)}',
            onBack: _handleBack,
            trailing:
                widget.isAdmin
                    ? InkWell(
                      onTap: _openMenuArena,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.more_vert, color: AppColors.inkDark),
                      ),
                    )
                    : null,
          ),

          Expanded(
            child: ListView(
              physics:
                  _boardPointerActive
                      ? const NeverScrollableScrollPhysics()
                      : null,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              children: [
                // Selected custom power and its one-time-use state
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.inkDark),
                        ),
                        child: Center(
                          child: ChessPieceGlyph(
                            piece: _powerGlyph,
                            squareSize: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _power.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              _power.shortDescription,
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isAdmin)
                        DropdownButton<CustomPower>(
                          value: _power,
                          underline: const SizedBox.shrink(),
                          isDense: true,
                          items:
                              CustomPower.all
                                  .map(
                                    (power) => DropdownMenuItem(
                                      value: power,
                                      child: Text(
                                        power.name,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (power) {
                            if (power != null) {
                              setState(() {
                                _power = power;
                                _kingLives = 2;
                              });
                            }
                          },
                        )
                      else if (_power.id == CustomPowerId.undyingKing)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color:
                                  _kingLives == 2
                                      ? AppColors.danger
                                      : AppColors.line,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$_kingLives NYAWA',
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                color: AppColors.inkDark,
                              ),
                            ),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'AKTIF',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: AppColors.inkDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Bot ML opponent bar
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Center(
                        child: Text(
                          'AI',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.inkDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Bot ML v1.2',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        3,
                        (_) =>
                            const ChessPieceGlyph(piece: 'p', squareSize: 14),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _clockText(false),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkDark,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Chessboard View
                Center(
                  child: ChessBoardView(
                    size: boardSize,
                    pieces: boardPieces,
                    flipped: isFlipped,
                    moveDots: moveDots,
                    specialMoveDots: specialMoveDots,
                    captureRings: captureRings,
                    selectedSquare: selectedSquare,
                    onSquareTap: _onSquareTap,
                    onBoardPointerActive: _setBoardPointerActive,
                  ),
                ),

                const SizedBox(height: 8),

                // Player (Asep) Bar
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.inkDark),
                      ),
                      child: const Center(
                        child: Text(
                          'AS',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.inkDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Asep',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const ChessPieceGlyph(piece: 'P', squareSize: 20),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _clockText(true),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkDark,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (widget.isAdmin)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MiniControlButton(
                        label: 'Undo',
                        icon: Icons.undo_rounded,
                        color: AppColors.coral,
                        onTap: _undoLastTurn,
                      ),
                      _MiniControlButton(
                        label: 'Flip',
                        icon: Icons.swap_vert_rounded,
                        color: AppColors.goldDark,
                        onTap: () => setState(() => isFlipped = !isFlipped),
                      ),
                      _MiniControlButton(
                        label: 'Baru',
                        icon: Icons.refresh_rounded,
                        color: AppColors.ink,
                        onTap: () => setState(_resetBoard),
                      ),
                      _MiniControlButton(
                        label: _savingGame ? 'Menyimpan' : 'Simpan',
                        icon: Icons.save_outlined,
                        color: const Color(0xFF397451),
                        onTap: _saveCurrentGame,
                        enabled: !_savingGame,
                      ),
                    ],
                  ),
                if (!widget.isAdmin && widget.onSaveGame != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _savingGame ? null : _saveCurrentGame,
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: Text(_savingGame ? 'Menyimpan...' : 'Simpan game'),
                    ),
                  ),

                if (_canClaimDraw && !_endDispatched)
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed:
                          () => _finishGame(
                            forcedOutcome: MatchOutcome.draw,
                            forcedReason:
                                (_positionCounts[_positionKey()] ?? 0) >= 3
                                    ? 'Remis diklaim karena posisi yang sama terulang tiga kali.'
                                    : 'Remis diklaim berdasarkan aturan 50 langkah.',
                          ),
                      icon: const Icon(Icons.handshake_outlined),
                      label: const Text('Klaim remis'),
                    ),
                  ),

                const SizedBox(height: 10),

                // Notation Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _notationText(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkDark,
                    ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniControlButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const _MiniControlButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      width: 96,
      child: OutlinedButton.icon(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(96, 38),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: color,
          backgroundColor: color.withValues(alpha: 0.10),
          side: BorderSide(color: color.withValues(alpha: 0.55), width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        icon: Icon(icon, size: 15),
        label: Text(
          label,
          maxLines: 1,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _MenuArenaSheet extends StatelessWidget {
  final VoidCallback onSurrender;
  final VoidCallback onFlip;
  final VoidCallback onUndo;
  final VoidCallback onNewGame;
  final VoidCallback onSaveAndExit;

  const _MenuArenaSheet({
    required this.onSurrender,
    required this.onFlip,
    required this.onUndo,
    required this.onNewGame,
    required this.onSaveAndExit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Menu Arena',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.inkDark,
            ),
          ),
          const SizedBox(height: 14),

          _MenuSheetOption(
            title: 'Undo',
            subtitle: 'Batalkan langkah terakhir (pemain + bot)',
            onTap: onUndo,
          ),
          const SizedBox(height: 8),
          _MenuSheetOption(
            title: 'Flip papan',
            subtitle: 'Balik sudut pandang papan',
            onTap: onFlip,
          ),
          const SizedBox(height: 8),
          _MenuSheetOption(
            title: 'Game baru',
            subtitle: 'Ulangi dengan draft kartu baru',
            onTap: onNewGame,
          ),
          const SizedBox(height: 8),
          _MenuSheetOption(
            title: 'Simpan dan keluar',
            subtitle: 'Simpan FEN, kekuatan, nyawa Raja',
            onTap: onSaveAndExit,
          ),

          const SizedBox(height: 18),
          DangerOutlineButton(label: 'MENYERAH', onPressed: onSurrender),
        ],
      ),
    );
  }
}

class _MenuSheetOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuSheetOption({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.muted, width: 1.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

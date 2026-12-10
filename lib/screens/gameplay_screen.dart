import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as chess;
import '../models/custom_power.dart';
import '../models/match_result.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chess_widgets.dart';
import '../services/chess_ai_service.dart';

class GameplayScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<MatchResult> onGameOver;
  final ChessAiDifficulty difficulty;
  final CustomPower power;

  const GameplayScreen({
    super.key,
    required this.onBack,
    required this.onGameOver,
    required this.power,
    this.difficulty = ChessAiDifficulty.easy,
  });

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  String get _powerGlyph => switch (widget.power.id) {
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
  final List<String> _moveLog = [];
  final Map<String, int> _positionCounts = {};

  @override
  void initState() {
    super.initState();
    _syncBoardPieces();
    _recordPosition();
  }

  void _resetBoard() {
    _game.reset();
    selectedSquare = null;
    moveDots = [];
    specialMoveDots = [];
    captureRings = [];
    _kingLives = 2;
    _endDispatched = false;
    _moveLog.clear();
    _positionCounts.clear();
    _syncBoardPieces();
    _recordPosition();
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

  void _onSquareTap(int square) {
    if (_game.turn != chess.Chess.WHITE || _game.game_over) return;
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
          final selectedMove = move.first as Map;
          _moveLog.add(selectedMove['san'] as String? ??
              '${_squareName(from)}-${_squareName(square)}');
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
      final specialDestinations =
          _customDestinations(square).difference(destinations);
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
    if (widget.power.id == CustomPowerId.undyingKing) {
      return piece == 'K' && _kingLives == 2
          ? _undyingKingDestinations(from)
          : <int>{};
    }
    final result = <int>{};
    final file = from % 8;
    final rank = from ~/ 8;
    final offsets = switch (widget.power.id) {
      CustomPowerId.confusedPawn when piece == 'P' => [(0, -1)],
      CustomPowerId.superRook when piece == 'R' => [(-1, 1), (1, 1)],
      CustomPowerId.omniQueen when piece == 'Q' => [
        (1, 2), (2, 1), (2, -1), (1, -2),
        (-1, -2), (-2, -1), (-2, 1), (-1, 2),
      ],
      CustomPowerId.blinkKnight when piece == 'N' => [
        (2, 4), (4, 2), (-2, 4), (-4, 2),
        (2, -4), (4, -2), (-2, -4), (-4, -2),
      ],
      _ => const <(int, int)>[],
    };
    for (final (dx, dy) in offsets) {
      final targetFile = file + dx;
      final targetRank = rank + dy;
      if (targetFile < 0 || targetFile > 7 || targetRank < 0 || targetRank > 7) {
        continue;
      }
      final target = targetRank * 8 + targetFile;
      if (target == from || !_isCapturableByWhite(target)) continue;
      if (_isCustomMoveLegal(from, target)) result.add(target);
    }
    if (widget.power.id == CustomPowerId.greyBishop && piece == 'B') {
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
      for (final (dx, dy) in [
        (1, 1), (1, -1), (-1, 1), (-1, -1),
      ]) {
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

  String? _customMoveFen(
    int from,
    int to, {
    bool allowKingInCheck = false,
  }) {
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
    final halfMoves = moving.toLowerCase() == 'p' || boardPieces.containsKey(to)
        ? 0
        : int.parse(fields[4]) + 1;
    final boardFen = _boardFen(next);
    final fen = '$boardFen b ${castling.isEmpty ? '-' : castling} - $halfMoves ${fields[5]}';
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
      allowKingInCheck: widget.power.id == CustomPowerId.undyingKing &&
          _kingLives == 2,
    );
    if (fen == null) return;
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
    if (_kingLives != 2 || !_game.in_check) return;
    final kings = boardPieces.entries
        .where((entry) => entry.value == 'K')
        .map((entry) => entry.key);
    if (kings.isEmpty) return;
    final kingSquare = kings.first;

    final revived = chess.Chess.fromFEN(_game.fen, check_validity: false);
    var currentPieces = Map<int, String>.from(boardPieces);
    var attempts = 0;
    while (revived.in_check && attempts++ < 16) {
      final attackers = currentPieces.entries
          .where((entry) =>
              entry.value == entry.value.toLowerCase() &&
              entry.value != 'k' &&
              _pieceAttacks(entry.key, kingSquare, entry.value, currentPieces))
          .map((entry) => entry.key)
          .toList();
      if (attackers.isEmpty) return;
      for (final square in attackers) {
        revived.remove(_squareName(square));
        currentPieces.remove(square);
      }
    }
    if (revived.in_check) return;

    setState(() {
      _game.load(revived.fen, check_validity: false);
      _kingLives = 1;
      _moveLog.add('Undying King menyerap satu serangan');
      _syncBoardPieces();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Raja menyerap serangan. Sisa 1 nyawa.'),
      ),
    );
  }

  bool _pieceAttacks(
      int from, int to, String piece, Map<int, String> pieces) {
    final dx = (to % 8) - (from % 8);
    final dy = (to ~/ 8) - (from ~/ 8);
    final absX = dx.abs();
    final absY = dy.abs();
    final type = piece.toLowerCase();
    if (type == 'n') return (absX == 1 && absY == 2) || (absX == 2 && absY == 1);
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
    _recordPosition();
    if (_game.game_over || (_positionCounts[_positionKey()] ?? 0) >= 3) {
      _finishGame();
    } else if (_game.turn == chess.Chess.BLACK) {
      _playBotMove();
    }
  }

  String _positionKey() => _game.fen.split(' ').take(4).join(' ');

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
        outcome: _game.turn == chess.Chess.BLACK
            ? MatchOutcome.win
            : MatchOutcome.loss,
        reason: _game.turn == chess.Chess.BLACK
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
    } else if (_game.half_moves >= 100) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Remis karena aturan 50 langkah.',
      );
    } else if (_game.in_threefold_repetition ||
        (_positionCounts[_positionKey()] ?? 0) >= 3) {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Remis karena posisi yang sama terulang tiga kali.',
      );
    } else {
      result = const MatchResult(
        outcome: MatchOutcome.draw,
        reason: 'Pertandingan berakhir remis.',
      );
    }
    _endDispatched = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onGameOver(result);
    });
  }

  Future<void> _playBotMove() async {
    if (_botThinking || _game.turn != chess.Chess.BLACK || _game.game_over) {
      return;
    }
    _botThinking = true;
    final positionFen = _game.fen;
    try {
      final move = await _ai.chooseMove(_game, widget.difficulty);
      if (!mounted || _game.fen != positionFen) return;
      if (move == null) {
        _finishGame();
        return;
      }
      final moveSan = _game.move_to_san(move);
      setState(() {
        _game.move(move);
        _moveLog.add(moveSan);
        _syncBoardPieces();
      });
      if (_game.in_check &&
          widget.power.id == CustomPowerId.undyingKing &&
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
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Langkah terakhir dibatalkan')),
              );
            },
            onForceMove: () {
              Navigator.pop(context);
              if (_game.turn == chess.Chess.BLACK) _playBotMove();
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
              widget.onBack();
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boardSize =
        (MediaQuery.sizeOf(context).width - 40).clamp(260.0, 420.0).toDouble();
    return Column(
      children: [
        // Header with more_vert icon
        AppHeader(
          title:
              widget.difficulty == ChessAiDifficulty.easy
                  ? 'Bot Easy'
                  : 'Bot Hard',
          onBack: widget.onBack,
          trailing: InkWell(
            onTap: _openMenuArena,
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(4.0),
              child: Icon(Icons.more_vert, color: AppColors.inkDark),
            ),
          ),
        ),

        Expanded(
          child: ListView(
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
                        child: ChessPieceGlyph(piece: _powerGlyph, squareSize: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.power.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            widget.power.shortDescription,
                            style: TextStyle(
                              fontSize: 9,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.power.id == CustomPowerId.undyingKing)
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
                            color: _kingLives == 2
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
                      (_) => const ChessPieceGlyph(piece: 'p', squareSize: 14),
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
                    child: const Text(
                      '00:42',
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
                    child: const Text(
                      '00:57',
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

              // Control buttons row: [ Undo ] [ Flip ] [ Force ] [ Baru ] [ Simpan ]
              Row(
                children: [
                  _MiniControlButton(
                    label: 'Undo',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Undo langkah')),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  _MiniControlButton(
                    label: 'Flip',
                    onTap: () {
                      setState(() => isFlipped = !isFlipped);
                    },
                  ),
                  const SizedBox(width: 6),
                  _MiniControlButton(
                    label: 'Force',
                    onTap: () {
                      if (_game.turn == chess.Chess.BLACK) _playBotMove();
                    },
                  ),
                  const SizedBox(width: 6),
                  _MiniControlButton(
                    label: 'Baru',
                    onTap: () {
                      setState(() => _resetBoard());
                    },
                  ),
                  const SizedBox(width: 6),
                  _MiniControlButton(
                    label: 'Simpan',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pertandingan disimpan')),
                      );
                    },
                  ),
                ],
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

              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Petak bertanda = langkah legal  •  lingkaran = tangkapan',
                  style: TextStyle(fontSize: 9, color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniControlButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MiniControlButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 32,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: AppColors.inkDark,
            side: const BorderSide(color: AppColors.inkDark, width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _MenuArenaSheet extends StatelessWidget {
  final VoidCallback onSurrender;
  final VoidCallback onFlip;
  final VoidCallback onUndo;
  final VoidCallback onForceMove;
  final VoidCallback onNewGame;
  final VoidCallback onSaveAndExit;

  const _MenuArenaSheet({
    required this.onSurrender,
    required this.onFlip,
    required this.onUndo,
    required this.onForceMove,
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
            title: 'Force Move',
            subtitle: 'Paksa bot segera melangkah',
            onTap: onForceMove,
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

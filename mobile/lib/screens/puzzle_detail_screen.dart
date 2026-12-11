import 'package:chess/chess.dart' as chess;
import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/chess_widgets.dart';
import '../widgets/common_widgets.dart';

class PuzzleDetailScreen extends StatefulWidget {
  final String puzzleTitle;
  final VoidCallback onBack;
  final ChessWarApi api;

  const PuzzleDetailScreen({
    super.key,
    required this.puzzleTitle,
    required this.onBack,
    required this.api,
  });

  @override
  State<PuzzleDetailScreen> createState() => _PuzzleDetailScreenState();
}

class _PuzzleDetailScreenState extends State<PuzzleDetailScreen> {
  chess.Chess _game = chess.Chess();
  Map<int, String> boardPieces = {};
  List<int> moveDots = [];
  List<String> _playerMoves = [];
  Map<String, dynamic>? _puzzle;
  int? selectedSquare;
  bool _loading = true;
  bool _checkingMove = false;
  bool _hasSolved = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadPuzzle();
  }

  Future<void> _loadPuzzle() async {
    try {
      final puzzle = await widget.api.puzzle(widget.puzzleTitle);
      _game = chess.Chess.fromFEN(
        puzzle['fen'] as String,
        check_validity: false,
      );
      _syncPieces();
      if (mounted)
        setState(() {
          _puzzle = puzzle;
          _loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _message = 'Puzzle tidak dapat dimuat.';
          _loading = false;
        });
    }
  }

  void _syncPieces() {
    final ranks = _game.fen.split(' ').first.split('/');
    final pieces = <int, String>{};
    for (var row = 0; row < 8; row++) {
      var file = 0;
      final rank = 7 - row;
      for (final char in ranks[row].split('')) {
        final empty = int.tryParse(char);
        if (empty != null) {
          file += empty;
        } else {
          pieces[rank * 8 + file] = char;
          file++;
        }
      }
    }
    boardPieces = pieces;
  }

  String _algebraic(int square) =>
      '${String.fromCharCode(97 + square % 8)}${square ~/ 8 + 1}';

  int _squareIndex(String value) =>
      (int.parse(value.substring(1)) - 1) * 8 + value.codeUnitAt(0) - 97;

  Future<void> _handleSquareTap(int index) async {
    if (_checkingMove || _hasSolved) return;
    final side = _puzzle?['side_to_move'] as String? ?? 'white';
    final sidePieceIsWhite = side == 'white';
    if (selectedSquare == null ||
        (index != selectedSquare &&
            !(moveDots.contains(index) || boardPieces[index] != null))) {
      final piece = boardPieces[index];
      if (piece == null || (piece == piece.toUpperCase()) != sidePieceIsWhite) {
        setState(() {
          selectedSquare = null;
          moveDots = [];
        });
        return;
      }
      final moves =
          _game
              .moves({'verbose': true})
              .where((move) => move['from'] == _algebraic(index))
              .map((move) => _squareIndex(move['to'] as String))
              .toList();
      setState(() {
        selectedSquare = index;
        moveDots = moves;
        _message = null;
      });
      return;
    }

    final from = selectedSquare!;
    final legal =
        _game
            .moves({'verbose': true})
            .where(
              (move) =>
                  move['from'] == _algebraic(from) &&
                  move['to'] == _algebraic(index),
            )
            .toList();
    if (legal.isEmpty) {
      setState(() {
        selectedSquare = null;
        moveDots = [];
      });
      return;
    }
    final move = legal.first;
    final uci = '${move['from']}${move['to']}${move['promotion'] ?? ''}';
    final proposed = [..._playerMoves, uci];
    setState(() => _checkingMove = true);
    try {
      final result = await widget.api.recordPuzzleAttempt(
        widget.puzzleTitle,
        moves: proposed,
      );
      if (!mounted) return;
      if (result['correct'] != true) {
        setState(() {
          _checkingMove = false;
          selectedSquare = null;
          moveDots = [];
          _message = 'Langkah belum tepat. Coba lagi.';
        });
        return;
      }

      setState(() {
        _playerMoves = proposed;
        _game.move({
          'from': move['from'],
          'to': move['to'],
          if (move['promotion'] != null) 'promotion': move['promotion'],
        });
        final responseMove = result['response_move'] as String?;
        if (responseMove != null && responseMove.length >= 4) {
          _game.move({
            'from': responseMove.substring(0, 2),
            'to': responseMove.substring(2, 4),
            if (responseMove.length > 4) 'promotion': responseMove.substring(4),
          });
        }
        _syncPieces();
        selectedSquare = null;
        moveDots = [];
        _checkingMove = false;
        _hasSolved = result['solved'] == true;
        _message = _hasSolved ? 'Puzzle terselesaikan!' : 'Langkah benar.';
      });
    } on ApiException catch (error) {
      if (mounted)
        setState(() {
          _checkingMove = false;
          _message = error.message;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _checkingMove = false;
          _message = 'Tidak dapat memvalidasi langkah.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = _puzzle;
    return Column(
      children: [
        AppHeader(
          title: puzzle?['name'] as String? ?? 'Puzzle',
          onBack: widget.onBack,
        ),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (puzzle == null)
          Expanded(
            child: Center(child: Text(_message ?? 'Puzzle gagal dimuat.')),
          )
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${puzzle['diff_label']}  |  ${puzzle['difficulty']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkDark,
                      ),
                    ),
                    Text(
                      '${puzzle['side_to_move'] == 'white' ? 'Putih' : 'Hitam'} jalan',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: ChessBoardView(
                    size: 260,
                    pieces: boardPieces,
                    moveDots: moveDots,
                    selectedSquare: selectedSquare,
                    onSquareTap: _handleSquareTap,
                  ),
                ),
                const SizedBox(height: 16),
                if (_message != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color:
                          _hasSolved ? AppColors.inkDark : AppColors.goldLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _hasSolved ? Colors.white : AppColors.inkDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (_checkingMove) const LinearProgressIndicator(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        label: 'Langkah',
                        value: '${_playerMoves.length}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricCard(
                        label: 'Target',
                        value: puzzle['diff_label'] as String,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                OutlineButton(
                  label: 'KEMBALI KE DAFTAR',
                  onPressed: widget.onBack,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
      ],
    );
  }
}

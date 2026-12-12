import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';

class ChessBoardView extends StatefulWidget {
  final double size;
  final Map<int, String>?
  pieces; // index 0..63 -> piece symbol (e.g. 'P', 'k', etc.)
  final List<int>? moveDots; // square indices with golden dots
  final List<int>? specialMoveDots;
  final List<int>? captureRings; // square indices with golden rings
  final int? selectedSquare;
  final bool flipped;
  final ValueChanged<int>? onSquareTap;
  final ValueChanged<bool>? onBoardPointerActive;

  const ChessBoardView({
    super.key,
    required this.size,
    this.pieces,
    this.moveDots,
    this.specialMoveDots,
    this.captureRings,
    this.selectedSquare,
    this.flipped = false,
    this.onSquareTap,
    this.onBoardPointerActive,
  });

  @override
  State<ChessBoardView> createState() => _ChessBoardViewState();
}

class _ChessBoardViewState extends State<ChessBoardView> {
  late Map<int, int> _pieceIds;
  int _nextPieceId = 0;
  int? _draggingSquare;
  Offset? _dragPosition;

  @override
  void initState() {
    super.initState();
    _pieceIds = {
      for (final square in (widget.pieces ?? const <int, String>{}).keys)
        square: _nextPieceId++,
    };
  }

  @override
  void didUpdateWidget(covariant ChessBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPieces = oldWidget.pieces ?? const <int, String>{};
    final newPieces = widget.pieces ?? const <int, String>{};
    final nextIds = <int, int>{};
    final unmatchedOld = <int>[];

    for (final entry in oldPieces.entries) {
      if (newPieces[entry.key] == entry.value) {
        nextIds[entry.key] = _pieceIds[entry.key]!;
      } else {
        unmatchedOld.add(entry.key);
      }
    }

    for (final entry in newPieces.entries) {
      if (nextIds.containsKey(entry.key)) continue;
      var sourceIndex = unmatchedOld.indexWhere(
        (square) => oldPieces[square] == entry.value,
      );
      if (sourceIndex < 0) {
        sourceIndex = unmatchedOld.indexWhere((square) {
          final oldPiece = oldPieces[square]!;
          final oldIsWhite = oldPiece == oldPiece.toUpperCase();
          final newIsWhite = entry.value == entry.value.toUpperCase();
          return oldPiece.toLowerCase() == 'p' && oldIsWhite == newIsWhite;
        });
      }
      if (sourceIndex >= 0) {
        final sourceSquare = unmatchedOld.removeAt(sourceIndex);
        nextIds[entry.key] = _pieceIds[sourceSquare]!;
      } else {
        nextIds[entry.key] = _nextPieceId++;
      }
    }
    _pieceIds = nextIds;
  }

  int? _squareAt(Offset position) {
    const borderInset = 2.5;
    final cellSize = (widget.size - borderInset * 2) / 8;
    final col = ((position.dx - borderInset) / cellSize).floor();
    final row = ((position.dy - borderInset) / cellSize).floor();
    if (col < 0 || col > 7 || row < 0 || row > 7) return null;
    return widget.flipped ? row * 8 + (7 - col) : (7 - row) * 8 + col;
  }

  void _onPanStart(DragStartDetails details) {
    final square = _squareAt(details.localPosition);
    if (square == null || widget.pieces?[square] == null) return;
    setState(() {
      _draggingSquare = square;
      _dragPosition = details.localPosition;
    });
    widget.onSquareTap?.call(square);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_draggingSquare == null) return;
    setState(() => _dragPosition = details.localPosition);
  }

  void _onPanEnd(DragEndDetails details) {
    final destination =
        _dragPosition == null ? null : _squareAt(_dragPosition!);
    setState(() {
      _draggingSquare = null;
      _dragPosition = null;
    });
    if (destination != null) widget.onSquareTap?.call(destination);
  }

  @override
  Widget build(BuildContext context) {
    final pieces = widget.pieces ?? const <int, String>{};
    final cellSize = (widget.size - 5) / 8;
    final coordinateSize = (cellSize * 0.19).clamp(8.0, 12.0).toDouble();

    return Listener(
      // A vertical ListView otherwise competes with the board for the same
      // drag. Pause its scrolling while a pointer is interacting with a square.
      onPointerDown: (_) => widget.onBoardPointerActive?.call(true),
      onPointerUp: (_) => widget.onBoardPointerActive?.call(false),
      onPointerCancel: (_) => widget.onBoardPointerActive?.call(false),
      child: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onPanCancel: () {
          setState(() {
            _draggingSquare = null;
            _dragPosition = null;
          });
          widget.onBoardPointerActive?.call(false);
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.boardCoordinate, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.inkDark.withValues(alpha: 0.2),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                  ),
                  itemCount: 64,
                  itemBuilder: (context, index) {
                    final row = index ~/ 8;
                    final col = index % 8;
                    final isLight = (row + col) % 2 == 0;
                    final square =
                        widget.flipped
                            ? row * 8 + (7 - col)
                            : (7 - row) * 8 + col;
                    final isSelected = widget.selectedSquare == square;
                    final hasMoveDot =
                        widget.moveDots?.contains(square) ?? false;
                    final hasSpecialMoveDot =
                        widget.specialMoveDots?.contains(square) ?? false;
                    final piece = pieces[square];
                    final coordinateColor =
                        isLight
                            ? AppColors.boardCoordinate
                            : AppColors.boardCoordinateOnDark;

                    return GestureDetector(
                      onTap: () => widget.onSquareTap?.call(square),
                      child: Container(
                        color:
                            isLight
                                ? AppColors.boardLight
                                : AppColors.boardDark,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (isSelected)
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.gold.withValues(alpha: 0.4),
                                  border: Border.all(
                                    color: AppColors.gold,
                                    width: 2,
                                  ),
                                ),
                              ),
                            if ((hasMoveDot || hasSpecialMoveDot) &&
                                !isSelected)
                              Positioned.fill(
                                child: ColoredBox(
                                  color: const Color(0xFF38A169).withValues(
                                    alpha: piece == null ? 0.48 : 0.68,
                                  ),
                                ),
                              ),
                            if ((hasMoveDot || hasSpecialMoveDot) &&
                                piece == null &&
                                !isSelected)
                              Container(
                                width: cellSize * 0.2,
                                height: cellSize * 0.2,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            if (col == 0)
                              Positioned(
                                left: 3,
                                top: 1,
                                child: Text(
                                  widget.flipped ? '${row + 1}' : '${8 - row}',
                                  style: TextStyle(
                                    color: coordinateColor,
                                    fontSize: coordinateSize,
                                    height: 1,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (row == 7)
                              Positioned(
                                right: 3,
                                bottom: 1,
                                child: Text(
                                  String.fromCharCode(
                                    widget.flipped ? 104 - col : 97 + col,
                                  ),
                                  style: TextStyle(
                                    color: coordinateColor,
                                    fontSize: coordinateSize,
                                    height: 1,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              for (final entry in pieces.entries)
                AnimatedPositioned(
                  key: ValueKey(_pieceIds[entry.key]),
                  duration:
                      entry.key == _draggingSquare
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                  curve: Curves.easeInOutCubic,
                  left:
                      entry.key == _draggingSquare && _dragPosition != null
                          ? _dragPosition!.dx - 2.5 - cellSize / 2
                          : (widget.flipped
                                  ? 7 - entry.key % 8
                                  : entry.key % 8) *
                              cellSize,
                  top:
                      entry.key == _draggingSquare && _dragPosition != null
                          ? _dragPosition!.dy - 2.5 - cellSize / 2
                          : (widget.flipped
                                  ? entry.key ~/ 8
                                  : 7 - entry.key ~/ 8) *
                              cellSize,
                  width: cellSize,
                  height: cellSize,
                  child: IgnorePointer(
                    child: Center(
                      child: ChessPieceGlyph(
                        piece: entry.value,
                        squareSize: cellSize,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChessPieceGlyph extends StatelessWidget {
  final String piece;
  final double squareSize;

  const ChessPieceGlyph({
    super.key,
    required this.piece,
    required this.squareSize,
  });

  @override
  Widget build(BuildContext context) {
    final colorCode = piece == piece.toUpperCase() ? 'w' : 'b';
    return SizedBox.square(
      dimension: squareSize * 0.9,
      child: SvgPicture.asset(
        'assets/pieces/cburnett/$colorCode${piece.toUpperCase()}.svg',
        fit: BoxFit.contain,
      ),
    );
  }
}

class MiniPowerBoardPreview extends StatelessWidget {
  final double size;

  const MiniPowerBoardPreview({super.key, this.size = 130});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(
          color: AppColors.inkDark.withValues(alpha: 0.5),
          width: 1.2,
        ),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
        ),
        itemCount: 25,
        itemBuilder: (context, index) {
          final row = index ~/ 5;
          final col = index % 5;
          final isLight = (row + col) % 2 == 0;
          final isCenter = index == 12; // center king
          // Surrounding 8 squares have dots: rows 1..3, cols 1..3 except center
          final isSurrounding =
              (row >= 1 && row <= 3 && col >= 1 && col <= 3) && !isCenter;

          return Container(
            color: isLight ? AppColors.boardLight : AppColors.boardDark,
            child: Center(
              child:
                  isCenter
                      ? ChessPieceGlyph(piece: 'k', squareSize: size / 5)
                      : isSurrounding
                      ? Container(
                        width: size / 5 * 0.28,
                        height: size / 5 * 0.28,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                        ),
                      )
                      : null,
            ),
          );
        },
      ),
    );
  }
}

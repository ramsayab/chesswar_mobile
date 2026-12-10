import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ChessBoardView extends StatelessWidget {
  final double size;
  final Map<int, String>?
  pieces; // index 0..63 -> piece symbol (e.g. 'P', 'k', etc.)
  final List<int>? moveDots; // square indices with golden dots
  final List<int>? specialMoveDots;
  final List<int>? captureRings; // square indices with golden rings
  final int? selectedSquare;
  final bool flipped;
  final ValueChanged<int>? onSquareTap;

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
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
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
          final square = flipped ? row * 8 + (7 - col) : (7 - row) * 8 + col;
          final isSelected = selectedSquare == square;
          final hasMoveDot = moveDots?.contains(square) ?? false;
          final hasSpecialMoveDot = specialMoveDots?.contains(square) ?? false;
          final hasCaptureRing = captureRings?.contains(square) ?? false;
          final piece = pieces?[square];
          final coordinateSize = (size / 8 * 0.19).clamp(8.0, 12.0).toDouble();
          final coordinateColor = isLight
              ? AppColors.boardCoordinate
              : AppColors.boardCoordinateOnDark;

          return GestureDetector(
            onTap: () => onSquareTap?.call(square),
            child: Container(
              color: isLight ? AppColors.boardLight : AppColors.boardDark,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Selected square highlight
                  if (isSelected)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.4),
                        border: Border.all(color: AppColors.gold, width: 2),
                      ),
                    ),

                  // Move dot (golden filled circle)
                  if (hasMoveDot && piece == null)
                    Container(
                      width: size / 8 * 0.28,
                      height: size / 8 * 0.28,
                      decoration: const BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                      ),
                    ),

                  if (hasSpecialMoveDot && piece == null)
                    Container(
                      width: size / 8 * 0.32,
                      height: size / 8 * 0.32,
                    decoration: const BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                      ),
                    ),

                  // Capture ring (golden ring indicator around piece)
                  if (hasCaptureRing || (hasMoveDot && piece != null))
                    Container(
                      width: size / 8 * 0.72,
                      height: size / 8 * 0.72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold, width: 2.5),
                      ),
                    ),

                  if (hasSpecialMoveDot && piece != null)
                    Container(
                      width: size / 8 * 0.72,
                      height: size / 8 * 0.72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold, width: 2.5),
                      ),
                    ),

                  // Piece glyph
                  if (piece != null)
                    ChessPieceGlyph(piece: piece, squareSize: size / 8),

                  if (col == 0)
                    Positioned(
                      left: 3,
                      top: 1,
                      child: Text(
                        flipped ? '${row + 1}' : '${8 - row}',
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
                        String.fromCharCode(flipped ? 104 - col : 97 + col),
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
    return SizedBox.square(
      dimension: squareSize * 0.9,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ChessPiecePainter(piece),
          isComplex: true,
        ),
      ),
    );
  }
}

/// Chessmen drawn as vector shapes so they stay crisp on every screen density.
class _ChessPiecePainter extends CustomPainter {
  final String piece;

  const _ChessPiecePainter(this.piece);

  bool get _isWhite => piece == piece.toUpperCase();
  String get _type => piece.toUpperCase();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (_type == 'P') {
      canvas.translate(50, 50);
      canvas.scale(1.08, 1.02);
      canvas.translate(-50, -50);
    }

    final fill =
        Paint()
          ..isAntiAlias = true
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                _isWhite
                    ? const [Color(0xFFFFFEF8), Color(0xFFD8C9B2)]
                    : const [Color(0xFF34363B), Color(0xFF08090B)],
          ).createShader(const Rect.fromLTWH(10, 8, 80, 88));
    final outline =
        Paint()
          ..isAntiAlias = true
          ..color = _isWhite ? const Color(0xFF191C20) : const Color(0xFFEAD8B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;
    final accent =
        Paint()
          ..isAntiAlias = true
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;

    for (final path in _shapes()) {
      canvas.drawShadow(path, Colors.black.withValues(alpha: 0.2), 1.5, true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }
    _drawDetails(canvas, accent);
    canvas.restore();
  }

  Path _base() =>
      Path()
        ..moveTo(23, 82)
        ..quadraticBezierTo(50, 76, 77, 82)
        ..lineTo(83, 91)
        ..quadraticBezierTo(50, 99, 17, 91)
        ..close();

  Path _foot() =>
      Path()
        ..moveTo(30, 76)
        ..quadraticBezierTo(50, 72, 70, 76)
        ..lineTo(77, 83)
        ..quadraticBezierTo(50, 89, 23, 83)
        ..close();

  List<Path> _shapes() {
    final base = _base();
    final foot = _foot();
    switch (_type) {
      case 'P':
        return [
          base,
          foot,
          Path()
            ..moveTo(32, 74)
            ..cubicTo(39, 67, 42, 61, 42, 55)
            ..cubicTo(42, 49, 38, 46, 38, 41)
            ..cubicTo(38, 33, 43, 29, 50, 29)
            ..cubicTo(57, 29, 62, 33, 62, 41)
            ..cubicTo(62, 46, 58, 49, 58, 55)
            ..cubicTo(58, 61, 61, 67, 68, 74)
            ..close(),
          Path()..addOval(
            Rect.fromCircle(center: const Offset(50, 23), radius: 13),
          ),
        ];
      case 'R':
        return [
          base,
          foot,
          Path()
            ..moveTo(31, 73)
            ..lineTo(36, 39)
            ..lineTo(31, 34)
            ..lineTo(31, 20)
            ..lineTo(42, 20)
            ..lineTo(42, 28)
            ..lineTo(48, 28)
            ..lineTo(48, 18)
            ..lineTo(58, 18)
            ..lineTo(58, 28)
            ..lineTo(64, 28)
            ..lineTo(64, 20)
            ..lineTo(75, 20)
            ..lineTo(75, 34)
            ..lineTo(70, 39)
            ..lineTo(75, 73)
            ..close(),
        ];
      case 'B':
        return [
          base,
          foot,
          Path()
            ..moveTo(34, 74)
            ..quadraticBezierTo(43, 64, 39, 55)
            ..quadraticBezierTo(34, 43, 43, 32)
            ..lineTo(47, 27)
            ..lineTo(44, 22)
            ..lineTo(50, 15)
            ..lineTo(56, 22)
            ..lineTo(53, 27)
            ..lineTo(58, 32)
            ..quadraticBezierTo(67, 43, 61, 55)
            ..quadraticBezierTo(57, 64, 66, 74)
            ..close(),
        ];
      case 'Q':
        return [
          base,
          foot,
          Path()
            ..moveTo(31, 73)
            ..lineTo(36, 45)
            ..lineTo(29, 30)
            ..lineTo(43, 39)
            ..lineTo(50, 24)
            ..lineTo(57, 39)
            ..lineTo(71, 30)
            ..lineTo(64, 45)
            ..lineTo(69, 73)
            ..close(),
          for (final x in [29.0, 43.0, 50.0, 57.0, 71.0])
            Path()..addOval(
              Rect.fromCircle(
                center: Offset(x, x == 50 ? 21 : 28),
                radius: 4.5,
              ),
            ),
        ];
      case 'K':
        return [
          base,
          foot,
          Path()
            ..moveTo(33, 73)
            ..quadraticBezierTo(40, 62, 39, 51)
            ..quadraticBezierTo(38, 42, 45, 37)
            ..lineTo(55, 37)
            ..quadraticBezierTo(62, 43, 61, 52)
            ..quadraticBezierTo(60, 63, 67, 73)
            ..close(),
          Path()
            ..moveTo(46, 31)
            ..lineTo(46, 20)
            ..lineTo(40, 20)
            ..lineTo(40, 15)
            ..lineTo(46, 15)
            ..lineTo(46, 7)
            ..lineTo(54, 7)
            ..lineTo(54, 15)
            ..lineTo(60, 15)
            ..lineTo(60, 20)
            ..lineTo(54, 20)
            ..lineTo(54, 31)
            ..close(),
        ];
      case 'N':
        return [
          base,
          foot,
          Path()
            ..moveTo(29, 73)
            ..lineTo(31, 64)
            ..quadraticBezierTo(39, 59, 36, 51)
            ..quadraticBezierTo(31, 39, 39, 30)
            ..quadraticBezierTo(45, 23, 57, 20)
            ..lineTo(52, 13)
            ..lineTo(67, 20)
            ..quadraticBezierTo(79, 29, 71, 43)
            ..quadraticBezierTo(66, 50, 70, 57)
            ..lineTo(77, 73)
            ..close(),
        ];
      default:
        return [base, foot];
    }
  }

  void _drawDetails(Canvas canvas, Paint accent) {
    final lines = Path();
    if (_type == 'P') {
      final highlight = Paint()
        ..isAntiAlias = true
        ..color = _isWhite
            ? Colors.white.withValues(alpha: 0.72)
            : const Color(0xFFB9C1CB).withValues(alpha: 0.58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(50, 23), radius: 9),
        3.55,
        1.05,
        false,
        highlight,
      );
      lines
        ..moveTo(43, 45)
        ..cubicTo(42, 51, 46, 58, 42, 64);
      canvas.drawPath(lines, highlight);
      return;
    } else if (_type == 'B') {
      lines
        ..moveTo(44, 36)
        ..lineTo(56, 48);
    } else if (_type == 'N') {
      lines
        ..moveTo(41, 53)
        ..quadraticBezierTo(52, 60, 68, 54);
      canvas.drawCircle(
        const Offset(59, 35),
        2.2,
        Paint()..color = AppColors.gold,
      );
    } else if (_type == 'R') {
      lines
        ..moveTo(37, 44)
        ..lineTo(64, 44)
        ..moveTo(36, 54)
        ..lineTo(65, 54);
    } else {
      lines
        ..moveTo(39, 68)
        ..quadraticBezierTo(50, 72, 61, 68);
    }
    canvas.drawPath(lines, accent);
  }

  @override
  bool shouldRepaint(covariant _ChessPiecePainter oldDelegate) =>
      oldDelegate.piece != piece;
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

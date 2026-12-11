import 'package:flutter/material.dart';
import '../models/custom_power.dart';
import '../services/chess_ai_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chess_widgets.dart';
import '../widgets/common_widgets.dart';

class PowerRevealScreen extends StatelessWidget {
  final CustomPower power;
  final ChessAiDifficulty difficulty;
  final VoidCallback onStartMatch;

  const PowerRevealScreen({
    super.key,
    required this.power,
    required this.difficulty,
    required this.onStartMatch,
  });

  String get _piece => switch (power.id) {
    CustomPowerId.confusedPawn => 'P',
    CustomPowerId.blinkKnight => 'N',
    CustomPowerId.superRook => 'R',
    CustomPowerId.undyingKing => 'K',
    CustomPowerId.omniQueen => 'Q',
    CustomPowerId.greyBishop => 'B',
  };

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const AppHeader(title: 'Kekuatan terpilih'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.inkDark,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        alignment: Alignment.center,
                        child: ChessPieceGlyph(piece: _piece, squareSize: 55),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        power.name.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        power.shortDescription,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.lime,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 17),
                      Text(
                        power.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFE2E6D8),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.smart_toy_outlined,
                          color: AppColors.coral, size: 23),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('LAWANMU', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.muted)),
                            const SizedBox(height: 3),
                            Text(
                              'Bot ${difficulty.name[0].toUpperCase()}${difficulty.name.substring(1)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.inkDark),
                            ),
                          ],
                        ),
                      ),
                      const Text('PUTIH', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1, color: AppColors.ink)),
                    ],
                  ),
                ),
                const SizedBox(height: 21),
                PrimaryButton(label: 'MULAI BERTANDING', onPressed: onStartMatch),
              ],
            ),
          ),
        ],
      );
}

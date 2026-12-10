import 'package:flutter/material.dart';
import '../models/custom_power.dart';
import '../models/match_result.dart';
import '../services/chess_ai_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class GameOverScreen extends StatelessWidget {
  final VoidCallback onPlayAgain;
  final VoidCallback onGoHome;
  final CustomPower power;
  final ChessAiDifficulty difficulty;
  final MatchResult result;

  const GameOverScreen({
    super.key,
    required this.onPlayAgain,
    required this.onGoHome,
    required this.power,
    required this.difficulty,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final resultColor = switch (result.outcome) {
      MatchOutcome.win => AppColors.ink,
      MatchOutcome.loss => AppColors.danger,
      MatchOutcome.draw => AppColors.goldDark,
    };

    return Column(
      children: [
        const SizedBox(height: 24),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
                decoration: BoxDecoration(
                  color: AppColors.inkDark,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Icon(
                      result.outcome == MatchOutcome.draw
                          ? Icons.handshake_rounded
                          : result.outcome == MatchOutcome.win
                              ? Icons.emoji_events_rounded
                              : Icons.flag_rounded,
                      size: 42,
                      color: AppColors.lime,
                    ),
                    const SizedBox(height: 13),
                    Text(
                      result.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: resultColor == AppColors.ink
                            ? AppColors.lime
                            : resultColor,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      result.reason,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFE2E6D8),
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _SummaryRow(label: 'Kekuatan', value: power.name),
                    const SizedBox(height: 11),
                    _SummaryRow(
                      label: 'Tingkat bot',
                      value: difficulty == ChessAiDifficulty.easy
                          ? 'Easy'
                          : 'Hard',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(label: 'MAIN LAGI', onPressed: onPlayAgain),
              const SizedBox(height: 10),
              OutlineButton(label: 'KE BERANDA', onPressed: onGoHome),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.inkDark,
            ),
          ),
        ],
      );
}

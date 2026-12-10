import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeader(title: 'Papan peringkat'),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(32)),
                      child: const Icon(Icons.emoji_events_rounded, size: 54, color: AppColors.inkDark),
                    ),
                    const SizedBox(height: 23),
                    const Text('Papan masih kosong', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.4, color: AppColors.inkDark)),
                    const SizedBox(height: 9),
                    const Text('Peringkat akan muncul setelah hasil pertandingan tersedia. Mainkan pertandingan untuk mulai mengisi papan.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.muted)),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.sync_rounded, size: 16, color: AppColors.coral), SizedBox(width: 8), Text('Menunggu data pertandingan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink))]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onPlayNow;
  final VoidCallback onOpenPuzzles;
  final VoidCallback onOpenLeaderboard;
  final bool hasSavedGame;
  final VoidCallback onResumeGame;
  final Map<String, dynamic>? stats;
  final VoidCallback onOpenStats;

  const HomeScreen({
    super.key,
    required this.onPlayNow,
    required this.onOpenPuzzles,
    required this.onOpenLeaderboard,
    required this.hasSavedGame,
    required this.onResumeGame,
    required this.stats,
    required this.onOpenStats,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.inkDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.grid_4x4_rounded,
                color: AppColors.lime,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHESSWAR',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.7,
                    color: AppColors.inkDark,
                  ),
                ),
                Text(
                  'RUANG STRATEGI',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.inkDark,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.lime,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'GILIRANMU MENENTUKAN',
                    style: TextStyle(
                      color: AppColors.lime,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.25,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Satu langkah.\nBanyak kemungkinan.',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 29,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 11),
              const Text(
                'Asah strategi dan hadapi lawan pilihanmu.',
                style: TextStyle(
                  color: Color(0xFFD2D8C9),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              _MiniBoard(),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: onPlayNow,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text(
                    'MASUK KE ARENA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (hasSavedGame) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: onResumeGame,
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: const Text(
                      'RESUME GAME',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.white,
                      side: const BorderSide(color: AppColors.lime),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if ((stats?['total_matches'] as int? ?? 0) > 0) ...[
          const SizedBox(height: 18),
          _HomeStatsCard(stats: stats!, onTap: onOpenStats),
        ],
        const SizedBox(height: 24),
        const Text(
          'LATIHAN & KOMPETISI',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 11),
        _FeatureTile(
          icon: Icons.extension_rounded,
          title: 'Tantangan puzzle',
          detail: 'Cari langkah terbaik dari posisi yang tersedia.',
          accent: AppColors.lime,
          onTap: onOpenPuzzles,
        ),
        const SizedBox(height: 10),
        _FeatureTile(
          icon: Icons.emoji_events_rounded,
          title: 'Papan peringkat',
          detail: 'Lihat hasil pemain setelah data pertandingan tersedia.',
          accent: AppColors.coral,
          onTap: onOpenLeaderboard,
        ),
      ],
    );
  }
}

class _HomeStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  final VoidCallback onTap;

  const _HomeStatsCard({required this.stats, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final total = stats['total_matches'] as int? ?? 0;
    final wins = stats['wins'] as int? ?? 0;
    final winRate = ((stats['win_rate'] as num? ?? 0) * 100).round();
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'STATISTIK PERMAINAN',
                      style: TextStyle(
                        color: AppColors.inkDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Text(
                    'RIWAYAT',
                    style: TextStyle(
                      color: AppColors.inkDark.withValues(alpha: .7),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _HomeStatValue(label: 'Pertandingan', value: '$total'),
                  _HomeStatValue(label: 'Menang', value: '$wins'),
                  _HomeStatValue(label: 'Win rate', value: '$winRate%'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeStatValue extends StatelessWidget {
  final String label;
  final String value;

  const _HomeStatValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.inkDark,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    ),
  );
}

class _MiniBoard extends StatelessWidget {
  final List<String> _pieces = const [
    '♜',
    '·',
    '♞',
    '·',
    '·',
    '♟',
    '·',
    '♙',
    '♙',
    '·',
    '·',
    '♙',
    '·',
    '♘',
    '·',
    '♖',
  ];

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 146,
      height: 146,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 16,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
          ),
          itemBuilder: (context, index) {
            final row = index ~/ 4;
            final col = index % 4;
            final dark = (row + col).isOdd;
            return Container(
              color: dark ? AppColors.boardDark : AppColors.boardLight,
              alignment: Alignment.center,
              child: Text(
                _pieces[index],
                style: TextStyle(
                  fontSize: 25,
                  color: index < 8 ? AppColors.white : AppColors.inkDark,
                  height: 1,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Color accent;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.detail,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .28),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: AppColors.inkDark, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    ),
  );
}

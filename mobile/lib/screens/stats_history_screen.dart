import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class StatsHistoryScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onResumeGame;
  final ChessWarApi api;

  const StatsHistoryScreen({
    super.key,
    required this.onBack,
    required this.onResumeGame,
    required this.api,
  });

  @override
  State<StatsHistoryScreen> createState() => _StatsHistoryScreenState();
}

class _StatsHistoryScreenState extends State<StatsHistoryScreen> {
  bool hasSavedGame = false;
  bool _loading = true;
  String? _loadError;
  Map<String, dynamic>? _savedGame;
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _matches = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    List<Map<String, dynamic>>? matches;
    Map<String, dynamic>? stats;
    Map<String, dynamic>? saved;
    String? errorMessage;

    try {
      matches = await widget.api.myMatches();
    } catch (error) {
      errorMessage = error.toString();
    }
    try {
      stats = await widget.api.myStats();
    } catch (error) {
      errorMessage ??= error.toString();
    }
    try {
      saved = await widget.api.savedGame();
    } on ApiException catch (error) {
      if (error.statusCode != 404) errorMessage ??= error.toString();
    } catch (error) {
      errorMessage ??= error.toString();
    }

    if (mounted) {
      setState(() {
        if (matches != null) _matches = matches;
        if (stats != null) _stats = stats;
        _savedGame = saved;
        hasSavedGame = saved != null;
        _loadError = errorMessage;
        _loading = false;
      });
    }
  }

  int _intValue(dynamic value, [int fallback = 0]) =>
      value is num ? value.round() : fallback;

  double _doubleValue(dynamic value, [double fallback = 0]) =>
      value is num && value.isFinite ? value.toDouble() : fallback;

  double get _winRate =>
      _doubleValue(_stats?['win_rate']).clamp(0, 1).toDouble();

  int get _totalMatches => _intValue(_stats?['total_matches']);

  String _powerName(String? value) => switch (value) {
    'confused_pawn' => 'Confused Pawn',
    'blink_knight' => 'Blink Knight',
    'super_rook' => 'Super Rook',
    'undying_king' => 'Undying King',
    'omni_queen' => 'Omni Queen',
    'grey_bishop' => 'Grey Bishop',
    _ => value ?? 'Power',
  };

  String _duration(int seconds) =>
      '${seconds ~/ 60}m ${(seconds % 60).toString().padLeft(2, '0')}s';

  Future<void> _discardSavedGame() async {
    try {
      await widget.api.deleteSavedGame();
      if (mounted) {
        setState(() {
          hasSavedGame = false;
          _savedGame = null;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game tersimpan gagal dihapus.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(title: 'Statistik & Riwayat', onBack: widget.onBack),
        Expanded(
          child:
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null && _stats == null && _matches.isEmpty
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Statistik gagal dimuat. Periksa koneksi lalu coba lagi.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _loadData,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                  : ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    children: [
                      if (_loadError != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.goldLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Sebagian data belum berhasil dimuat.',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                              TextButton(
                                onPressed: _loadData,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Top 2 cards: Win Rate & Avg Duration
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBg,
                                border: Border.all(color: AppColors.line),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'WIN RATE',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.muted,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Center(
                                    child: SizedBox(
                                      width: 68,
                                      height: 68,
                                      child: CustomPaint(
                                        painter: _DonutChartPainter(
                                          percentage: _winRate,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${(_winRate * 100).round()}%',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.inkDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBg,
                                border: Border.all(color: AppColors.line),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'RATA-RATA DURASI',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.muted,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: Text(
                                      _stats == null
                                          ? '–'
                                          : (_intValue(
                                                    _stats!['average_seconds'],
                                                  ) /
                                                  60)
                                              .toStringAsFixed(1)
                                              .replaceAll('.', ','),
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.inkDark,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Center(
                                    child: Text(
                                      'menit  ($_totalMatches game)',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      // Card: PENGGUNAAN KEKUATAN
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PENGGUNAAN KEKUATAN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                            SizedBox(height: 12),
                            for (final power in const [
                              'confused_pawn',
                              'blink_knight',
                              'super_rook',
                              'undying_king',
                              'omni_queen',
                              'grey_bishop',
                            ]) ...[
                              _PowerProgressBar(
                                title: _powerName(power),
                                progress:
                                    _totalMatches == 0
                                        ? 0
                                        : (_doubleValue(
                                                  (_stats?['power_usage']
                                                      as Map?)?[power],
                                                ) /
                                                _totalMatches)
                                            .clamp(0, 1),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),
                      // Section: Riwayat Pertandingan
                      const Text(
                        'Riwayat Pertandingan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_loading)
                        const Center(child: CircularProgressIndicator())
                      else if (_matches.isEmpty)
                        const Text(
                          'Belum ada pertandingan tersimpan.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        )
                      else
                        for (final match in _matches.take(10)) ...[
                          _MatchHistoryItem(
                            isWin: match['outcome'] == 'win',
                            title:
                                '${_powerName(match['power_type'] as String?)}  Lv.${match['difficulty']}',
                            subtitle:
                                '${match['outcome'] ?? 'unknown'}'
                                    .toUpperCase(),
                            duration: _duration(_intValue(match['total_time'])),
                          ),
                          const SizedBox(height: 8),
                        ],

                      const SizedBox(height: 16),
                      // Card: Game tersimpan
                      if (hasSavedGame)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            border: Border.all(color: AppColors.line),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Game tersimpan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.inkDark,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      '${_powerName(_savedGame?['power_type'] as String?)}  |  Lv.${_savedGame?['difficulty'] ?? 1}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: widget.onResumeGame,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.inkDark,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(60, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'RESUME',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _discardSavedGame,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.inkDark,
                                  side: const BorderSide(
                                    color: AppColors.inkDark,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(54, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'BUANG',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),
                    ],
                  ),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final double percentage;

  _DonutChartPainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 9.0;

    // Background track
    final bgPaint =
        Paint()
          ..color = AppColors.line
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius - strokeWidth / 2, bgPaint);

    // Active arc
    final activePaint =
        Paint()
          ..color = AppColors.inkDark
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    final sweepAngle = 2 * pi * percentage;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
      -pi / 2,
      sweepAngle,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.percentage != percentage;
}

class _PowerProgressBar extends StatelessWidget {
  final String title;
  final double progress;

  const _PowerProgressBar({required this.title, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.inkDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              color: AppColors.line,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: Container(color: AppColors.inkDark),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MatchHistoryItem extends StatelessWidget {
  final bool isWin;
  final String title;
  final String subtitle;
  final String duration;

  const _MatchHistoryItem({
    required this.isWin,
    required this.title,
    required this.subtitle,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isWin ? AppColors.inkDark : const Color(0xFF6E788C),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isWin ? 'MENANG' : 'KALAH',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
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
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            duration,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

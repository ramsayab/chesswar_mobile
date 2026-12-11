import 'package:flutter/material.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PuzzlesScreen extends StatefulWidget {
  final ValueChanged<String> onSelectPuzzle;
  final ChessWarApi api;

  const PuzzlesScreen({
    super.key,
    required this.onSelectPuzzle,
    required this.api,
  });

  @override
  State<PuzzlesScreen> createState() => _PuzzlesScreenState();
}

class _PuzzlesScreenState extends State<PuzzlesScreen> {
  String selectedTab = 'easy';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> puzzles = [];

  @override
  void initState() {
    super.initState();
    _loadPuzzles();
  }

  Future<void> _loadPuzzles() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.puzzles(difficulty: selectedTab);
      if (mounted)
        setState(() {
          puzzles = result;
          _loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _error = 'Puzzle gagal dimuat dari server.';
          _loading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppHeader(title: 'Latihan Puzzle'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Easy / Medium / Hard tabs
              Row(
                children:
                    const {
                      'easy': 'Easy',
                      'medium': 'Medium',
                      'hard': 'Hard',
                    }.entries.map((entry) {
                      final tab = entry.key;
                      final isActive = selectedTab == tab;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: SizedBox(
                            height: 38,
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() => selectedTab = tab);
                                _loadPuzzles();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    isActive
                                        ? AppColors.inkDark
                                        : AppColors.white,
                                foregroundColor:
                                    isActive ? Colors.white : AppColors.inkDark,
                                elevation: 0,
                                side: BorderSide(
                                  color:
                                      isActive
                                          ? AppColors.inkDark
                                          : AppColors.inkDark,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Text(
                                entry.value,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      isActive
                                          ? Colors.white
                                          : AppColors.inkDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                _loading
                    ? 'Memuat puzzle...'
                    : '${puzzles.length} puzzle tersedia',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          Expanded(child: Center(child: Text(_error!)))
        else if (puzzles.isEmpty)
          const Expanded(
            child: Center(child: Text('Belum ada puzzle untuk tingkat ini.')),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              itemCount: puzzles.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final puzzle = puzzles[index];

                return InkWell(
                  onTap: () => widget.onSelectPuzzle(puzzle['id'] as String),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        // Chess icon box
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            border: Border.all(color: AppColors.line),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text(
                              '♚',
                              style: TextStyle(
                                fontSize: 24,
                                color: AppColors.inkDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        // Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                puzzle['name'] as String,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.inkDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                puzzle['diff_label'] as String,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Right badge & attempts
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '+50 XP',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sumber: ${puzzle['source']}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

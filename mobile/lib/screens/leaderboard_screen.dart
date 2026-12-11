import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LeaderboardScreen extends StatefulWidget {
  final ChessWarApi api;

  const LeaderboardScreen({super.key, required this.api});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<List<Map<String, dynamic>>> _entries;

  @override
  void initState() {
    super.initState();
    _entries = widget.api.leaderboard();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppHeader(title: 'Papan peringkat'),
      Expanded(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _entries,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              final message =
                  snapshot.error is ApiException
                      ? (snapshot.error as ApiException).message
                      : 'Tidak dapat mengambil papan peringkat.';
              return _MessageState(message: message);
            }
            final entries = snapshot.data ?? [];
            if (entries.isEmpty) {
              return const _MessageState(
                message:
                    'Papan masih kosong. Mainkan pertandingan untuk mulai mengisi papan.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.coral,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry['username'] as String? ?? 'Pemain',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkDark,
                          ),
                        ),
                      ),
                      Text(
                        'Lv. ${entry['level']}  ·  ${entry['total_xp']} XP',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

class _MessageState extends StatelessWidget {
  final String message;

  const _MessageState({required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: AppColors.muted,
        ),
      ),
    ),
  );
}

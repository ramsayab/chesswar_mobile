import 'package:flutter/material.dart';

import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminMatchesScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;

  const AdminMatchesScreen({
    super.key,
    required this.api,
    required this.onBack,
  });

  @override
  State<AdminMatchesScreen> createState() => _AdminMatchesScreenState();
}

class _AdminMatchesScreenState extends State<AdminMatchesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _matches = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.adminMatches();
      if (mounted)
        setState(() {
          _matches = result;
          _loading = false;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _error = error.toString();
          _loading = false;
        });
    }
  }

  String _outcome(String value) => switch (value) {
    'win' => 'Menang',
    'loss' => 'Kalah',
    _ => 'Remis',
  };

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppHeader(title: 'Data Pertandingan', onBack: widget.onBack),
      Expanded(
        child:
            _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      TextButton(
                        onPressed: _load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                )
                : _matches.isEmpty
                ? const Center(child: Text('Belum ada pertandingan.'))
                : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    itemCount: _matches.length,
                    itemBuilder: (context, index) {
                      final match = _matches[index];
                      final moves = (match['move_history'] as List? ?? []).join(
                        '  ',
                      );
                      final power = (match['power_type'] as String? ?? '')
                          .replaceAll('_', ' ');
                      final seconds = match['total_time'] as int? ?? 0;
                      return Card(
                        color: AppColors.cardBg,
                        child: ExpansionTile(
                          title: Text(
                            '@${match['username']} · ${_outcome(match['outcome'] as String)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${match['email']}\n${match['difficulty']}/3 · $power · ${seconds ~/ 60}m ${seconds % 60}s · +${match['xp_earned']} XP',
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  moves.isEmpty
                                      ? 'Tidak ada catatan langkah.'
                                      : moves,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;
  final VoidCallback onOpenAiPuzzleGenerator;
  final VoidCallback onStartAdminGame;
  final VoidCallback onManageUsers;
  final VoidCallback onManagePuzzles;
  final VoidCallback onManageMatches;
  final VoidCallback onManageTips;
  final VoidCallback onOpenAudit;

  const AdminScreen({
    super.key,
    required this.api,
    required this.onBack,
    required this.onOpenAiPuzzleGenerator,
    required this.onStartAdminGame,
    required this.onManageUsers,
    required this.onManagePuzzles,
    required this.onManageMatches,
    required this.onManageTips,
    required this.onOpenAudit,
  });

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Map<String, dynamic>? _stats;
  bool _statsLoading = true;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _statsLoading = true;
      _statsError = null;
    });
    try {
      final stats = await widget.api.adminStats();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _statsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stats = null;
        _statsLoading = false;
        _statsError = 'Statistik belum dapat dimuat.';
      });
    }
  }

  String _count(String field) {
    if (_statsLoading) return '...';
    if (_stats == null) return '-';
    return '${_stats![field] ?? 0}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(title: 'Panel Admin', onBack: widget.onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      label: 'Pengguna',
                      value: _count('total_users'),
                      icon: _MetricIcon(
                        icon: Icons.people_alt_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricCard(
                      label: 'Pertandingan',
                      value: _count('total_matches'),
                      icon: _MetricIcon(
                        icon: Icons.sports_esports_rounded,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      label: 'Puzzle',
                      value: _count('total_puzzles'),
                      icon: _MetricIcon(
                        icon: Icons.extension_rounded,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricCard(
                      label: 'Tips',
                      value: _count('total_tips'),
                      icon: _MetricIcon(
                        icon: Icons.lightbulb_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (_statsError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _statsError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _loadStats,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Muat ulang'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'Kelola ChessWar',
                  style: TextStyle(
                    color: AppColors.inkDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _AdminMenuItem(
                title: 'Mode Admin: Permainan',
                icon: Icons.sports_esports_rounded,
                accent: AppColors.ink,
                onTap: widget.onStartAdminGame,
              ),
              const SizedBox(height: 10),

              // Menu list items
              _AdminMenuItem(
                title: 'Data Pengguna',
                icon: Icons.people_alt_rounded,
                accent: AppColors.coral,
                onTap: widget.onManageUsers,
              ),
              const SizedBox(height: 10),
              _AdminMenuItem(
                title: 'Data Pertandingan',
                icon: Icons.query_stats_rounded,
                accent: AppColors.goldDark,
                onTap: widget.onManageMatches,
              ),
              const SizedBox(height: 10),
              _AdminMenuItem(
                title: 'Manajemen Puzzle',
                icon: Icons.extension_rounded,
                accent: const Color(0xFF58786A),
                onTap: widget.onManagePuzzles,
              ),
              const SizedBox(height: 10),
              _AdminMenuItem(
                title: 'AI Puzzle Generator',
                icon: Icons.auto_awesome_rounded,
                accent: AppColors.coral,
                onTap: widget.onOpenAiPuzzleGenerator,
              ),
              const SizedBox(height: 10),
              _AdminMenuItem(
                title: 'Manajemen Tips Catur',
                icon: Icons.lightbulb_rounded,
                accent: AppColors.goldDark,
                onTap: widget.onManageTips,
              ),
              const SizedBox(height: 10),
              _AdminMenuItem(
                title: 'Audit Log Aktivitas',
                icon: Icons.fact_check_rounded,
                accent: const Color(0xFF58786A),
                onTap: widget.onOpenAudit,
              ),

              const SizedBox(height: 20),
              const Text(
                'Menu tampil sesuai hak akses (RBAC); endpoint /admin memverifikasi peran di server.',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.muted,
                  height: 1.4,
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

class _AdminMenuItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _AdminMenuItem({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.line, width: 1.1),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkDark,
                ),
              ),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                color: AppColors.cardBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _MetricIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 27,
    height: 27,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(icon, size: 15, color: color),
  );
}

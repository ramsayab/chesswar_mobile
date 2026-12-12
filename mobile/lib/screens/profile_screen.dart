import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final AppUser? user;
  final VoidCallback onOpenLogin;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenAdmin;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.onOpenLogin,
    required this.onOpenStats,
    required this.onOpenAdmin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppHeader(title: 'Profil'),
      Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: AppColors.inkDark,
                    borderRadius: BorderRadius.circular(34),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 56,
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  user?.fullName ?? 'Main sebagai tamu',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.4,
                    color: AppColors.inkDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user == null
                      ? 'Masuk untuk menyimpan pertandingan dan melihat progres permainanmu.'
                      : '@${user!.username}  ·  Level ${user!.level}  ·  Total XP: ${user!.totalXp}\n${user!.email}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 22),
                if (user == null)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onOpenLogin,
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: const Text(
                        'MASUK / DAFTAR',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('KELUAR'),
                    ),
                  ),
                if (user != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onOpenStats,
                      icon: const Icon(Icons.query_stats_rounded, size: 18),
                      label: const Text('STATISTIK & RIWAYAT'),
                    ),
                  ),
                ],
                if (user?.isAdmin ?? false) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onOpenAdmin,
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 18,
                      ),
                      label: const Text('PANEL ADMIN'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

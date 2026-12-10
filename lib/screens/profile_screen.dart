import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onOpenLogin;

  const ProfileScreen({super.key, required this.onOpenLogin});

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
                      decoration: BoxDecoration(color: AppColors.inkDark, borderRadius: BorderRadius.circular(34)),
                      child: const Icon(Icons.person_outline_rounded, size: 56, color: AppColors.lime),
                    ),
                    const SizedBox(height: 22),
                    const Text('Main sebagai tamu', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.4, color: AppColors.inkDark)),
                    const SizedBox(height: 8),
                    const Text('Masuk untuk menghubungkan akun dan melihat profil serta progres permainanmu.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.muted)),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onOpenLogin,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('MASUK / DAFTAR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .8)),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: AppColors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}

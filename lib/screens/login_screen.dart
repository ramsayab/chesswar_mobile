import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatelessWidget {
  final VoidCallback onGoToRegister;

  const LoginScreen({super.key, required this.onGoToRegister});

  void _showNotConnected(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Login belum terhubung ke layanan akun.')),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const AppHeader(title: 'Masuk'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.inkDark, borderRadius: BorderRadius.circular(22)),
                  child: const Row(children: [Icon(Icons.grid_4x4_rounded, color: AppColors.lime, size: 30), SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Kembali ke papan', style: TextStyle(color: AppColors.white, fontSize: 18, fontWeight: FontWeight.w800)), SizedBox(height: 4), Text('Masuk ke akun ChessWar kamu.', style: TextStyle(color: Color(0xFFD2D8C9), fontSize: 12))]))]),
                ),
                const SizedBox(height: 22),
                const FormLabel(text: 'EMAIL'),
                const InputBox(placeholder: 'nama@email.com'),
                const FormLabel(text: 'KATA SANDI'),
                const InputBox(placeholder: 'Masukkan kata sandi', obscureText: true),
                const SizedBox(height: 20),
                PrimaryButton(label: 'MASUK', onPressed: () => _showNotConnected(context)),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(13)),
                  child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline_rounded, color: AppColors.goldDark, size: 18), SizedBox(width: 9), Expanded(child: Text('Layanan akun belum dihubungkan. Form ini belum mengirim atau memverifikasi data.', style: TextStyle(fontSize: 11, height: 1.4, color: AppColors.inkDark)))]),
                ),
                const SizedBox(height: 16),
                Center(child: TextButton(onPressed: onGoToRegister, child: const Text('Belum punya akun? Daftar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkDark)))),
              ],
            ),
          ),
        ],
      );
}

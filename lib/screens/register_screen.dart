import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class RegisterScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onGoToLogin;

  const RegisterScreen({super.key, required this.onBack, required this.onGoToLogin});

  void _showNotConnected(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pendaftaran belum terhubung ke layanan akun.')),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          AppHeader(title: 'Buat akun', onBack: onBack),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 5, 22, 24),
              children: [
                const FormLabel(text: 'NAMA'),
                const InputBox(placeholder: 'Nama lengkap'),
                const FormLabel(text: 'NAMA PENGGUNA'),
                const InputBox(placeholder: 'Nama pengguna'),
                const FormLabel(text: 'EMAIL'),
                const InputBox(placeholder: 'nama@email.com'),
                const FormLabel(text: 'KATA SANDI'),
                const InputBox(placeholder: 'Minimal 8 karakter', obscureText: true),
                const FormLabel(text: 'KONFIRMASI KATA SANDI'),
                const InputBox(placeholder: 'Ulangi kata sandi', obscureText: true),
                const SizedBox(height: 20),
                PrimaryButton(label: 'BUAT AKUN', onPressed: () => _showNotConnected(context)),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(13)),
                  child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline_rounded, color: AppColors.goldDark, size: 18), SizedBox(width: 9), Expanded(child: Text('Pendaftaran belum terhubung ke layanan akun. Data yang diisi tidak dikirim atau disimpan.', style: TextStyle(fontSize: 11, height: 1.4, color: AppColors.inkDark)))]),
                ),
                const SizedBox(height: 12),
                Center(child: TextButton(onPressed: onGoToLogin, child: const Text('Sudah punya akun? Masuk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkDark)))),
              ],
            ),
          ),
        ],
      );
}

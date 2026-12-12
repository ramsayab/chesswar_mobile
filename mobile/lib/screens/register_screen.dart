import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onGoToLogin;
  final ValueChanged<AppUser> onAuthenticated;
  final AuthService authService;

  const RegisterScreen({
    super.key,
    required this.onBack,
    required this.onGoToLogin,
    required this.onAuthenticated,
    required this.authService,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String _fullName = '';
  String _username = '';
  String _email = '';
  String _password = '';
  String _confirmation = '';
  bool _loading = false;

  Future<void> _register() async {
    if (_fullName.trim().length < 2 ||
        _username.trim().length < 3 ||
        !_email.contains('@')) {
      _showMessage('Lengkapi nama, nama pengguna, dan email dengan benar.');
      return;
    }
    if (_password.length < 8) {
      _showMessage('Kata sandi minimal 8 karakter.');
      return;
    }
    if (_password != _confirmation) {
      _showMessage('Konfirmasi kata sandi tidak sama.');
      return;
    }

    setState(() => _loading = true);
    try {
      final user = await widget.authService.register(
        fullName: _fullName.trim(),
        username: _username.trim(),
        email: _email.trim(),
        password: _password,
      );
      if (mounted) widget.onAuthenticated(user);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage(
        'Tidak dapat terhubung ke server. Periksa alamat API dan koneksi.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _registerWithGoogle() async {
    setState(() => _loading = true);
    try {
      final user = await widget.authService.signInWithGoogle();
      if (mounted) widget.onAuthenticated(user);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Daftar dengan Google gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppHeader(title: 'Buat akun', onBack: widget.onBack),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 5, 22, 24),
          children: [
            const FormLabel(text: 'NAMA'),
            InputBox(
              initialValue: _fullName,
              placeholder: 'Nama lengkap',
              onChanged: (value) => _fullName = value,
            ),
            const FormLabel(text: 'NAMA PENGGUNA'),
            InputBox(
              initialValue: _username,
              placeholder: '3–32 karakter, huruf/angka/_',
              onChanged: (value) => _username = value,
            ),
            const FormLabel(text: 'EMAIL'),
            InputBox(
              initialValue: _email,
              placeholder: 'nama@email.com',
              onChanged: (value) => _email = value,
            ),
            const FormLabel(text: 'KATA SANDI'),
            InputBox(
              initialValue: _password,
              placeholder: 'Minimal 8 karakter',
              obscureText: true,
              onChanged: (value) => _password = value,
            ),
            const FormLabel(text: 'KONFIRMASI KATA SANDI'),
            InputBox(
              initialValue: _confirmation,
              placeholder: 'Ulangi kata sandi',
              obscureText: true,
              onChanged: (value) => _confirmation = value,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _loading ? 'MEMBUAT AKUN...' : 'BUAT AKUN',
              onPressed: _loading ? () {} : _register,
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(color: AppColors.coral),
            ],
            const SizedBox(height: 14),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('atau', style: TextStyle(color: AppColors.muted)),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            GoogleAuthButton(
              label: 'DAFTAR DENGAN GOOGLE',
              onPressed: _loading ? null : _registerWithGoogle,
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _loading ? null : widget.onGoToLogin,
                child: const Text(
                  'Sudah punya akun? Masuk',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

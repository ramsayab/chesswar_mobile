import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onGoToRegister;
  final ValueChanged<AppUser> onAuthenticated;
  final AuthService authService;

  const LoginScreen({
    super.key,
    required this.onGoToRegister,
    required this.onAuthenticated,
    required this.authService,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _identifier = '';
  String _password = '';
  bool _loading = false;

  Future<void> _login() async {
    if (_identifier.trim().isEmpty || _password.isEmpty) {
      _showMessage('Masukkan email/nama pengguna dan kata sandi.');
      return;
    }
    setState(() => _loading = true);
    try {
      final user = await widget.authService.login(
        identifier: _identifier.trim(),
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

  Future<void> _loginWithGoogle() async {
    setState(() => _loading = true);
    try {
      final user = await widget.authService.signInWithGoogle();
      if (mounted) widget.onAuthenticated(user);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Login Google gagal. Silakan coba lagi.');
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
      const AppHeader(title: 'Masuk'),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.inkDark,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Row(
                children: [
                  Icon(Icons.grid_4x4_rounded, color: AppColors.lime, size: 30),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kembali ke papan',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Masuk ke akun ChessWar kamu.',
                          style: TextStyle(
                            color: Color(0xFFD2D8C9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const FormLabel(text: 'EMAIL ATAU NAMA PENGGUNA'),
            InputBox(
              initialValue: _identifier,
              placeholder: 'nama@email.com atau username',
              onChanged: (value) => _identifier = value,
            ),
            const FormLabel(text: 'KATA SANDI'),
            InputBox(
              initialValue: _password,
              placeholder: 'Masukkan kata sandi',
              obscureText: true,
              onChanged: (value) => _password = value,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _loading ? 'MEMERIKSA...' : 'MASUK',
              onPressed: _loading ? () {} : _login,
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
              label: 'LANJUTKAN DENGAN GOOGLE',
              onPressed: _loading ? null : _loginWithGoogle,
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: _loading ? null : widget.onGoToRegister,
                child: const Text(
                  'Belum punya akun? Daftar',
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

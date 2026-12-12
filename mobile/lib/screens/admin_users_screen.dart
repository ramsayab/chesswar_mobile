import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminUsersScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;

  const AdminUsersScreen({super.key, required this.api, required this.onBack});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _users = [];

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
      final users = await widget.api.adminUsers();
      if (mounted)
        setState(() {
          _users = users;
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

  Future<void> _editUser([Map<String, dynamic>? user]) async {
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _AdminUserDialog(user: user),
    );
    if (payload == null) return;
    try {
      if (user == null) {
        await widget.api.createAdminUser(payload);
      } else {
        await widget.api.updateAdminUser(user['id'] as String, payload);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(Map<String, dynamic> user) async {
    final yes = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Hapus pengguna?'),
            content: Text('Akun ${user['username']} dan datanya akan dihapus.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
    if (yes != true) return;
    try {
      await widget.api.deleteAdminUser(user['id'] as String);
      await _load();
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppHeader(title: 'Data Pengguna', onBack: widget.onBack),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _editUser(),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Tambah pengguna'),
          ),
        ),
      ),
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
                : _users.isEmpty
                ? const Center(child: Text('Belum ada pengguna.'))
                : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _users.length,
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      return Card(
                        color: AppColors.cardBg,
                        child: ListTile(
                          title: Text(
                            user['full_name'] as String? ??
                                user['username'] as String,
                          ),
                          subtitle: Text(
                            '@${user['username']} · ${user['email']}\n${user['role']} · ${user['total_xp']} XP',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected:
                                (value) =>
                                    value == 'edit'
                                        ? _editUser(user)
                                        : _delete(user),
                            itemBuilder:
                                (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Ubah'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Hapus'),
                                  ),
                                ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      ),
    ],
  );
}

class _AdminUserDialog extends StatefulWidget {
  final Map<String, dynamic>? user;

  const _AdminUserDialog({this.user});

  @override
  State<_AdminUserDialog> createState() => _AdminUserDialogState();
}

class _AdminUserDialogState extends State<_AdminUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _xp;
  late String _role;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _name = TextEditingController(text: user?['full_name'] as String? ?? '');
    _username = TextEditingController(text: user?['username'] as String? ?? '');
    _email = TextEditingController(text: user?['email'] as String? ?? '');
    _password = TextEditingController();
    _xp = TextEditingController(text: '${user?['total_xp'] ?? 0}');
    _role = (user?['role'] as String? ?? 'user') == 'admin' ? 'admin' : 'user';
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _xp.dispose();
    super.dispose();
  }

  TextFormField _textField(
    TextEditingController controller,
    String label, {
    bool obscure = false,
    bool required = true,
    bool numeric = false,
  }) => TextFormField(
    controller: controller,
    obscureText: obscure,
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'Wajib diisi';
      if (numeric && text.isNotEmpty) {
        final amount = int.tryParse(text);
        if (amount == null || amount < 0)
          return 'Masukkan XP berupa angka 0 atau lebih';
      }
      return null;
    },
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'full_name': _name.text.trim(),
      'username': _username.text.trim(),
      'email': _email.text.trim(),
      'role': _role,
      'total_xp': int.parse(_xp.text.trim()),
      if (widget.user == null || _password.text.isNotEmpty)
        'password': _password.text,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.user == null ? 'Tambah pengguna' : 'Ubah pengguna'),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _textField(_name, 'Nama lengkap'),
            _textField(_username, 'Username'),
            _textField(_email, 'Email'),
            _textField(
              _password,
              widget.user == null
                  ? 'Password (min. 8)'
                  : 'Password baru (opsional)',
              obscure: true,
              required: widget.user == null,
            ),
            _textField(_xp, 'Total XP', numeric: true),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Peran'),
              items: const [
                DropdownMenuItem(value: 'user', child: Text('User')),
                DropdownMenuItem(value: 'admin', child: Text('Admin')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _role = value);
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _save, child: const Text('Simpan')),
    ],
  );
}

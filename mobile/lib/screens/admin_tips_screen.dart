import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminTipsScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;

  const AdminTipsScreen({super.key, required this.api, required this.onBack});

  @override
  State<AdminTipsScreen> createState() => _AdminTipsScreenState();
}

class _AdminTipsScreenState extends State<AdminTipsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tips = [];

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
      final list = await widget.api.tips();
      if (mounted)
        setState(() {
          _tips = list;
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

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final value = await showDialog<Map<String, String>>(
      context: context,
      builder:
          (context) => _TipEditDialog(
            initialTip: item?['tip'] as String? ?? '',
            initialAuthor: item?['author'] as String? ?? 'ChessWar',
            isEditing: item != null,
          ),
    );
    if (value == null) return;
    try {
      if (item == null) {
        await widget.api.createTip(value);
      } else {
        await widget.api.updateTip(item['id'] as int, value);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Hapus tips?'),
            content: const Text('Tips ini akan dihapus.'),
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
      await widget.api.deleteTip(item['id'] as int);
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
      AppHeader(title: 'Manajemen Tips Catur', onBack: widget.onBack),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _edit(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah tips'),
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
                : _tips.isEmpty
                ? const Center(child: Text('Belum ada tips.'))
                : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _tips.length,
                    itemBuilder: (context, index) {
                      final item = _tips[index];
                      return Card(
                        color: AppColors.cardBg,
                        child: ListTile(
                          title: Text(
                            item['tip'] as String,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(item['author'] as String),
                          trailing: PopupMenuButton<String>(
                            onSelected:
                                (v) =>
                                    v == 'edit' ? _edit(item) : _delete(item),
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

class _TipEditDialog extends StatefulWidget {
  final String initialTip;
  final String initialAuthor;
  final bool isEditing;

  const _TipEditDialog({
    required this.initialTip,
    required this.initialAuthor,
    required this.isEditing,
  });

  @override
  State<_TipEditDialog> createState() => _TipEditDialogState();
}

class _TipEditDialogState extends State<_TipEditDialog> {
  late final TextEditingController _tip = TextEditingController(
    text: widget.initialTip,
  );
  late final TextEditingController _author = TextEditingController(
    text: widget.initialAuthor,
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _tip.dispose();
    _author.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.isEditing ? 'Ubah tips' : 'Tambah tips'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _tip,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Isi tips'),
            validator:
                (value) =>
                    value == null || value.trim().length < 5
                        ? 'Minimal 5 karakter'
                        : null,
          ),
          TextFormField(
            controller: _author,
            decoration: const InputDecoration(labelText: 'Penulis'),
            validator:
                (value) =>
                    value == null || value.trim().length < 2
                        ? 'Minimal 2 karakter'
                        : null,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(context, {
            'tip': _tip.text.trim(),
            'author': _author.text.trim(),
          });
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}

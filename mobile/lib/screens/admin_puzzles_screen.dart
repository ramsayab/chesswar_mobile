import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminPuzzlesScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;

  const AdminPuzzlesScreen({
    super.key,
    required this.api,
    required this.onBack,
  });

  @override
  State<AdminPuzzlesScreen> createState() => _AdminPuzzlesScreenState();
}

class _AdminPuzzlesScreenState extends State<AdminPuzzlesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _puzzles = [];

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
      final list = await widget.api.adminPuzzles();
      if (mounted)
        setState(() {
          _puzzles = list;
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

  Future<void> _edit([Map<String, dynamic>? puzzle]) async {
    final name = TextEditingController(text: puzzle?['name'] as String? ?? '');
    final label = TextEditingController(
      text: puzzle?['diff_label'] as String? ?? 'Mate dalam 1',
    );
    final fen = TextEditingController(
      text: puzzle?['fen'] as String? ?? '7k/8/5KQ1/8/8/8/8/8 w - - 0 1',
    );
    final desc = TextEditingController(
      text: puzzle?['description'] as String? ?? '',
    );
    final solution = TextEditingController(
      text: ((puzzle?['solution'] as List?)?.cast<String>() ?? ['g6g7']).join(
        ' ',
      ),
    );
    final limit = TextEditingController(text: '${puzzle?['moves_limit'] ?? 1}');
    var difficulty = puzzle?['difficulty'] as String? ?? 'easy';
    var side = puzzle?['side_to_move'] as String? ?? 'white';
    final form = GlobalKey<FormState>();
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialog) => AlertDialog(
                  title: Text(
                    puzzle == null ? 'Tambah puzzle manual' : 'Ubah puzzle',
                  ),
                  content: Form(
                    key: form,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _input(name, 'Nama'),
                          _input(label, 'Label kesulitan'),
                          _input(fen, 'FEN'),
                          _input(desc, 'Panduan', maxLines: 3),
                          _input(solution, 'Solusi UCI, pisahkan spasi'),
                          _input(limit, 'Batas langkah', numeric: true),
                          DropdownButtonFormField<String>(
                            value: difficulty,
                            decoration: const InputDecoration(
                              labelText: 'Kesulitan',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'easy',
                                child: Text('Easy'),
                              ),
                              DropdownMenuItem(
                                value: 'medium',
                                child: Text('Medium'),
                              ),
                              DropdownMenuItem(
                                value: 'hard',
                                child: Text('Hard'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialog(() => difficulty = v);
                            },
                          ),
                          DropdownButtonFormField<String>(
                            value: side,
                            decoration: const InputDecoration(
                              labelText: 'Giliran',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'white',
                                child: Text('Putih'),
                              ),
                              DropdownMenuItem(
                                value: 'black',
                                child: Text('Hitam'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialog(() => side = v);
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
                    FilledButton(
                      onPressed: () {
                        if (!form.currentState!.validate()) return;
                        Navigator.pop(context, {
                          'name': name.text.trim(),
                          'difficulty': difficulty,
                          'diff_label': label.text.trim(),
                          'fen': fen.text.trim(),
                          'description': desc.text.trim(),
                          'side_to_move': side,
                          'solution': solution.text.trim().split(
                            RegExp(r'\s+'),
                          ),
                          'moves_limit': int.tryParse(limit.text) ?? 1,
                          'source': 'manual',
                        });
                      },
                      child: const Text('Simpan'),
                    ),
                  ],
                ),
          ),
    );
    name.dispose();
    label.dispose();
    fen.dispose();
    desc.dispose();
    solution.dispose();
    limit.dispose();
    if (data == null) return;
    try {
      if (puzzle == null) {
        await widget.api.createPuzzle(data);
      } else {
        await widget.api.updatePuzzle(puzzle['id'] as String, data);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  TextFormField _input(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    bool numeric = false,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(labelText: label),
    validator:
        (value) => value == null || value.trim().isEmpty ? 'Wajib diisi' : null,
  );

  Future<void> _delete(Map<String, dynamic> puzzle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Hapus puzzle?'),
            content: Text('Puzzle “${puzzle['name']}” akan dihapus.'),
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
    if (confirmed != true) return;
    try {
      await widget.api.deletePuzzle(puzzle['id'] as String);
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
      AppHeader(title: 'Manajemen Puzzle', onBack: widget.onBack),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _edit(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah puzzle manual'),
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
                : _puzzles.isEmpty
                ? const Center(child: Text('Belum ada puzzle.'))
                : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _puzzles.length,
                    itemBuilder: (context, index) {
                      final puzzle = _puzzles[index];
                      return Card(
                        color: AppColors.cardBg,
                        child: ListTile(
                          title: Text(puzzle['name'] as String),
                          subtitle: Text(
                            '${puzzle['difficulty']} · ${puzzle['diff_label']} · ${puzzle['source']}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected:
                                (v) =>
                                    v == 'edit'
                                        ? _edit(puzzle)
                                        : _delete(puzzle),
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

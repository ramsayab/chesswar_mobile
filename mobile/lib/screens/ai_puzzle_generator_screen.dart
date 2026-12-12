import 'dart:async';

import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chess_widgets.dart';

class AiPuzzleGeneratorScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ChessWarApi api;

  const AiPuzzleGeneratorScreen({
    super.key,
    required this.onBack,
    required this.api,
  });

  @override
  State<AiPuzzleGeneratorScreen> createState() =>
      _AiPuzzleGeneratorScreenState();
}

class _AiPuzzleGeneratorScreenState extends State<AiPuzzleGeneratorScreen> {
  String difficulty = 'Medium';
  int stepLimit = 2;
  bool isGenerating = false;
  bool showPreview = false;
  bool _saving = false;
  String _sideToMove = 'white';
  bool _generatedByAi = false;
  String? _generationError;
  final _nameController = TextEditingController(text: 'Puzzle baru');
  final _diffLabelController = TextEditingController(text: 'Mate dalam 2');
  final _fenController = TextEditingController(
    text: 'r5k1/5ppp/8/8/8/8/7P/3Q2K1 w - - 0 1',
  );
  final _solutionController = TextEditingController(text: 'd1d8');
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _diffLabelController.dispose();
    _fenController.dispose();
    _solutionController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _generatePuzzle() async {
    setState(() {
      isGenerating = true;
      showPreview = false;
      _generationError = null;
      _generatedByAi = false;
    });
    try {
      final result = await widget.api.generatePuzzle(
        difficulty: difficulty.toLowerCase(),
        movesLimit: stepLimit,
      );
      if (!mounted) return;
      setState(() {
        _nameController.text = result['name'] as String;
        _diffLabelController.text = result['diff_label'] as String;
        _fenController.text = result['fen'] as String;
        _solutionController.text = (result['solution'] as List).join(' ');
        _descriptionController.text = result['description'] as String? ?? '';
        _sideToMove = result['side_to_move'] as String? ?? 'white';
        difficulty = switch (result['difficulty'] as String) {
          'easy' => 'Easy',
          'hard' => 'Hard',
          _ => 'Medium',
        };
        stepLimit = result['moves_limit'] as int;
        _generatedByAi = true;
        showPreview = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Puzzle Gemini berhasil dibuat. Tinjau sebelum menyimpan.',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _generationError = error.message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on TimeoutException {
      const message =
          'Permintaan terlalu lama. Tunggu sebentar lalu coba generate lagi.';
      if (mounted) {
        setState(() => _generationError = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _generationError =
                  'Gemini gagal membuat puzzle. Periksa koneksi dan konfigurasi backend.',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Gemini gagal membuat puzzle. Periksa koneksi dan konfigurasi backend.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

  Future<void> _savePuzzle() async {
    final solution =
        _solutionController.text
            .trim()
            .split(RegExp(r'\s+'))
            .where((move) => move.isNotEmpty)
            .toList();
    setState(() => _saving = true);
    try {
      await widget.api.createPuzzle({
        'name': _nameController.text.trim(),
        'difficulty': difficulty.toLowerCase(),
        'diff_label': _diffLabelController.text.trim(),
        'fen': _fenController.text.trim(),
        'description':
            _descriptionController.text.trim().isEmpty
                ? 'Selesaikan puzzle dalam $stepLimit langkah.'
                : _descriptionController.text.trim(),
        'side_to_move': _sideToMove,
        'solution': solution,
        'moves_limit': stepLimit,
        'source': _generatedByAi ? 'ai' : 'manual',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Puzzle berhasil disimpan.')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Puzzle gagal disimpan ke server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<int, String> _piecesFromFen(String fen) {
    final pieces = <int, String>{};
    final rows = fen.split(' ').first.split('/');
    if (rows.length != 8) return pieces;
    for (var row = 0; row < 8; row++) {
      var file = 0;
      for (final char in rows[row].split('')) {
        final empty = int.tryParse(char);
        if (empty != null) {
          file += empty;
        } else if (file < 8) {
          pieces[(7 - row) * 8 + file] = char;
          file++;
        }
      }
    }
    return pieces;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(title: 'AI Puzzle Generator', onBack: widget.onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              const FormLabel(text: 'TINGKAT KESULITAN'),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: difficulty,
                    isExpanded: true,
                    items:
                        ['Easy', 'Medium', 'Hard']
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                    onChanged:
                        isGenerating
                            ? null
                            : (value) {
                              if (value != null) {
                                setState(() => difficulty = value);
                              }
                            },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const FormLabel(text: 'BATAS LANGKAH'),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$stepLimit',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed:
                              isGenerating || stepLimit <= 1
                                  ? null
                                  : () => setState(() => stepLimit--),
                          icon: const Icon(Icons.remove),
                        ),
                        IconButton(
                          onPressed:
                              isGenerating || stepLimit >= 4
                                  ? null
                                  : () => setState(() => stepLimit++),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: isGenerating ? 'MEMPROSES...' : 'AI GENERATE PUZZLE',
                onPressed: isGenerating ? null : _generatePuzzle,
              ),
              if (showPreview) ...[
                const SizedBox(height: 18),
                const FormLabel(text: 'NAMA PUZZLE'),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(hintText: 'Nama puzzle'),
                ),
                const FormLabel(text: 'LABEL KESULITAN'),
                TextField(
                  controller: _diffLabelController,
                  decoration: const InputDecoration(hintText: 'Mate dalam 2'),
                ),
                const FormLabel(text: 'POSISI FEN'),
                TextField(
                  controller: _fenController,
                  minLines: 1,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Posisi awal papan',
                  ),
                ),
                const FormLabel(text: 'SOLUSI UCI (PISAHKAN DENGAN SPASI)'),
                TextField(
                  controller: _solutionController,
                  decoration: const InputDecoration(hintText: 'd1d8 g8h8'),
                ),
                const FormLabel(text: 'PANDUAN PUZZLE'),
                TextField(
                  controller: _descriptionController,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Petunjuk untuk pemain',
                  ),
                ),
              ],
              if (_generationError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _generationError!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],

              const SizedBox(height: 18),
              // Preview Card
              if (showPreview)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HASIL (PRATINJAU)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: ChessBoardView(
                          size: 190,
                          pieces: _piecesFromFen(_fenController.text),
                        ),
                      ),
                      const SizedBox(height: 14),

                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: 'SIMPAN',
                              onPressed: _saving ? null : _savePuzzle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlineButton(
                              label: 'BUANG',
                              onPressed: () {
                                setState(() => showPreview = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Pratinjau dibuang'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 14),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}

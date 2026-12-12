import 'package:flutter/material.dart';

import '../services/chesswar_api.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AdminAuditScreen extends StatefulWidget {
  final ChessWarApi api;
  final VoidCallback onBack;

  const AdminAuditScreen({super.key, required this.api, required this.onBack});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _logs = [];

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
      final logs = await widget.api.auditLogs();
      if (mounted)
        setState(() {
          _logs = logs;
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

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppHeader(title: 'Audit Log Aktivitas', onBack: widget.onBack),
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
                : _logs.isEmpty
                ? const Center(
                  child: Text('Belum ada aktivitas admin yang tercatat.'),
                )
                : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final log = _logs[index];
                      final details = log['details'] as Map? ?? const {};
                      return Card(
                        color: AppColors.cardBg,
                        child: ListTile(
                          leading: const Icon(Icons.history_rounded),
                          title: Text(
                            '${log['action']} · ${log['target_type']}',
                          ),
                          subtitle: Text(
                            '${log['actor_username'] ?? 'Admin dihapus'} · ${log['created_at']}\n${details.entries.map((e) => '${e.key}: ${e.value}').join(' · ')}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
      ),
    ],
  );
}

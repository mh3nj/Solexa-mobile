import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';

class ExtensionsScreen extends StatelessWidget {
  const ExtensionsScreen({super.key, required this.store});

  final SolexaStore store;

  Future<void> _handleToggle(BuildContext context, ExtensionItem ext) async {
    if (!ext.enabled && ext.sensitivePermissions) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: store.activeTheme.panel,
          title: Text('Approve Elevated Permissions',
              style: TextStyle(color: store.activeTheme.ink, fontSize: 16)),
          content: Text(
            '"${ext.name}" requests sensitive permissions:\n• ${ext.permissions.join("\n• ")}',
            style: TextStyle(color: store.activeTheme.muted, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: store.activeTheme.accent,
                foregroundColor: store.activeTheme.onAccent,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Approve & Enable'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    store.toggleExtension(ext.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    if (store.extensions.isEmpty) {
      return Center(
        child: Text('No extensions installed.', style: TextStyle(color: theme.muted)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: store.extensions.length,
      itemBuilder: (_, idx) {
        final ext = store.extensions[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ext.name,
                            style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                        Text(
                          '${ext.kind.name} · v${ext.version}${ext.updateAvailable != null ? " (update ${ext.updateAvailable})" : ""}',
                          style: TextStyle(color: theme.muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: ext.enabled,
                    activeThumbColor: theme.ok,
                    onChanged: (_) => _handleToggle(context, ext),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(ext.description, style: TextStyle(color: theme.muted, fontSize: 12)),
              const SizedBox(height: 8),
              Text(
                'Permissions: ${ext.permissions.join(", ")}',
                style: TextStyle(
                  color: ext.sensitivePermissions ? theme.danger : theme.muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ResearchersScreen extends StatelessWidget {
  const ResearchersScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Researchers'),
      ),
      body: store.researchers.isEmpty
          ? Center(
              child: Text('No researchers configured.', style: TextStyle(color: theme.muted)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: store.researchers.length,
              itemBuilder: (_, idx) {
          final r = store.researchers[idx];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(r.name,
                        style: TextStyle(color: theme.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${r.status.toUpperCase()} · v${r.version}',
                        style: TextStyle(color: theme.ok, fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(r.description, style: TextStyle(color: theme.muted, fontSize: 13)),
                const SizedBox(height: 8),
                Text(
                  'Capabilities: ${r.capabilities.join(" · ")} · ${r.memoryMb} MB',
                  style: TextStyle(color: theme.accent, fontSize: 11),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

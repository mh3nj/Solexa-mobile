import 'package:flutter/material.dart';
import '../l10n/solexa_l10n.dart';
import '../state/ai_providers.dart';
import '../state/solexa_store.dart';

String _presetName(SolexaL10n l10n, AiProviderPreset preset) {
  final key = 'ai.preset.${preset.id}.name';
  return SolexaL10n.hasKey(l10n.language, key) ? l10n.t(key) : preset.name;
}

String _presetNotes(SolexaL10n l10n, AiProviderPreset preset) {
  final key = 'ai.preset.${preset.id}.notes';
  return SolexaL10n.hasKey(l10n.language, key) ? l10n.t(key) : preset.notes;
}

class AiProvidersScreen extends StatelessWidget {
  const AiProvidersScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);

    Widget section(String title, List<AiProviderPreset> presets) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8, left: 4),
            child: Text(
              title,
              style: TextStyle(
                color: theme.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          ...presets.map((preset) {
            AiProviderConfig? existing;
            for (final p in store.aiProviders) {
              if (p.presetId == preset.id) existing = p;
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: theme.panel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: existing?.enabled == true ? theme.accent : theme.line,
                ),
              ),
              child: ListTile(
                leading: Icon(
                  preset.group == 'local' ? Icons.computer : Icons.cloud_outlined,
                  color: theme.accent,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        _presetName(l10n, preset),
                        style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (existing != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (existing.enabled ? theme.ok : theme.muted).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          existing.enabled ? l10n.t('ai.enabled') : l10n.t('ai.disabled'),
                          style: TextStyle(
                            color: existing.enabled ? theme.ok : theme.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  _presetNotes(l10n, preset),
                  style: TextStyle(color: theme.muted, fontSize: 11),
                ),
                trailing: Icon(
                  existing == null ? Icons.add_circle_outline : Icons.tune,
                  color: theme.accent,
                ),
                onTap: () => _openEditor(context, preset, existing),
              ),
            );
          }),
        ],
      );
    }

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: Text(l10n.t('ai.tab'), style: TextStyle(color: theme.ink)),
      ),
      body: Directionality(
        textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('ai.subtitle'),
                  style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(l10n.t('ai.optionalNote'), style: TextStyle(color: theme.muted, fontSize: 11)),
                const SizedBox(height: 4),
                Text(l10n.t('ai.keyNote'), style: TextStyle(color: theme.muted, fontSize: 11)),
              ],
            ),
          ),
          section(
            l10n.t('ai.local'),
            aiProviderCatalog.where((p) => p.group == 'local').toList(),
          ),
          section(
            l10n.t('ai.online'),
            aiProviderCatalog.where((p) => p.group == 'online').toList(),
          ),
        ],
      ),
      ),
    );
  }

  void _openEditor(BuildContext context, AiProviderPreset preset, AiProviderConfig? existing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: store.activeTheme.panel,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _ProviderEditor(store: store, preset: preset, existing: existing),
      ),
    );
  }
}

class _ProviderEditor extends StatefulWidget {
  const _ProviderEditor({required this.store, required this.preset, this.existing});

  final SolexaStore store;
  final AiProviderPreset preset;
  final AiProviderConfig? existing;

  @override
  State<_ProviderEditor> createState() => _ProviderEditorState();
}

class _ProviderEditorState extends State<_ProviderEditor> {
  late final TextEditingController _endpoint;
  late final TextEditingController _model;
  late final TextEditingController _key;
  late final TextEditingController _prompt;
  late bool _enabled;

  String? _probeMessage;
  bool _probeOk = false;
  bool _probing = false;
  String? _response;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final config = widget.existing ?? createAiProviderConfig(widget.preset.id);
    _endpoint = TextEditingController(text: config.endpoint);
    _model = TextEditingController(text: config.model);
    _key = TextEditingController(text: config.apiKey);
    _prompt = TextEditingController();
    _enabled = widget.existing?.enabled ?? true;
  }

  @override
  void dispose() {
    _endpoint.dispose();
    _model.dispose();
    _key.dispose();
    _prompt.dispose();
    super.dispose();
  }

  AiProviderConfig _current() {
    final base = widget.existing ?? createAiProviderConfig(widget.preset.id);
    final config = base.copy();
    config.endpoint = _endpoint.text.trim();
    config.model = _model.text.trim();
    config.apiKey = _key.text.trim();
    config.enabled = _enabled;
    return config;
  }

  Future<void> _save() async {
    await widget.store.saveAiProvider(_current());
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    await widget.store.deleteAiProvider(widget.preset.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _testConnection() async {
    setState(() {
      _probing = true;
      _probeMessage = null;
    });
    final config = _current();
    await widget.store.saveAiProvider(config);
    final result = await widget.store.probeAiProvider(config);
    if (!mounted) return;
    final l10n = SolexaL10n(widget.store.language);
    setState(() {
      _probing = false;
      _probeOk = result.ok;
      if (result.ok) {
        _probeMessage = result.models.isEmpty
            ? l10n.t('ai.connectedNoList')
            : l10n.t('ai.connected', {
                'models': result.models.take(8).join(', '),
              });
      } else {
        _probeMessage = l10n.t('ai.failed', {'error': result.message});
      }
    });
  }

  Future<void> _sendPrompt() async {
    final prompt = _prompt.text.trim();
    if (prompt.isEmpty) return;
    setState(() {
      _sending = true;
      _response = null;
    });
    final config = _current();
    await widget.store.saveAiProvider(config);
    final result = await widget.store.runAiChat(config, prompt);
    if (!mounted) return;
    final l10n = SolexaL10n(widget.store.language);
    setState(() {
      _sending = false;
      _response = result.ok
          ? '${l10n.t('ai.response')}\n${result.text}'
          : l10n.t('ai.failed', {'error': result.error ?? ''});
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);
    final rtl = l10n.isRtl;

    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _presetName(l10n, widget.preset),
                      style: TextStyle(color: theme.ink, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: theme.muted),
                    tooltip: l10n.t('common.close'),
                  ),
                ],
              ),
              Text(_presetNotes(l10n, widget.preset), style: TextStyle(color: theme.muted, fontSize: 11)),
              const SizedBox(height: 12),
              TextField(
                controller: _endpoint,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: theme.ink, fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  labelText: l10n.t('ai.endpoint'),
                  labelStyle: TextStyle(color: theme.muted),
                  filled: true,
                  fillColor: theme.bg,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _model,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: theme.ink, fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  labelText: l10n.t('ai.model'),
                  labelStyle: TextStyle(color: theme.muted),
                  filled: true,
                  fillColor: theme.bg,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _key,
                textDirection: TextDirection.ltr,
                obscureText: true,
                style: TextStyle(color: theme.ink, fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  labelText: widget.preset.requiresKey
                      ? l10n.t('ai.apiKey')
                      : '${l10n.t('ai.apiKey')} (${l10n.t('common.optional')})',
                  labelStyle: TextStyle(color: theme.muted),
                  filled: true,
                  fillColor: theme.bg,
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _enabled,
                activeThumbColor: theme.accent,
                title: Text(
                  _enabled ? l10n.t('ai.enabled') : l10n.t('ai.disabled'),
                  style: TextStyle(color: theme.ink, fontSize: 12),
                ),
                onChanged: (v) => setState(() => _enabled = v),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    child: Text(l10n.t('ai.save')),
                  ),
                  OutlinedButton(
                    onPressed: _probing ? null : _testConnection,
                    child: Text(_probing ? l10n.t('ai.testing') : l10n.t('ai.test')),
                  ),
                  if (widget.existing != null)
                    OutlinedButton(
                      onPressed: _remove,
                      style: OutlinedButton.styleFrom(foregroundColor: theme.danger),
                      child: Text(l10n.t('ai.delete')),
                    ),
                ],
              ),
              if (_probeMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (_probeOk ? theme.ok : theme.danger).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _probeOk ? theme.ok : theme.danger),
                  ),
                  child: Text(
                    _probeMessage!,
                    style: TextStyle(color: _probeOk ? theme.ok : theme.danger, fontSize: 11),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _prompt,
                style: TextStyle(color: theme.ink, fontSize: 12),
                decoration: InputDecoration(
                  labelText: l10n.t('ai.promptLabel'),
                  labelStyle: TextStyle(color: theme.muted),
                  filled: true,
                  fillColor: theme.bg,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _sending ? null : _sendPrompt,
                child: Text(_sending ? l10n.t('ai.sending') : l10n.t('ai.send')),
              ),
              if (_response != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.line),
                  ),
                  child: SelectableText(
                    _response!,
                    style: TextStyle(color: theme.ink, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

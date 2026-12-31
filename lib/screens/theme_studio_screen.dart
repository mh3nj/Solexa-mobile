import 'dart:convert';
import 'package:flutter/material.dart';
import '../state/solexa_store.dart';
import '../theme/solexa_theme.dart';
import '../widgets/solexa_logo.dart';

class ThemeStudioScreen extends StatefulWidget {
  const ThemeStudioScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends State<ThemeStudioScreen> {
  String _search = '';
  ThemeKind? _kindFilter;
  SolexaTheme? _draft;
  bool _livePreview = false;

  void _startNew([SolexaTheme? base]) {
    final source = base ?? solexaGraphiteTheme;
    final next = source.copyWith(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: base != null ? '${base.name} Copy' : 'Custom Studio',
      builtin: false,
      source: 'Custom',
    );
    setState(() => _draft = next);
    if (_livePreview) widget.store.setPreviewTheme(next);
  }

  void _updateDraft(SolexaTheme next) {
    setState(() => _draft = next);
    if (_livePreview) widget.store.setPreviewTheme(next);
  }

  Future<void> _openImportDialog() async {
    final ctrl = TextEditingController();
    final imported = await showDialog<SolexaTheme>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.store.activeTheme.panel,
        title: Text('Import Theme JSON',
            style: TextStyle(color: widget.store.activeTheme.ink, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          maxLines: 7,
          style: TextStyle(color: widget.store.activeTheme.ink, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'Paste Solexa JSON or VS Code mh3nj-themes JSON...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final (theme, err) = parseThemeJson(ctrl.text);
              if (err != null || theme == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err ?? 'Invalid theme JSON')),
                );
                return;
              }
              Navigator.of(ctx).pop(theme);
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (imported != null) {
      widget.store.saveCustomTheme(imported, andApply: true);
      setState(() => _draft = imported);
    }
  }

  @override
  void dispose() {
    widget.store.setPreviewTheme(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.store.activeTheme;
    final themes = widget.store.allThemes.where((t) {
      if (_kindFilter != null && t.kind != _kindFilter) return false;
      final q = _search.trim().toLowerCase();
      if (q.isNotEmpty && !t.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    final current = _draft ?? active;
    final ratio = contrastRatio(current.inkHex, current.bgHex);

    return Scaffold(
      backgroundColor: active.bg,
      appBar: AppBar(
        backgroundColor: active.panel,
        title: const Text('Theme Studio'),
        actions: [
          IconButton(
            tooltip: 'Import JSON',
            onPressed: _openImportDialog,
            icon: const Icon(Icons.upload_file),
          ),
          IconButton(
            tooltip: 'New Theme',
            onPressed: () => _startNew(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Live Preview Card with reactive SolexaLogoHorizontal
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: current.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: current.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SolexaLogoHorizontal(theme: current, iconSize: 20),
                    const Spacer(),
                    Text(
                      'AA ${ratio.toStringAsFixed(1)}:1',
                      style: TextStyle(
                        color: ratio >= 4.5 ? current.ok : current.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: current.panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: current.line),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${current.name} (${current.kind.name})',
                          style: TextStyle(color: current.ink, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: current.accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('Apply', style: TextStyle(color: current.onAccent, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SwitchListTile(
            value: _livePreview,
            activeThumbColor: active.accent,
            title: Text('Preview across entire app', style: TextStyle(color: active.ink, fontSize: 13)),
            onChanged: (v) {
              setState(() => _livePreview = v);
              widget.store.setPreviewTheme(v ? current : null);
            },
          ),

          if (_draft != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: active.panel,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: active.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    initialValue: _draft!.name,
                    style: TextStyle(color: active.ink),
                    decoration: const InputDecoration(labelText: 'Custom Theme Name'),
                    onChanged: (v) => _updateDraft(_draft!.copyWith(name: v)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TokenEditChip(label: 'bg', hex: _draft!.bgHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(bgHex: h))),
                      _TokenEditChip(label: 'panel', hex: _draft!.panelHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(panelHex: h))),
                      _TokenEditChip(label: 'line', hex: _draft!.lineHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(lineHex: h))),
                      _TokenEditChip(label: 'ink', hex: _draft!.inkHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(inkHex: h))),
                      _TokenEditChip(label: 'muted', hex: _draft!.mutedHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(mutedHex: h))),
                      _TokenEditChip(label: 'accent', hex: _draft!.accentHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(accentHex: h))),
                      _TokenEditChip(label: 'ok', hex: _draft!.okHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(okHex: h))),
                      _TokenEditChip(label: 'danger', hex: _draft!.dangerHex, theme: active, onChanged: (h) => _updateDraft(_draft!.copyWith(dangerHex: h))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          widget.store.saveCustomTheme(_draft!, andApply: false);
                          setState(() => _draft = null);
                        },
                        child: const Text('Save'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: active.accent,
                            foregroundColor: active.onAccent,
                          ),
                          onPressed: () {
                            widget.store.saveCustomTheme(_draft!, andApply: true);
                            setState(() => _draft = null);
                          },
                          child: const Text('Save & Apply'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          widget.store.setPreviewTheme(null);
                          setState(() => _draft = null);
                        },
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          TextField(
            style: TextStyle(color: active.ink),
            decoration: InputDecoration(
              hintText: 'Filter 35 mh3nj-themes & custom themes...',
              hintStyle: TextStyle(color: active.muted),
              prefixIcon: Icon(Icons.search, color: active.muted),
              filled: true,
              fillColor: active.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _kindFilter == null,
                onSelected: (_) => setState(() => _kindFilter = null),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Dark'),
                selected: _kindFilter == ThemeKind.dark,
                onSelected: (_) => setState(() => _kindFilter = ThemeKind.dark),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Light'),
                selected: _kindFilter == ThemeKind.light,
                onSelected: (_) => setState(() => _kindFilter = ThemeKind.light),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ...themes.map((t) {
            final isActive = t.id == widget.store.persistedTheme.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: active.panel,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isActive ? active.accent : active.line),
              ),
              child: ListTile(
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SwatchDot(color: t.bg),
                    const SizedBox(width: 3),
                    _SwatchDot(color: t.accent),
                  ],
                ),
                title: Text(t.name, style: TextStyle(color: active.ink, fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text('${t.kind.name} · ${t.source}',
                    style: TextStyle(color: active.muted, fontSize: 11)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Duplicate / Edit',
                      onPressed: () => t.builtin ? _startNew(t) : _updateDraft(t),
                      icon: Icon(Icons.edit_outlined, size: 18, color: active.muted),
                    ),
                    if (!t.builtin)
                      IconButton(
                        tooltip: 'Delete custom theme',
                        onPressed: () => widget.store.deleteCustomTheme(t.id),
                        icon: Icon(Icons.delete_outline, size: 18, color: active.danger),
                      ),
                    TextButton(
                      onPressed: () => widget.store.applyTheme(t),
                      child: Text(isActive ? 'Active' : 'Apply',
                          style: TextStyle(color: isActive ? active.ok : active.accent)),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Text(
            'Export JSON (${current.name}): ${jsonEncode(current.toJson())}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: active.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  const _SwatchDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
    );
  }
}

class _TokenEditChip extends StatelessWidget {
  const _TokenEditChip({
    required this.label,
    required this.hex,
    required this.theme,
    required this.onChanged,
  });

  final String label;
  final String hex;
  final SolexaTheme theme;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 145,
      child: TextFormField(
        initialValue: hex,
        style: TextStyle(color: theme.ink, fontSize: 12),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme.muted, fontSize: 11),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(10),
            child: _SwatchDot(color: parseHexColor(hex)),
          ),
          isDense: true,
        ),
        onChanged: (v) {
          if (isValidHexColor(v)) onChanged(normalizeHex(v));
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/solexa_l10n.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';
import '../widgets/solexa_logo.dart';
import 'theme_studio_screen.dart';

class MobileSettingsScreen extends StatefulWidget {
  const MobileSettingsScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<MobileSettingsScreen> createState() => _MobileSettingsScreenState();
}

class _MobileSettingsScreenState extends State<MobileSettingsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final l10n = SolexaL10n(widget.store.language);
    final q = _search.trim().toLowerCase();

    final groups = [
      (
        'Appearance & Theme Studio',
        '35 mh3nj-themes + custom theme add, edit, preview, save & apply',
        Icons.palette_outlined,
        () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ThemeStudioScreen(store: widget.store)),
            ),
      ),
      (
        'General & Offline Storage',
        'Local-first caching: ${widget.store.offlineReportCaching ? "Enabled" : "Off"}',
        Icons.tune,
        () => widget.store.setOfflineReportCaching(!widget.store.offlineReportCaching),
      ),
      (
        'Network & Desktop Pairing',
        '${widget.store.connectionMode == ConnectionMode.connected ? "Connected" : "Standalone"} · ${widget.store.pairedDesktopName}',
        Icons.wifi,
        () => widget.store.setConnectionMode(
              widget.store.connectionMode == ConnectionMode.connected
                  ? ConnectionMode.standalone
                  : ConnectionMode.connected,
            ),
      ),
      (
        'Desktop Sync Bundle (solexa-sync-v1)',
        'Inspect signed offline bundle (${widget.store.investigations.length} investigations)',
        Icons.sync_alt,
        () {
          final rawSync = widget.store.exportSyncBundleJson();
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: theme.panel,
              title: Text('solexa-sync-v1 Bundle', style: TextStyle(color: theme.ink, fontSize: 15)),
              content: SingleChildScrollView(
                child: SelectableText(
                  rawSync,
                  style: TextStyle(color: theme.ink, fontSize: 10, fontFamily: 'monospace'),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
              ],
            ),
          );
        },
      ),
      (
        l10n.t('settings.language'),
        l10n.t('settings.languageCurrent', {'code': widget.store.language.toUpperCase()}),
        Icons.language,
        () {
          showDialog<void>(
            context: context,
            builder: (ctx) => Directionality(
              textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: AlertDialog(
              backgroundColor: theme.panel,
              title: Text(l10n.t('settings.language'), style: TextStyle(color: theme.ink, fontSize: 15)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: SolexaL10n.languages
                    .map((lang) => ListTile(
                          dense: true,
                          title: Text(
                            lang.$2,
                            style: TextStyle(
                              color: lang.$1 == widget.store.language ? theme.accent : theme.ink,
                            ),
                          ),
                          trailing: lang.$1 == widget.store.language
                              ? Icon(Icons.check, color: theme.accent)
                              : null,
                          onTap: () {
                            widget.store.setLanguage(lang.$1);
                            Navigator.of(ctx).pop();
                          },
                        ))
                    .toList(),
              ),
            ),
            ),
          );
        },
      ),
      (
        l10n.t('data.tab'),
        l10n.t('data.backupHint'),
        Icons.backup_outlined,
        () => _openBackupDialog(context, l10n),
      ),
      (
        'Accessibility',
        'High-contrast typography: ${widget.store.highContrastText ? "On" : "Standard"}',
        Icons.accessibility_new,
        () => widget.store.setHighContrastText(!widget.store.highContrastText),
      ),
      (
        'Notifications',
        'Investigation alerts: ${widget.store.notificationsEnabled ? "Enabled" : "Muted"}',
        Icons.notifications_outlined,
        () => widget.store.setNotificationsEnabled(!widget.store.notificationsEnabled),
      ),
      (
        'Speech & Audio Reader',
        'Voice: ${widget.store.speech.voice} · Speed ${widget.store.speech.speed}x',
        Icons.volume_up_outlined,
        widget.store.cycleSpeechSpeed,
      ),
      (
        'Models, Research & Policies',
        'Local weights, source rules, privacy, permissions & runtime',
        Icons.security,
        null,
      ),
    ].where((g) => q.isEmpty || g.$1.toLowerCase().contains(q) || g.$2.toLowerCase().contains(q)).toList();

    return Directionality(
      textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: Text(l10n.t('settings.title')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              hintText: l10n.t('settings.searchHint'),
              hintStyle: TextStyle(color: theme.muted),
              prefixIcon: Icon(Icons.search, color: theme.muted),
              filled: true,
              fillColor: theme.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 16),

          ...groups.map((item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: theme.panel,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.line),
                ),
                child: ListTile(
                  leading: Icon(item.$3, color: theme.accent),
                  title: Text(item.$1,
                      style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(item.$2, style: TextStyle(color: theme.muted, fontSize: 12)),
                  trailing: item.$4 != null ? Icon(Icons.chevron_right, color: theme.muted) : null,
                  onTap: item.$4,
                ),
              )),

          const SizedBox(height: 20),
          // Reactive Vertical Logo lockup in Settings About card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.panel.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              children: [
                SolexaLogoVertical(theme: theme, iconSize: 44),
                const SizedBox(height: 10),
                Text(
                  l10n.t('settings.aboutLine', {'theme': theme.name}),
                  style: TextStyle(color: theme.muted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: theme.accent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.t('info.credit'),
                        style: TextStyle(color: theme.ink, fontSize: 11, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _openBackupDialog(BuildContext context, SolexaL10n l10n) async {
    final theme = widget.store.activeTheme;
    final restoreCtrl = TextEditingController();
    String? message;
    bool messageOk = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final backupText = widget.store.exportBackupJson();
          return Directionality(
            textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: theme.panel,
              title: Text(l10n.t('data.backupTitle'), style: TextStyle(color: theme.ink, fontSize: 15)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.t('data.backupHint'), style: TextStyle(color: theme.muted, fontSize: 11)),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 140),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.line),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          backupText,
                          style: TextStyle(color: theme.ink, fontSize: 9, fontFamily: 'monospace'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: backupText));
                        setLocal(() {
                          message = l10n.t('data.copied');
                          messageOk = true;
                        });
                      },
                      icon: Icon(Icons.copy, size: 16, color: theme.accent),
                      label: Text(l10n.t('data.copy')),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: restoreCtrl,
                      maxLines: 3,
                      style: TextStyle(color: theme.ink, fontSize: 10, fontFamily: 'monospace'),
                      decoration: InputDecoration(
                        labelText: l10n.t('data.importBackup'),
                        labelStyle: TextStyle(color: theme.muted, fontSize: 11),
                        filled: true,
                        fillColor: theme.bg,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () async {
                        final error = await widget.store.importBackupJson(restoreCtrl.text);
                        setLocal(() {
                          if (error == null) {
                            message = l10n.t('data.imported', {
                              'investigations': widget.store.investigations.length.toString(),
                              'sources': widget.store.sources.length.toString(),
                            });
                            messageOk = true;
                          } else {
                            message = l10n.t('data.importFailed', {'error': error});
                            messageOk = false;
                          }
                        });
                      },
                      child: Text(l10n.t('data.importBackup')),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        message!,
                        style: TextStyle(color: messageOk ? theme.ok : theme.danger, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.t('common.close')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

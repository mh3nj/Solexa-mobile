import 'package:flutter/material.dart';
import '../l10n/solexa_l10n.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';
import '../widgets/solexa_logo.dart';
import 'activity_screen.dart';
import 'create_investigation_screen.dart';
import 'extensions_researchers_screen.dart';
import 'investigation_workspace_screen.dart';
import 'investigations_screen.dart';
import 'more_screen.dart';
import 'overview_screen.dart';

class SolexaShellScreen extends StatefulWidget {
  const SolexaShellScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<SolexaShellScreen> createState() => _SolexaShellScreenState();
}

class _SolexaShellScreenState extends State<SolexaShellScreen> {
  int _tabIndex = 0;

  void _openCreate() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreateInvestigationScreen(store: widget.store),
      ),
    );
  }

  void _openWorkspace(Investigation inv) {
    widget.store.selectInvestigation(inv.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvestigationWorkspaceScreen(
          store: widget.store,
          investigationId: inv.id,
        ),
      ),
    );
  }

  void _openAboutDialog(BuildContext context) {
    final store = widget.store;
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: theme.panel,
          title: Row(
            children: [
              Icon(Icons.info_outline, color: theme.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.t('info.title'),
                  style: TextStyle(color: theme.ink, fontSize: 15),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.t('info.credit'),
            style: TextStyle(color: theme.ink, fontSize: 13, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.t('common.close')),
            ),
          ],
        ),
      ),
    );
  }

  void _openGlobalSearch() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.store.activeTheme.panel,
      builder: (_) => _GlobalSearchSheet(store: widget.store),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final titles = [
      'SOLEXA Overview',
      'Investigations',
      'Activity',
      'Extensions',
      'More',
    ];

    final pages = [
      OverviewScreen(
        store: widget.store,
        onOpenCreate: _openCreate,
        onOpenWorkspace: _openWorkspace,
        onOpenSearch: _openGlobalSearch,
      ),
      InvestigationsScreen(
        store: widget.store,
        onOpenCreate: _openCreate,
        onOpenWorkspace: _openWorkspace,
      ),
      ActivityScreen(store: widget.store),
      ExtensionsScreen(store: widget.store),
      MoreScreen(store: widget.store),
    ];

    final connected = widget.store.connectionMode == ConnectionMode.connected;

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        surfaceTintColor: Colors.transparent,
        title: _tabIndex == 0
            ? SolexaLogoHorizontal(theme: theme, iconSize: 22)
            : Text(
                titles[_tabIndex],
                style: TextStyle(
                  color: theme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
        actions: [
          IconButton(
            tooltip: SolexaL10n(widget.store.language).t('info.tooltip'),
            onPressed: () => _openAboutDialog(context),
            icon: Icon(Icons.info_outline, color: theme.accent),
          ),
          IconButton(
            tooltip: 'Global Search',
            onPressed: _openGlobalSearch,
            icon: Icon(Icons.search, color: theme.muted),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () {
                widget.store.setConnectionMode(
                  connected ? ConnectionMode.standalone : ConnectionMode.connected,
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: theme.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      connected ? Icons.wifi : Icons.wifi_off,
                      size: 14,
                      color: connected ? theme.ok : theme.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      connected ? 'Desktop paired' : 'Standalone',
                      style: TextStyle(color: theme.ink, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: pages,
              ),
            ),
            if (widget.store.speech.isPlaying) _SpeechMiniPlayer(store: widget.store),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        backgroundColor: theme.panel,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Investigate',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            selectedIcon: Icon(Icons.notifications),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.extension_outlined),
            selectedIcon: Icon(Icons.extension),
            label: 'Extensions',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            selectedIcon: Icon(Icons.menu_open),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

class _SpeechMiniPlayer extends StatelessWidget {
  const _SpeechMiniPlayer({required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    final speech = store.speech;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: theme.panel,
        border: Border(top: BorderSide(color: theme.line)),
      ),
      child: Row(
        children: [
          Icon(Icons.volume_up, size: 18, color: theme.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              speech.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.ink, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          TextButton(
            onPressed: store.cycleSpeechSpeed,
            child: Text('${speech.speed}x', style: TextStyle(color: theme.muted, fontSize: 12)),
          ),
          IconButton(
            onPressed: store.toggleSpeechPause,
            icon: Icon(speech.isPaused ? Icons.play_arrow : Icons.pause, color: theme.ink, size: 20),
          ),
          IconButton(
            onPressed: store.stopSpeech,
            icon: Icon(Icons.stop, color: theme.danger, size: 20),
          ),
        ],
      ),
    );
  }
}

class _GlobalSearchSheet extends StatefulWidget {
  const _GlobalSearchSheet({required this.store});

  final SolexaStore store;

  @override
  State<_GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<_GlobalSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final results = widget.store.searchGlobal(_query);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            autofocus: true,
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              hintText: 'Search investigations, findings, sources, extensions...',
              hintStyle: TextStyle(color: theme.muted),
              prefixIcon: Icon(Icons.search, color: theme.muted),
              filled: true,
              fillColor: theme.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: theme.line),
              ),
            ),
            onChanged: (val) => setState(() => _query = val),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: results.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      _query.isEmpty ? 'Type to search local workspace records.' : 'No matching items.',
                      style: TextStyle(color: theme.muted, fontSize: 13),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: results.length,
                    separatorBuilder: (_, __) => Divider(color: theme.line, height: 1),
                    itemBuilder: (_, idx) => ListTile(
                      dense: true,
                      title: Text(results[idx], style: TextStyle(color: theme.ink, fontSize: 13)),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

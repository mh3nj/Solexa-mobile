import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../l10n/solexa_l10n.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';
import '../utils/document_reader.dart';
import '../widgets/divergence_reactor.dart';
import '../widgets/earth_graph_3d.dart';
import 'command_vault_screen.dart';
import 'report_reader_screen.dart';

class _WorkspaceDef {
  const _WorkspaceDef({
    required this.id,
    required this.label,
    required this.hint,
    required this.tabs,
    required this.defaultTab,
  });

  final String id;
  final String label;
  final String hint;
  final List<String> tabs;
  final String defaultTab;
}

const _tabLabels = <String, String>{
  'earth': '3D Earth',
  'diff': 'Reality Diff',
  'findings': 'Findings',
  'monitoring': 'Monitoring',
  'sources': 'Sources & Gaps',
  'report': 'Report',
};

// Workspaces (like Illustrator workspaces): each preset shows the panels a task needs.
const _workspaces = <_WorkspaceDef>[
  _WorkspaceDef(
    id: 'investigation',
    label: 'Investigation',
    hint: '3D Earth, findings, monitoring and report',
    tabs: ['earth', 'findings', 'monitoring', 'report'],
    defaultTab: 'earth',
  ),
  _WorkspaceDef(
    id: 'review',
    label: 'Review',
    hint: 'Reality diff, findings, sources and report',
    tabs: ['diff', 'findings', 'sources', 'report'],
    defaultTab: 'diff',
  ),
  _WorkspaceDef(
    id: 'field',
    label: 'Field',
    hint: '3D Earth, findings and source gaps',
    tabs: ['earth', 'findings', 'sources'],
    defaultTab: 'earth',
  ),
  _WorkspaceDef(
    id: 'all',
    label: 'All Panels',
    hint: 'Every panel in one workspace',
    tabs: ['earth', 'diff', 'findings', 'monitoring', 'sources', 'report'],
    defaultTab: 'earth',
  ),
];

class InvestigationWorkspaceScreen extends StatefulWidget {
  const InvestigationWorkspaceScreen({
    super.key,
    required this.store,
    required this.investigationId,
  });

  final SolexaStore store;
  final String investigationId;

  @override
  State<InvestigationWorkspaceScreen> createState() => _InvestigationWorkspaceScreenState();
}

class _InvestigationWorkspaceScreenState extends State<InvestigationWorkspaceScreen> {
  String? _selectedNodeId;
  bool _showAllJson = false;
  String _workspaceId = 'investigation';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);
    final inv = store.investigations.where((i) => i.id == widget.investigationId).firstOrNull;

    if (inv == null) {
      return Scaffold(
        backgroundColor: theme.bg,
        appBar: AppBar(title: const Text('Workspace')),
        body: Center(child: Text('Investigation not found.', style: TextStyle(color: theme.muted))),
      );
    }

    final geoGraph = store.getGeoGraph(inv);
    final diff = store.getRealityDiff(inv);

    final tabWidgets = <String, Widget>{
      'earth': ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      EarthGraph3D(
                        theme: theme,
                        graph: geoGraph,
                        selectedNodeId: _selectedNodeId,
                        onSelectNodeId: (nid) => setState(() => _selectedNodeId = nid),
                        height: 240,
                      ),
                      const SizedBox(height: 14),
                      DivergenceReactor(
                        theme: theme,
                        diff: diff,
                        selectedNodeId: _selectedNodeId,
                        onSelectNodeId: (nid) => setState(() => _selectedNodeId = nid),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Plotted Provenance Nodes (${geoGraph.nodes.length})',
                        style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...geoGraph.nodes.map((node) {
                        final selected = node.id == _selectedNodeId;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedNodeId = node.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.panel,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? theme.accent : theme.line,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(node.label,
                                          style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w600)),
                                      Text('${node.region} · ${node.detail}',
                                          style: TextStyle(color: theme.muted, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Text('${node.confidenceScore}%',
                                    style: TextStyle(color: theme.accent, fontWeight: FontWeight.w700, fontSize: 12)),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
      'diff': ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.panel,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    diff.stageName,
                                    style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: theme.accent,
                                    foregroundColor: theme.onAccent,
                                  ),
                                  onPressed: () => store.advancePipelineStage(inv.id),
                                  child: Text(diff.stage >= 3 ? 'Replay 00' : 'Step 0${diff.stage + 1}'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: List.generate(4, (s) {
                                final active = diff.stage == s;
                                final done = diff.stage > s;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => store.advancePipelineStage(inv.id, s),
                                    child: Container(
                                      margin: EdgeInsets.only(right: s < 3 ? 6 : 0),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      decoration: BoxDecoration(
                                        color: active ? theme.accent.withValues(alpha: 0.14) : theme.bg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: active
                                              ? theme.accent
                                              : done
                                                  ? theme.ok
                                                  : theme.line,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '0$s',
                                        style: TextStyle(
                                          color: active ? theme.accent : (done ? theme.ok : theme.muted),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      DivergenceReactor(
                        theme: theme,
                        diff: diff,
                        selectedNodeId: _selectedNodeId,
                        onSelectNodeId: (nid) => setState(() => _selectedNodeId = nid),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Global Consensus (${diff.globalConsensus.length})',
                        style: TextStyle(color: theme.ok, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      ...diff.globalConsensus.map((c) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.panel,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: theme.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.point, style: TextStyle(color: theme.ink, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text(
                                  c.regions.join(' · '),
                                  style: TextStyle(color: theme.ok, fontSize: 10, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          )),
                      const SizedBox(height: 10),
                      Text(
                        'Regional Blind Spots (${diff.regionalBlindSpots.length})',
                        style: TextStyle(color: theme.danger, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      ...diff.regionalBlindSpots.map((b) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.panel,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: theme.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${b.regions.join(' · ')} · ${b.point}',
                                    style: TextStyle(color: theme.ink, fontSize: 12, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text('Why it matters: ${b.whyItMatters}',
                                    style: TextStyle(color: theme.muted, fontSize: 11)),
                              ],
                            ),
                          )),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            'Raw Evidence Payloads',
                            style: TextStyle(color: theme.ink, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => setState(() => _showAllJson = !_showAllJson),
                            child: Text(_showAllJson ? 'Collapse JSON' : 'Expand JSON'),
                          ),
                        ],
                      ),
                      if (_showAllJson)
                        ...diff.regionBreakdowns.map((r) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.bg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.line),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${r.code} · ${r.regionName}',
                                      style: TextStyle(color: theme.accent, fontSize: 11, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(
                                    const JsonEncoder.withIndent('  ').convert(r.rawPayload),
                                    style: TextStyle(color: theme.ink, fontSize: 10, fontFamily: 'monospace'),
                                  ),
                                ],
                              ),
                            )),
                    ],
                  ),
      'findings': ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(inv.objective, style: TextStyle(color: theme.muted, fontSize: 13)),
                      const SizedBox(height: 14),
                      if (inv.findings.isEmpty)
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
                                '${inv.lifecycleStage.name.toUpperCase()} · Unexecuted',
                                style: TextStyle(
                                  color: theme.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'No findings emitted yet. Ingest local evidence and run deterministic analysis below.',
                                style: TextStyle(color: theme.muted, fontSize: 12),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: theme.accent,
                                  foregroundColor: theme.onAccent,
                                ),
                                onPressed: () => _openIngestDialog(context, store, inv.id),
                                icon: const Icon(Icons.note_add_outlined, size: 16),
                                label: const Text('Ingest & Analyze Evidence'),
                              ),
                            ],
                          ),
                        )
                      else
                        ...inv.findings.map((f) {
                          final confColor = switch (f.confidence) {
                            FindingConfidence.established => theme.ok,
                            FindingConfidence.probable => theme.accent,
                            FindingConfidence.disputed => theme.danger,
                            FindingConfidence.unverified => theme.muted,
                            FindingConfidence.unknown => theme.muted,
                          };
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: theme.panel,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: theme.line),
                            ),
                            child: ExpansionTile(
                              title: Text(f.title,
                                  style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                'Confidence: ${f.confidence.name.toUpperCase()}',
                                style: TextStyle(color: confColor, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(f.claim, style: TextStyle(color: theme.ink, fontSize: 13)),
                                ),
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('Reasoning: ${f.notes}',
                                      style: TextStyle(color: theme.muted, fontSize: 12)),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
      'monitoring': ListView(
                    padding: const EdgeInsets.all(16),
                    children: inv.stages.map((st) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(st.name,
                                      style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
                                ),
                                Text('${st.progress}%', style: TextStyle(color: theme.accent, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${st.researcher} · ${st.status.name}',
                                style: TextStyle(color: theme.muted, fontSize: 12)),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: st.progress / 100.0,
                              backgroundColor: theme.line,
                              color: st.status == StageStatus.completed ? theme.ok : theme.accent,
                            ),
                            const SizedBox(height: 8),
                            Text(st.summary, style: TextStyle(color: theme.muted, fontSize: 12)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
      'sources': ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('Contradictions',
                          style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      if (inv.contradictions.isEmpty)
                        Text('No open contradictions.', style: TextStyle(color: theme.muted))
                      else
                        ...inv.contradictions.map((c) => Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.panel,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: theme.danger.withValues(alpha: 0.6)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.topic,
                                      style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 6),
                                  Text('Claim A: ${c.claimA}', style: TextStyle(color: theme.muted, fontSize: 12)),
                                  const SizedBox(height: 4),
                                  Text('Claim B: ${c.claimB}', style: TextStyle(color: theme.muted, fontSize: 12)),
                                ],
                              ),
                            )),
                      const SizedBox(height: 14),
                      Text('Unresolved Questions',
                          style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ...inv.unresolvedQuestions.map((q) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('• $q', style: TextStyle(color: theme.muted, fontSize: 13)),
                          )),
                    ],
                  ),
      'report': ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(inv.executiveSummary,
                          style: TextStyle(color: theme.ink, fontSize: 14, height: 1.5)),
                      const SizedBox(height: 16),
                      Text(inv.conclusion,
                          style: TextStyle(color: theme.muted, fontSize: 13, height: 1.4)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.accent,
                          foregroundColor: theme.onAccent,
                        ),
                        onPressed: () => store.startSpeech(inv.name),
                        icon: const Icon(Icons.volume_up),
                        label: Text(l10n.t('report.speak')),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.t('history.title'),
                        style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      if (inv.runHistory.isEmpty)
                        Text(
                          l10n.t('history.empty'),
                          style: TextStyle(color: theme.muted, fontSize: 12),
                        )
                      else
                        ...inv.runHistory.reversed.take(10).map((run) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.panel,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: theme.line),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l10n.t('history.scoreDelta')}: ${run.divergenceScore} · ${l10n.t('history.findingsDelta')}: ${run.findingsCount} · ${l10n.t('history.contradictionsDelta')}: ${run.contradictionsCount}',
                                    style: TextStyle(color: theme.ink, fontSize: 11, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.t('history.runAt', {'time': run.timestamp}),
                                    style: TextStyle(color: theme.muted, fontSize: 10),
                                  ),
                                ],
                              ),
                            )),
                    ],
                  ),
    };

    final workspace = _workspaces.firstWhere(
      (w) => w.id == _workspaceId,
      orElse: () => _workspaces.first,
    );
    final visibleTabs = workspace.tabs;
    final savedTab = store.getWorkspaceTab(inv.id, workspace.defaultTab);
    final initialTabIndex =
        visibleTabs.contains(savedTab) ? visibleTabs.indexOf(savedTab) : visibleTabs.indexOf(workspace.defaultTab);

    return DefaultTabController(
      key: ValueKey('${workspace.id}-${visibleTabs.length}'),
      length: visibleTabs.length,
      initialIndex: initialTabIndex < 0 ? 0 : initialTabIndex,
      child: Scaffold(
        backgroundColor: theme.bg,
        appBar: AppBar(
          backgroundColor: theme.panel,
          title: Text(inv.name, overflow: TextOverflow.ellipsis),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Workspace',
              icon: Icon(Icons.dashboard_customize_outlined, color: theme.accent),
              initialValue: workspace.id,
              onSelected: (id) => setState(() => _workspaceId = id),
              itemBuilder: (context) => _workspaces
                  .map(
                    (w) => PopupMenuItem<String>(
                      value: w.id,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.label,
                            style: TextStyle(
                              color: theme.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            w.hint,
                            style: TextStyle(color: theme.muted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
            IconButton(
              tooltip: 'Simulation & Proof Vault',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CommandVaultScreen(store: store, investigationId: inv.id),
                  ),
                );
              },
              icon: Icon(Icons.verified_user_outlined, color: theme.ok),
            ),
            IconButton(
              tooltip: 'Report Reader',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReportReaderScreen(store: store, investigation: inv),
                  ),
                );
              },
              icon: Icon(Icons.article_outlined, color: theme.accent),
            ),
          ],
          bottom: TabBar(
            labelColor: theme.accent,
            unselectedLabelColor: theme.muted,
            indicatorColor: theme.accent,
            isScrollable: true,
            onTap: (idx) {
              if (idx >= 0 && idx < visibleTabs.length) {
                store.setWorkspaceTab(inv.id, visibleTabs[idx]);
              }
            },
            tabs: visibleTabs.map((id) => Tab(text: _tabLabels[id]!)).toList(),
          ),
        ),
        body: Column(
          children: [
            // Lifecycle Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: theme.panel.withValues(alpha: 0.7),
                border: Border(bottom: BorderSide(color: theme.line)),
              ),
              child: Row(
                children: [
                  Text(
                    '${inv.status.name.toUpperCase()} · ${inv.progress}%',
                    style: TextStyle(color: theme.accent, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.bg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: theme.line),
                    ),
                    child: Text(
                      workspace.label,
                      style: TextStyle(color: theme.muted, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  if (inv.status == InvestigationStatus.running)
                    OutlinedButton(
                      onPressed: () =>
                          store.transitionInvestigation(inv.id, InvestigationStatus.paused),
                      child: Text(l10n.t('workspace.pause')),
                    )
                  else if (inv.status == InvestigationStatus.paused)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                      ),
                      onPressed: () =>
                          store.transitionInvestigation(inv.id, InvestigationStatus.running),
                      child: Text(l10n.t('workspace.resume')),
                    ),
                  const SizedBox(width: 8),
                  if (inv.status != InvestigationStatus.completed)
                    TextButton(
                      onPressed: () =>
                          store.transitionInvestigation(inv.id, InvestigationStatus.completed),
                      child: Text(l10n.t('workspace.complete'), style: TextStyle(color: theme.ok)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: visibleTabs.map((id) => tabWidgets[id]!).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openIngestDialog(
    BuildContext context,
    SolexaStore store,
    String investigationId,
  ) async {
    final titleCtrl = TextEditingController();
    final domainCtrl = TextEditingController(text: 'mobile.local');
    final bodyCtrl = TextEditingController();
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);
    String? status;
    bool statusOk = true;

    Future<void> pickFile(StateSetter setLocal) async {
      try {
        final picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const [
            'txt',
            'md',
            'csv',
            'tsv',
            'json',
            'html',
            'htm',
            'xml',
            'docx',
            'pdf',
          ],
        );
        if (picked == null) return;
        final bytes = await picked.readAsBytes();
        if (bytes.isEmpty) return;
        final doc = await readDocumentFromBytes(picked.name, bytes);
        titleCtrl.text = doc.title;
        bodyCtrl.text = doc.text;
        setLocal(() {
          statusOk = true;
          status = l10n.t('docs.fileLoaded', {
            'name': doc.title,
            'chars': doc.text.length.toString(),
          });
        });
      } catch (err) {
        setLocal(() {
          statusOk = false;
          status = l10n.t('docs.fileFailed', {'error': err.toString()});
        });
      }
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            backgroundColor: theme.panel,
            title: Text(l10n.t('ingest.title'),
                style: TextStyle(color: theme.ink, fontSize: 16)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => pickFile(setLocal),
                    icon: const Icon(Icons.upload_file),
                    label: Text(l10n.t('docs.loadFile')),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.t('docs.fileTypes'),
                    style: TextStyle(color: theme.muted, fontSize: 10),
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      status!,
                      style: TextStyle(
                        color: statusOk ? theme.ok : theme.danger,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    style: TextStyle(color: theme.ink, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: l10n.t('ingest.titleLabel'),
                      labelStyle: TextStyle(color: theme.muted),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: domainCtrl,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: theme.ink, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: l10n.t('ingest.domainLabel'),
                      labelStyle: TextStyle(color: theme.muted),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: bodyCtrl,
                    maxLines: 4,
                    style: TextStyle(color: theme.ink, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: l10n.t('ingest.bodyLabel'),
                      labelStyle: TextStyle(color: theme.muted),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.t('common.cancel')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: theme.onAccent,
                ),
                onPressed: () {
                  if (bodyCtrl.text.trim().isEmpty) return;
                  store.ingestLocalDocument(
                    investigationId: investigationId,
                    title: titleCtrl.text,
                    domain: domainCtrl.text,
                    content: bodyCtrl.text,
                  );
                  store.runDeterministicAnalysis(investigationId);
                  Navigator.of(ctx).pop();
                },
                child: Text(l10n.t('ingest.confirm')),
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    domainCtrl.dispose();
    bodyCtrl.dispose();
  }
}

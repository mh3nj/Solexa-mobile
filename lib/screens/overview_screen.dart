import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';
import '../widgets/divergence_reactor.dart';
import '../widgets/earth_graph_3d.dart';
import '../widgets/solexa_logo.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.store,
    required this.onOpenCreate,
    required this.onOpenWorkspace,
    required this.onOpenSearch,
  });

  final SolexaStore store;
  final VoidCallback onOpenCreate;
  final ValueChanged<Investigation> onOpenWorkspace;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    final active = store.activeInvestigation;
    final res = store.resources;
    final enabledExtensions = store.extensions.where((e) => e.enabled).length;
    final geoGraph = store.getGeoGraph(active);
    final realityDiff = store.getRealityDiff(active);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero 3D Earth globe, or an empty-workspace prompt before the first investigation
        if (geoGraph.nodes.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Empty Workspace',
                    style: TextStyle(color: theme.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'SOLEXA starts empty. Create your first investigation, add your own evidence and run deterministic analysis.',
                  style: TextStyle(color: theme.muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        if (geoGraph.nodes.isNotEmpty) ...[
          EarthGraph3D(theme: theme, graph: geoGraph, height: 215),
          const SizedBox(height: 14),
          DivergenceReactor(theme: theme, diff: realityDiff),
        ],
        const SizedBox(height: 16),

        // Runtime Command Center
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.panel,
                Color.lerp(theme.panel, theme.bg, 0.25) ?? theme.panel,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SolexaIcon(size: 20, color: theme.accent),
                  const SizedBox(width: 8),
                  Text(
                    'Runtime Command Center',
                    style: TextStyle(color: theme.ink, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    store.connectionMode == ConnectionMode.connected
                        ? 'Desktop Linked'
                        : 'On-Device',
                    style: TextStyle(color: theme.ok, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${res.activeModel} · $enabledExtensions active extensions · Queue ${res.queueDepth}',
                style: TextStyle(color: theme.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                      ),
                      onPressed: active != null ? () => onOpenWorkspace(active) : onOpenCreate,
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: Text(active != null ? 'Open Active' : 'New Investigation'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.ink,
                      side: BorderSide(color: theme.line),
                    ),
                    onPressed: onOpenCreate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Resource Summary Strip
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.panel.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricStat(label: 'CPU', value: res.cpuPct > 0 ? '${res.cpuPct}%' : 'N/A', theme: theme),
              _MetricStat(label: 'RAM', value: res.ramTotalGb > 0 ? '${res.ramUsedGb}/${res.ramTotalGb}G' : 'N/A', theme: theme),
              _MetricStat(label: 'VRAM', value: res.vramTotalGb > 0 ? '${res.vramUsedGb}/${res.vramTotalGb}G' : 'N/A', theme: theme),
              _MetricStat(label: 'Queue', value: '${res.queueDepth}', theme: theme),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Active & Recent Investigations',
          style: TextStyle(color: theme.muted, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (store.investigations.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('No investigations yet. Tap New to create one.',
                style: TextStyle(color: theme.muted, fontSize: 12)),
          ),
        ...store.investigations.map((inv) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.line),
            ),
            child: ListTile(
              onTap: () => onOpenWorkspace(inv),
              title: Text(inv.name, style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${inv.status.name.toUpperCase()} · ${inv.progress}% · ${inv.lastActivity}',
                  style: TextStyle(color: theme.muted, fontSize: 12),
                ),
              ),
              trailing: Icon(Icons.chevron_right, color: theme.muted),
            ),
          );
        }),

        const SizedBox(height: 12),
        Text(
          'Recent Activity',
          style: TextStyle(color: theme.muted, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (store.activity.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('No activity yet.', style: TextStyle(color: theme.muted, fontSize: 12)),
          ),
        ...store.activity.take(2).map((ev) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.panel.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.line),
            ),
            child: Row(
              children: [
                Icon(Icons.bolt, size: 16, color: theme.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ev.title, style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w500)),
                      Text(ev.detail, style: TextStyle(color: theme.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _MetricStat extends StatelessWidget {
  const _MetricStat({required this.label, required this.value, required this.theme});

  final String label;
  final String value;
  final dynamic theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: theme.muted, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

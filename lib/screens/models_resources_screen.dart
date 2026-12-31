import 'package:flutter/material.dart';
import '../state/solexa_store.dart';

class ModelLaboratoryScreen extends StatelessWidget {
  const ModelLaboratoryScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Model Laboratory'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: store.models.length,
        itemBuilder: (_, idx) {
          final m = store.models[idx];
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
                      child: Text(m.name,
                          style: TextStyle(color: theme.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    OutlinedButton(
                      onPressed: () => store.toggleModelLoaded(m.id),
                      child: Text(m.loaded ? 'Loaded' : 'Load'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${m.architecture} · ${m.quantization} · ${m.parameters} · ${m.fileSizeGb} GB · Ctx ${m.contextLength}',
                  style: TextStyle(color: theme.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(
                  '${m.tokensPerSec} tok/s · ${m.ttftMs}ms TTFT · ${m.vramRequiredMb} MB VRAM',
                  style: TextStyle(color: theme.ok, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class SystemResourcesScreen extends StatelessWidget {
  const SystemResourcesScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    final res = store.resources;

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('System & Resources'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ResourceMeter(label: 'CPU Load', detail: '${res.cpuPct}%', ratio: res.cpuPct / 100.0, theme: theme),
          _ResourceMeter(
              label: 'System RAM',
              detail: '${res.ramUsedGb} / ${res.ramTotalGb} GB',
              ratio: res.ramUsedGb / res.ramTotalGb,
              theme: theme),
          _ResourceMeter(label: 'GPU Utilization', detail: '${res.gpuPct}%', ratio: res.gpuPct / 100.0, theme: theme),
          _ResourceMeter(
              label: 'VRAM',
              detail: '${res.vramUsedGb} / ${res.vramTotalGb} GB',
              ratio: res.vramUsedGb / res.vramTotalGb,
              theme: theme),
          _ResourceMeter(
              label: 'Local Storage',
              detail: '${res.storageUsedGb} / ${res.storageTotalGb} GB',
              ratio: res.storageUsedGb / res.storageTotalGb,
              theme: theme),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Active Model', style: TextStyle(color: theme.muted, fontSize: 12)),
                const SizedBox(height: 4),
                Text(res.activeModel, style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text('Task Queue Depth: ${res.queueDepth} · Engine Healthy',
                    style: TextStyle(color: theme.ok, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourceMeter extends StatelessWidget {
  const _ResourceMeter({
    required this.label,
    required this.detail,
    required this.ratio,
    required this.theme,
  });

  final String label;
  final String detail;
  final double ratio;
  final dynamic theme;

  @override
  Widget build(BuildContext context) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
              Text(detail, style: TextStyle(color: theme.accent, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            backgroundColor: theme.line,
            color: theme.accent,
          ),
        ],
      ),
    );
  }
}

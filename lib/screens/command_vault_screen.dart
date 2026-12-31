import 'dart:convert';
import 'package:flutter/material.dart';
import '../state/solexa_power.dart';
import '../state/solexa_store.dart';

class CommandVaultScreen extends StatefulWidget {
  const CommandVaultScreen({
    super.key,
    required this.store,
    required this.investigationId,
  });

  final SolexaStore store;
  final String investigationId;

  @override
  State<CommandVaultScreen> createState() => _CommandVaultScreenState();
}

class _CommandVaultScreenState extends State<CommandVaultScreen> {
  final _pinLabelCtrl = TextEditingController(text: 'On-site Rack Audit');
  final _pinNoteCtrl = TextEditingController(
    text: 'Thermal parity verified on mobile hardware sensor.',
  );
  String _selectedRegion = 'Geneva, CH';
  bool _tamperSimulated = false;

  static const _presets = <String, (double, double)>{
    'Geneva, CH': (46.2044, 6.1432),
    'Berlin, DE': (52.52, 13.405),
    'Osaka, JP': (34.6937, 135.5023),
  };

  @override
  void dispose() {
    _pinLabelCtrl.dispose();
    _pinNoteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = store.activeTheme;
    final inv = store.investigations.where((i) => i.id == widget.investigationId).firstOrNull;
    if (inv == null) {
      return Scaffold(
        backgroundColor: theme.bg,
        appBar: AppBar(title: const Text('Command & Proof Vault')),
        body: const Center(child: Text('Investigation unavailable')),
      );
    }

    final diff = store.getRealityDiff(inv);
    final sim = simulateCounterfactual(inv, diff, store.quarantinedNodeIds);
    final proof = buildProofBundle(inv, diff, store.policyRules);
    final encoded = jsonEncode(proof.toJson());
    final checkPayload = _tamperSimulated
        ? encoded.replaceFirst(
            '"divergenceScore":${proof.divergenceScore}',
            '"divergenceScore":${proof.divergenceScore + 1}',
          )
        : encoded;
    final isProofValid = verifyProofBundleJson(checkPayload);

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Simulation & Proof Vault'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. E2EE Field Capture Relay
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
                Text(
                  'E2EE Field Capture Pin (${store.mobileFieldPins.length})',
                  style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _pinLabelCtrl,
                  style: TextStyle(color: theme.ink, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Capture label'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedRegion,
                  dropdownColor: theme.panel,
                  style: TextStyle(color: theme.ink, fontSize: 13),
                  items: _presets.keys
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedRegion = val ?? 'Geneva, CH'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _pinNoteCtrl,
                  style: TextStyle(color: theme.ink, fontSize: 12),
                  decoration: const InputDecoration(labelText: 'Observation note'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    onPressed: () {
                      final coords = _presets[_selectedRegion] ?? (46.2044, 6.1432);
                      store.addMobileFieldPin(
                        label: _pinLabelCtrl.text,
                        region: _selectedRegion,
                        lat: coords.$1,
                        lon: coords.$2,
                        note: _pinNoteCtrl.text,
                      );
                      setState(() {});
                    },
                    icon: const Icon(Icons.pin_drop_outlined, size: 18),
                    label: const Text('Sign & Push Pin to 3D Earth'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Counterfactual Quarantine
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
                        'Counterfactual Node Quarantine',
                        style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      'Score ${sim.adjustedScore}/100',
                      style: TextStyle(color: theme.accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: diff.regionBreakdowns.map((r) {
                    final quarantined = store.quarantinedNodeIds.contains(r.nodeId);
                    return FilterChip(
                      label: Text('${r.code} (${r.regionName})'),
                      selected: quarantined,
                      onSelected: (_) {
                        store.toggleQuarantineNode(r.nodeId);
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Cryptographic .solexa-proof Verifier
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isProofValid ? theme.ok : theme.danger),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isProofValid ? 'MERKLE PROOF VERIFIED' : 'TAMPER DETECTED',
                  style: TextStyle(
                    color: isProofValid ? theme.ok : theme.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Root: ${proof.merkleRoot}',
                  style: TextStyle(color: theme.muted, fontSize: 11, fontFamily: 'monospace'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => setState(() => _tamperSimulated = !_tamperSimulated),
                  child: Text(_tamperSimulated ? 'Restore Sealed Proof' : 'Simulate 1-Byte Tamper'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

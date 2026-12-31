import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';

class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Sources & Evidence'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: store.sources.length,
        itemBuilder: (_, idx) {
          final s = store.sources[idx];
          final policyColor = s.policyStatus == PolicyAction.allow
              ? theme.ok
              : s.policyStatus == PolicyAction.flag
                  ? theme.accent
                  : theme.danger;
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
                      child: Text(s.title,
                          style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    Text(s.policyStatus.name.toUpperCase(),
                        style: TextStyle(color: policyColor, fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${s.publisher} (${s.domain}) · Relevance ${s.relevance}% · Reliability: ${s.reliability}',
                  style: TextStyle(color: theme.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(s.extractedClaim, style: TextStyle(color: theme.ink, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  'Published ${s.publishedAt} · Retrieved ${s.retrievedAt} · Lang: ${s.language}',
                  style: TextStyle(color: theme.muted, fontSize: 11),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class SourcePoliciesScreen extends StatefulWidget {
  const SourcePoliciesScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<SourcePoliciesScreen> createState() => _SourcePoliciesScreenState();
}

class _SourcePoliciesScreenState extends State<SourcePoliciesScreen> {
  final _evalController = TextEditingController(text: 'https://example.com');
  final _labelController = TextEditingController();
  final _patternController = TextEditingController();
  PolicyAction _newAction = PolicyAction.flag;

  @override
  void dispose() {
    _evalController.dispose();
    _labelController.dispose();
    _patternController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final (evalAction, matchedRule) = widget.store.evaluateSource(_evalController.text);

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Source Policy Management'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Live Rule Evaluator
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
                Text('Rule Evaluation Check',
                    style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _evalController,
                  style: TextStyle(color: theme.ink, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Enter domain or URL to test...',
                    filled: true,
                    fillColor: theme.bg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(
                  'Result: ${evalAction.name.toUpperCase()} ${matchedRule != null ? "(matched ${matchedRule.label})" : "(default allow)"}',
                  style: TextStyle(
                    color: evalAction == PolicyAction.allow
                        ? theme.ok
                        : evalAction == PolicyAction.flag
                            ? theme.accent
                            : theme.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Add Policy Rule (collapsible group)
          ExpansionTile(
            title: Text('Add New Policy Rule',
                style: TextStyle(color: theme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
            childrenPadding: const EdgeInsets.all(12),
            children: [
              TextField(
                controller: _labelController,
                style: TextStyle(color: theme.ink),
                decoration: InputDecoration(
                  labelText: 'Rule Label',
                  filled: true,
                  fillColor: theme.panel,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _patternController,
                style: TextStyle(color: theme.ink),
                decoration: InputDecoration(
                  labelText: 'Domain / URL / Keyword Pattern',
                  filled: true,
                  fillColor: theme.panel,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  DropdownButton<PolicyAction>(
                    value: _newAction,
                    dropdownColor: theme.panel,
                    style: TextStyle(color: theme.ink),
                    items: PolicyAction.values
                        .map((a) => DropdownMenuItem(value: a, child: Text(a.name.toUpperCase())))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _newAction = v);
                    },
                  ),
                  const Spacer(),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    onPressed: () {
                      if (_labelController.text.trim().isEmpty ||
                          _patternController.text.trim().isEmpty) {
                        return;
                      }
                      widget.store.addPolicyRule(
                        label: _labelController.text,
                        pattern: _patternController.text,
                        action: _newAction,
                      );
                      _labelController.clear();
                      _patternController.clear();
                    },
                    child: const Text('Save Rule'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text('Active & Disabled Rules (${widget.store.policyRules.length})',
              style: TextStyle(color: theme.muted, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...widget.store.policyRules.map((rule) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: theme.panel,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.line),
                ),
                child: SwitchListTile(
                  value: rule.enabled,
                  activeThumbColor: theme.accent,
                  title: Text(rule.label, style: TextStyle(color: theme.ink, fontSize: 14)),
                  subtitle: Text(
                    '#${rule.priority} · ${rule.targetType} "${rule.pattern}" -> ${rule.action.name.toUpperCase()}',
                    style: TextStyle(color: theme.muted, fontSize: 12),
                  ),
                  onChanged: (_) => widget.store.togglePolicyRule(rule.id),
                ),
              )),
        ],
      ),
    );
  }
}

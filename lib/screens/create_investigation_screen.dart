import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';

class CreateInvestigationScreen extends StatefulWidget {
  const CreateInvestigationScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<CreateInvestigationScreen> createState() => _CreateInvestigationScreenState();
}

class _CreateInvestigationScreenState extends State<CreateInvestigationScreen> {
  final _nameController = TextEditingController();
  final _objectiveController = TextEditingController();
  final _instructionsController = TextEditingController();
  InvestigationProfile _profile = InvestigationProfile.deepVerification;
  String _selectedModel = 'deterministic-core';
  final Set<String> _selectedResearchers = {};
  bool _showAdvanced = false;

  @override
  void dispose() {
    _nameController.dispose();
    _objectiveController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameController.text.trim().isEmpty || _objectiveController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Provide both an investigation title and objective.')),
      );
      return;
    }
    widget.store.createInvestigation(
      name: _nameController.text,
      objective: _objectiveController.text,
      instructions: _instructionsController.text.trim().isEmpty
          ? 'Verify primary claims using policy-compliant sources.'
          : _instructionsController.text.trim(),
      profile: _profile,
      modelId: widget.store.models.isEmpty ? 'deterministic-core' : _selectedModel,
      selectedResearchers: _selectedResearchers.toList(),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('New Investigation'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              labelText: 'Investigation Title',
              labelStyle: TextStyle(color: theme.muted),
              filled: true,
              fillColor: theme.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _objectiveController,
            maxLines: 3,
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              labelText: 'Objective',
              labelStyle: TextStyle(color: theme.muted),
              filled: true,
              fillColor: theme.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<InvestigationProfile>(
            initialValue: _profile,
            dropdownColor: theme.panel,
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              labelText: 'Verification Profile',
              labelStyle: TextStyle(color: theme.muted),
              filled: true,
              fillColor: theme.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            items: const [
              DropdownMenuItem(
                value: InvestigationProfile.deepVerification,
                child: Text('Deep Verification'),
              ),
              DropdownMenuItem(
                value: InvestigationProfile.rapidTriage,
                child: Text('Rapid Triage'),
              ),
              DropdownMenuItem(
                value: InvestigationProfile.complianceAudit,
                child: Text('Compliance Audit'),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _profile = v);
            },
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            title: Text('Advanced Configuration', style: TextStyle(color: theme.ink, fontSize: 14)),
            initiallyExpanded: _showAdvanced,
            onExpansionChanged: (v) => setState(() => _showAdvanced = v),
            children: [
              TextField(
                controller: _instructionsController,
                maxLines: 2,
                style: TextStyle(color: theme.ink),
                decoration: InputDecoration(
                  labelText: 'Detailed Instructions',
                  labelStyle: TextStyle(color: theme.muted),
                  filled: true,
                  fillColor: theme.panel,
                ),
              ),
              const SizedBox(height: 12),
              if (widget.store.models.isEmpty)
                Text(
                  'Analysis mode: deterministic offline engine (no AI model required)',
                  style: TextStyle(color: theme.muted, fontSize: 12),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: widget.store.models.any((m) => m.id == _selectedModel)
                      ? _selectedModel
                      : widget.store.models.first.id,
                  dropdownColor: theme.panel,
                  style: TextStyle(color: theme.ink),
                  decoration: InputDecoration(
                    labelText: 'Local Model',
                    labelStyle: TextStyle(color: theme.muted),
                    filled: true,
                    fillColor: theme.panel,
                  ),
                  items: widget.store.models
                      .map((m) => DropdownMenuItem(value: m.id, child: Text('${m.name} (${m.quantization})')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedModel = v);
                  },
                ),
              const SizedBox(height: 8),
              ...widget.store.researchers.map((r) => CheckboxListTile(
                    title: Text(r.name, style: TextStyle(color: theme.ink, fontSize: 13)),
                    value: _selectedResearchers.contains(r.name),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedResearchers.add(r.name);
                        } else {
                          _selectedResearchers.remove(r.name);
                        }
                      });
                    },
                  )),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _submit,
            child: const Text('Start Investigation'),
          ),
        ],
      ),
    );
  }
}

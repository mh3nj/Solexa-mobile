import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';

class ReportReaderScreen extends StatefulWidget {
  const ReportReaderScreen({
    super.key,
    required this.store,
    required this.investigation,
  });

  final SolexaStore store;
  final Investigation investigation;

  @override
  State<ReportReaderScreen> createState() => _ReportReaderScreenState();
}

class _ReportReaderScreenState extends State<ReportReaderScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final inv = widget.investigation;
    final fullText = '${inv.name}\n\n${inv.executiveSummary}\n\n${inv.conclusion}';

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.panel,
        title: const Text('Report Reader'),
        actions: [
          IconButton(
            tooltip: 'Copy report',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: fullText));
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Report copied to clipboard.')));
            },
            icon: const Icon(Icons.copy),
          ),
          IconButton(
            tooltip: 'Speak report aloud',
            onPressed: () => widget.store.startSpeech(inv.name),
            icon: Icon(Icons.volume_up, color: theme.accent),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            style: TextStyle(color: theme.ink),
            decoration: InputDecoration(
              hintText: 'Find within report...',
              hintStyle: TextStyle(color: theme.muted),
              prefixIcon: Icon(Icons.search, color: theme.muted),
              filled: true,
              fillColor: theme.panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 18),
          Text(inv.name,
              style: TextStyle(color: theme.ink, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Saved for offline reading · ${inv.lastActivity}',
              style: TextStyle(color: theme.ok, fontSize: 12)),
          const SizedBox(height: 18),
          Text('Executive Summary',
              style: TextStyle(color: theme.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SelectableText(inv.executiveSummary,
              style: TextStyle(color: theme.ink, fontSize: 15, height: 1.6)),
          const SizedBox(height: 18),
          Text('Key Findings',
              style: TextStyle(color: theme.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...inv.findings
              .where((f) =>
                  _search.isEmpty ||
                  f.title.toLowerCase().contains(_search) ||
                  f.claim.toLowerCase().contains(_search))
              .map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SelectableText(
                      '• [${f.confidence.name.toUpperCase()}] ${f.title}\n  ${f.claim}',
                      style: TextStyle(color: theme.ink, fontSize: 14, height: 1.5),
                    ),
                  )),
          const SizedBox(height: 16),
          Text('Conclusion',
              style: TextStyle(color: theme.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SelectableText(inv.conclusion,
              style: TextStyle(color: theme.ink, fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }
}

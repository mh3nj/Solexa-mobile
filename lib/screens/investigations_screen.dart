import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';

class InvestigationsScreen extends StatefulWidget {
  const InvestigationsScreen({
    super.key,
    required this.store,
    required this.onOpenCreate,
    required this.onOpenWorkspace,
  });

  final SolexaStore store;
  final VoidCallback onOpenCreate;
  final ValueChanged<Investigation> onOpenWorkspace;

  @override
  State<InvestigationsScreen> createState() => _InvestigationsScreenState();
}

class _InvestigationsScreenState extends State<InvestigationsScreen> {
  String _query = '';
  InvestigationStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final list = widget.store.investigations.where((inv) {
      if (_statusFilter != null && inv.status != _statusFilter) return false;
      final q = _query.trim().toLowerCase();
      if (q.isNotEmpty &&
          !inv.name.toLowerCase().contains(q) &&
          !inv.objective.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: theme.bg,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: theme.accent,
        foregroundColor: theme.onAccent,
        onPressed: widget.onOpenCreate,
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              style: TextStyle(color: theme.ink),
              decoration: InputDecoration(
                hintText: 'Search investigations...',
                hintStyle: TextStyle(color: theme.muted),
                prefixIcon: Icon(Icons.search, color: theme.muted),
                filled: true,
                fillColor: theme.panel,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.line),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...InvestigationStatus.values.map((st) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(st.name),
                        selected: _statusFilter == st,
                        onSelected: (_) => setState(() => _statusFilter = st),
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                        widget.store.investigations.isEmpty
                            ? 'No investigations yet. Tap New to create one.'
                            : 'No investigations match your filter.',
                        style: TextStyle(color: theme.muted)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: list.length,
                    itemBuilder: (_, idx) {
                      final inv = list[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: theme.panel,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: theme.line),
                        ),
                        child: ListTile(
                          onTap: () => widget.onOpenWorkspace(inv),
                          title: Text(inv.name,
                              style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(inv.objective,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: theme.muted, fontSize: 12)),
                              const SizedBox(height: 6),
                              Text(
                                '${inv.status.name.toUpperCase()} · ${inv.progress}% · ${inv.researchers.join(", ")}',
                                style: TextStyle(color: theme.accent, fontSize: 11),
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: Icon(Icons.more_vert, color: theme.muted),
                            onSelected: (action) {
                              if (action == 'duplicate') {
                                widget.store.duplicateInvestigation(inv.id);
                              } else if (action == 'archive') {
                                widget.store.transitionInvestigation(
                                    inv.id, InvestigationStatus.archived);
                              } else if (action == 'delete') {
                                widget.store.deleteInvestigation(inv.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                              PopupMenuItem(value: 'archive', child: Text('Archive')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

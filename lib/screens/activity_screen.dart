import 'package:flutter/material.dart';
import '../state/solexa_store.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _category = 'all';

  @override
  Widget build(BuildContext context) {
    final theme = widget.store.activeTheme;
    final events = widget.store.activity.where((ev) {
      return _category == 'all' || ev.category == _category;
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: ['all', 'investigation', 'policy', 'security', 'model']
                .map((cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: _category == cat,
                        onSelected: (_) => setState(() => _category = cat),
                      ),
                    ))
                .toList(),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            itemBuilder: (_, idx) {
              final ev = events[idx];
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
                          child: Text(ev.title,
                              style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
                        ),
                        Text(ev.timestamp, style: TextStyle(color: theme.muted, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(ev.detail, style: TextStyle(color: theme.muted, fontSize: 12)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../state/solexa_store.dart';
import '../theme/solexa_theme.dart';

class DivergenceReactor extends StatelessWidget {
  const DivergenceReactor({
    super.key,
    required this.theme,
    required this.diff,
    this.selectedNodeId,
    this.onSelectNodeId,
  });

  final SolexaTheme theme;
  final RealityDiffReport diff;
  final String? selectedNodeId;
  final ValueChanged<String>? onSelectNodeId;

  String _bandTitle(DivergenceBand band) => switch (band) {
        DivergenceBand.consensus => 'Consensus',
        DivergenceBand.regionalShift => 'Regional Shift',
        DivergenceBand.majorSplit => 'Major Split',
      };

  Color _bandColor(DivergenceBand band) => switch (band) {
        DivergenceBand.consensus => theme.ok,
        DivergenceBand.regionalShift => theme.accent,
        DivergenceBand.majorSplit => theme.danger,
      };

  @override
  Widget build(BuildContext context) {
    final lattice = SolexaStore.computeDivergenceLattice(diff);
    final bandCol = _bandColor(diff.divergenceBand);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Divergence Reactor & Lattice',
                      style: TextStyle(color: theme.ink, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${diff.stageName} · ${lattice.nodes.length} nodes · ${lattice.links.length} chords',
                      style: TextStyle(color: theme.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Text(
                _bandTitle(diff.divergenceBand),
                style: TextStyle(color: bandCol, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 210,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onTapUp: (details) {
                    if (onSelectNodeId == null || lattice.nodes.isEmpty) return;
                    final size = Size(constraints.maxWidth, 210);
                    final cx = size.width / 2;
                    final cy = size.height / 2;
                    final count = lattice.nodes.length;
                    for (int i = 0; i < count; i++) {
                      final n = lattice.nodes[i];
                      final angle = (i / count) * math.pi * 2 - math.pi / 2;
                      final radius = 44.0 + n.drift * 42.0;
                      final nx = cx + math.cos(angle) * radius;
                      final ny = cy + math.sin(angle) * radius;
                      final dx = details.localPosition.dx - nx;
                      final dy = details.localPosition.dy - ny;
                      if (dx * dx + dy * dy <= 324) {
                        onSelectNodeId!(n.nodeId);
                        break;
                      }
                    }
                  },
                  child: CustomPaint(
                    painter: _ReactorPainter(
                      theme: theme,
                      diff: diff,
                      lattice: lattice,
                      selectedNodeId: selectedNodeId,
                      bandColor: bandCol,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            diff.summary,
            style: TextStyle(color: theme.muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _ReactorPainter extends CustomPainter {
  const _ReactorPainter({
    required this.theme,
    required this.diff,
    required this.lattice,
    required this.selectedNodeId,
    required this.bandColor,
  });

  final SolexaTheme theme;
  final RealityDiffReport diff;
  final LatticeGraph lattice;
  final String? selectedNodeId;
  final Color bandColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    const segments = 60;
    const arcRadius = 96.0;
    const rMin = 44.0;
    const rMax = 82.0;

    // Guide orbits
    canvas.drawCircle(
      Offset(cx, cy),
      rMin,
      Paint()
        ..color = theme.line.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      rMax,
      Paint()
        ..color = theme.line.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    final lit = ((diff.divergenceScore / 100.0) * segments).round();
    for (int i = 0; i < segments; i++) {
      final angleDeg = -135.0 + (i / (segments - 1)) * 270.0;
      final rad = (angleDeg - 90.0) * math.pi / 180.0;
      final x1 = cx + math.cos(rad) * (arcRadius - 7);
      final y1 = cy + math.sin(rad) * (arcRadius - 7);
      final x2 = cx + math.cos(rad) * arcRadius;
      final y2 = cy + math.sin(rad) * arcRadius;
      final isLit = i < lit;
      final segCol = i < segments * 0.31
          ? theme.ok
          : i < segments * 0.66
              ? theme.accent
              : theme.danger;
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = (isLit ? segCol : theme.line).withValues(alpha: isLit ? 0.95 : 0.35)
          ..strokeWidth = isLit ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    final count = math.max(1, lattice.nodes.length);
    final posByCode = <String, Offset>{};
    for (int i = 0; i < lattice.nodes.length; i++) {
      final n = lattice.nodes[i];
      final angle = (i / count) * math.pi * 2 - math.pi / 2;
      final radius = rMin + n.drift * (rMax - rMin);
      posByCode[n.code] = Offset(cx + math.cos(angle) * radius, cy + math.sin(angle) * radius);
    }

    for (final link in lattice.links) {
      final pa = posByCode[link.a];
      final pb = posByCode[link.b];
      if (pa == null || pb == null) continue;
      final col = switch (link.kind) {
        LatticeLinkKind.sync => theme.ok,
        LatticeLinkKind.drift => theme.accent,
        LatticeLinkKind.split => theme.danger,
      };
      canvas.drawLine(
        pa,
        pb,
        Paint()
          ..color = col.withValues(alpha: 0.52)
          ..strokeWidth = link.kind == LatticeLinkKind.sync ? 1.3 : 0.9,
      );
    }

    // Center dial
    canvas.drawCircle(Offset(cx, cy), 30, Paint()..color = theme.bg);
    canvas.drawCircle(
      Offset(cx, cy),
      30,
      Paint()
        ..color = theme.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final tpScore = TextPainter(
      text: TextSpan(
        text: '${diff.divergenceScore}',
        style: TextStyle(color: bandColor, fontSize: 20, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpScore.paint(canvas, Offset(cx - tpScore.width / 2, cy - tpScore.height / 2 - 4));

    final tpSub = TextPainter(
      text: TextSpan(
        text: 'DIVERGENCE',
        style: TextStyle(color: theme.muted, fontSize: 7.5, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpSub.paint(canvas, Offset(cx - tpSub.width / 2, cy + 8));

    // Nodes
    for (final n in lattice.nodes) {
      final p = posByCode[n.code]!;
      final selected = selectedNodeId == n.nodeId;
      final col = (n.dead || n.sentiment == RegionSentiment.negative)
          ? theme.danger
          : n.sentiment == RegionSentiment.positive
              ? theme.ok
              : theme.accent;
      canvas.drawCircle(p, selected ? 7 : 5, Paint()..color = theme.panel);
      canvas.drawCircle(
        p,
        selected ? 7 : 5,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.0 : 1.5,
      );
      canvas.drawCircle(p, 2.2, Paint()..color = col);

      final tpCode = TextPainter(
        text: TextSpan(
          text: n.code,
          style: TextStyle(
            color: selected ? theme.ink : theme.muted,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tpCode.paint(canvas, Offset(p.dx - tpCode.width / 2, p.dy - 17));
    }
  }

  @override
  bool shouldRepaint(covariant _ReactorPainter oldDelegate) =>
      oldDelegate.diff.divergenceScore != diff.divergenceScore ||
      oldDelegate.diff.stage != diff.stage ||
      oldDelegate.selectedNodeId != selectedNodeId ||
      oldDelegate.theme.id != theme.id;
}

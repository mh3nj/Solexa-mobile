import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/solexa_models.dart';
import '../theme/solexa_theme.dart';
import 'world_borders_data.dart';

const List<double> _zoomSteps = [1.0, 1.6, 2.3];

class EarthGraph3D extends StatefulWidget {
  const EarthGraph3D({
    super.key,
    required this.theme,
    required this.graph,
    this.selectedNodeId,
    this.onSelectNodeId,
    this.height = 240,
  });

  final SolexaTheme theme;
  final GeoGraphData graph;
  final String? selectedNodeId;
  final ValueChanged<String>? onSelectNodeId;
  final double height;

  @override
  State<EarthGraph3D> createState() => _EarthGraph3DState();
}

class _EarthGraph3DState extends State<EarthGraph3D> {
  double _yaw = 0.55;
  double _pitch = 0.32;
  int _zoomIndex = 0;
  bool _tourActive = false;
  Timer? _tourTimer;
  late GeoNode _selectedNode;

  double get _zoom => _zoomSteps[_zoomIndex];

  @override
  void initState() {
    super.initState();
    _selectedNode = widget.graph.nodes
            .where((n) => n.id == widget.selectedNodeId)
            .firstOrNull ??
        widget.graph.nodes.first;
  }

  @override
  void dispose() {
    _tourTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant EarthGraph3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedNodeId != null &&
        widget.selectedNodeId != oldWidget.selectedNodeId) {
      final hit = widget.graph.nodes
          .where((n) => n.id == widget.selectedNodeId)
          .firstOrNull;
      if (hit != null) {
        _focusNode(hit, notify: false);
      }
    } else if (oldWidget.graph != widget.graph && widget.graph.nodes.isNotEmpty) {
      _selectedNode = widget.graph.nodes.first;
    }
  }

  void _cycleZoom() {
    setState(() {
      _zoomIndex = (_zoomIndex + 1) % _zoomSteps.length;
    });
  }

  void _toggleTour() {
    setState(() {
      _tourActive = !_tourActive;
      _tourTimer?.cancel();
      if (_tourActive && widget.graph.nodes.length > 1) {
        _tourTimer = Timer.periodic(const Duration(seconds: 3), (_) {
          if (!mounted) return;
          final idx = widget.graph.nodes.indexWhere((n) => n.id == _selectedNode.id);
          final next = widget.graph.nodes[(idx + 1) % widget.graph.nodes.length];
          _focusNode(next);
        });
      }
    });
  }

  void _focusNode(GeoNode node, {bool notify = true}) {
    setState(() {
      _selectedNode = node;
      _yaw = (-node.lon * math.pi) / 180.0 + math.pi * 0.5;
      _pitch = (node.lat * math.pi) / 360.0;
    });
    if (notify) {
      widget.onSelectNodeId?.call(node.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final zoomLabel = _zoom == 1.0 ? '1x' : '${_zoom.toStringAsFixed(1)}x';
    return Container(
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: t.panel.withValues(alpha: 0.8),
              border: Border(bottom: BorderSide(color: t.line)),
            ),
            child: Row(
              children: [
                Icon(Icons.public, size: 15, color: t.accent),
                const SizedBox(width: 6),
                Text(
                  '3D Earth Graph',
                  style: TextStyle(color: t.ink, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _cycleZoom,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: t.line),
                    ),
                    child: Text(
                      zoomLabel,
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _toggleTour,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: _tourActive ? t.accent : t.line),
                    ),
                    child: Text(
                      _tourActive ? 'Tour On' : 'Tour',
                      style: TextStyle(
                        color: _tourActive ? t.accent : t.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.graph.nodes.length} nodes',
                  style: TextStyle(color: t.ok, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          GestureDetector(
            onPanUpdate: (details) {
              if (_tourActive) {
                _tourTimer?.cancel();
                _tourActive = false;
              }
              setState(() {
                _yaw += details.delta.dx * 0.012;
                _pitch = (_pitch + details.delta.dy * 0.012).clamp(-0.9, 0.9);
              });
            },
            child: SizedBox(
              width: double.infinity,
              height: widget.height,
              child: CustomPaint(
                painter: _EarthGlobePainter(
                  theme: t,
                  graph: widget.graph,
                  yaw: _yaw,
                  pitch: _pitch,
                  zoom: _zoom,
                  selectedId: _selectedNode.id,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: t.panel.withValues(alpha: 0.72),
              border: Border(top: BorderSide(color: t.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selectedNode.label} · ${_selectedNode.region}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: t.ink, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _selectedNode.detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: t.muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: widget.graph.nodes.take(4).map((node) {
                    final active = node.id == _selectedNode.id;
                    final col = node.status == 'established'
                        ? t.ok
                        : node.status == 'disputed'
                            ? t.danger
                            : t.accent;
                    return GestureDetector(
                      onTap: () => _focusNode(node),
                      child: Container(
                        margin: const EdgeInsets.only(left: 5),
                        width: active ? 11 : 9,
                        height: active ? 11 : 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: col.withValues(alpha: active ? 1.0 : 0.6),
                          border: active ? Border.all(color: t.ink, width: 1.5) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EarthGlobePainter extends CustomPainter {
  const _EarthGlobePainter({
    required this.theme,
    required this.graph,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.selectedId,
  });

  final SolexaTheme theme;
  final GeoGraphData graph;
  final double yaw;
  final double pitch;
  final double zoom;
  final String selectedId;

  ({double x, double y, double z}) _project(
    double lat,
    double lon,
    double radius,
    double cx,
    double cy,
  ) {
    final phi = (90.0 - lat) * (math.pi / 180.0);
    final theta = (lon + 180.0) * (math.pi / 180.0);
    final x0 = -math.sin(phi) * math.cos(theta);
    final z0 = math.sin(phi) * math.sin(theta);
    final y0 = math.cos(phi);

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    final x1 = x0 * cosY - z0 * sinY;
    final z1 = x0 * sinY + z0 * cosY;
    final y2 = y0 * cosP - z1 * sinP;
    final z2 = y0 * sinP + z1 * cosP;
    return (x: cx + x1 * radius, y: cy - y2 * radius, z: z2);
  }

  void _paintPolylines(
    Canvas canvas,
    List<List<double>> polylines,
    double radius,
    double cx,
    double cy,
    Paint paint,
  ) {
    final path = Path();
    for (final poly in polylines) {
      if (poly.length < 4) continue;
      bool prevVis = false;
      double prevX = 0;
      double prevY = 0;
      double prevZ = 0;
      for (int i = 0; i < poly.length; i += 2) {
        final p = _project(poly[i + 1], poly[i], radius, cx, cy);
        final vis = p.z >= -0.015;
        if (i > 0) {
          if (prevVis && vis) {
            path.lineTo(p.x, p.y);
          } else if (prevVis && !vis) {
            final denom = prevZ - p.z;
            final t = denom.abs() > 1e-6 ? prevZ / denom : 0.0;
            path.lineTo(prevX + (p.x - prevX) * t, prevY + (p.y - prevY) * t);
          } else if (!prevVis && vis) {
            final denom = p.z - prevZ;
            final t = denom.abs() > 1e-6 ? -prevZ / denom : 0.0;
            path.moveTo(prevX + (p.x - prevX) * t, prevY + (p.y - prevY) * t);
            path.lineTo(p.x, p.y);
          }
        } else if (vis) {
          path.moveTo(p.x, p.y);
        }
        prevVis = vis;
        prevX = p.x;
        prevY = p.y;
        prevZ = p.z;
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(size.width, size.height) * 0.42 * zoom;

    // Atmospheric Fresnel Glow
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          theme.accent.withValues(alpha: 0.24),
          theme.ok.withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.65, 0.85, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius * 1.25));
    canvas.drawCircle(Offset(cx, cy), radius * 1.25, haloPaint);

    // Sphere Body
    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        colors: [theme.panel, theme.bg],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius));
    canvas.drawCircle(Offset(cx, cy), radius, spherePaint);

    // Clip to sphere interior
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: radius)));

    final gratPaint = Paint()
      ..color = theme.line.withValues(alpha: 0.5)
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;

    for (double lat = -60; lat <= 60; lat += 30) {
      final path = Path();
      bool started = false;
      for (double lon = -180; lon <= 180; lon += 10) {
        final p = _project(lat, lon, radius, cx, cy);
        if (p.z > -0.02) {
          if (!started) {
            path.moveTo(p.x, p.y);
            started = true;
          } else {
            path.lineTo(p.x, p.y);
          }
        } else {
          started = false;
        }
      }
      canvas.drawPath(path, gratPaint);
    }

    // Natural Earth 1:50m Coastlines across all 241 countries & territories
    final coastPaint = Paint()
      ..color = theme.accent.withValues(alpha: 0.82)
      ..strokeWidth = zoom > 1.2 ? 1.1 : 0.9
      ..style = PaintingStyle.stroke;
    _paintPolylines(canvas, worldCoastlines50m, radius, cx, cy, coastPaint);

    // Exact international political borders
    final borderPaint = Paint()
      ..color = theme.ink.withValues(alpha: 0.54)
      ..strokeWidth = zoom > 1.2 ? 0.95 : 0.75
      ..style = PaintingStyle.stroke;
    _paintPolylines(canvas, worldCountryBorders50m, radius, cx, cy, borderPaint);

    canvas.restore();

    // Rim outline
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = theme.accent.withValues(alpha: 0.55)
        ..strokeWidth = 1.25
        ..style = PaintingStyle.stroke,
    );

    // Project Nodes & Geodesic Arcs
    final posMap = <String, ({double x, double y, double z})>{};
    for (final n in graph.nodes) {
      posMap[n.id] = _project(n.lat, n.lon, radius * 1.03, cx, cy);
    }

    for (final arc in graph.arcs) {
      final a = posMap[arc.fromId];
      final b = posMap[arc.toId];
      if (a == null || b == null || (a.z < 0 && b.z < 0)) continue;
      final midX = (a.x + b.x) / 2;
      final midY = (a.y + b.y) / 2 - 22;
      final col = switch (arc.kind) {
        GeoArcKind.contradiction => theme.danger,
        GeoArcKind.sync => theme.accent,
        GeoArcKind.corroboration => theme.ok,
      };
      final arcPath = Path()
        ..moveTo(a.x, a.y)
        ..quadraticBezierTo(midX, midY, b.x, b.y);
      canvas.drawPath(
        arcPath,
        Paint()
          ..color = col
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
    }

    for (final n in graph.nodes) {
      final p = posMap[n.id]!;
      if (p.z < -0.05) continue;
      final isSel = n.id == selectedId;
      final col = n.status == 'established'
          ? theme.ok
          : n.status == 'disputed'
              ? theme.danger
              : theme.accent;
      canvas.drawCircle(Offset(p.x, p.y), isSel ? 5.0 : 3.5, Paint()..color = col);
      if (isSel) {
        canvas.drawCircle(
          Offset(p.x, p.y),
          9.0,
          Paint()
            ..color = theme.ink
            ..strokeWidth = 1.3
            ..style = PaintingStyle.stroke,
        );
        final crossPaint = Paint()
          ..color = col
          ..strokeWidth = 1.1;
        canvas.drawLine(Offset(p.x - 13, p.y), Offset(p.x - 7, p.y), crossPaint);
        canvas.drawLine(Offset(p.x + 7, p.y), Offset(p.x + 13, p.y), crossPaint);
        canvas.drawLine(Offset(p.x, p.y - 13), Offset(p.x, p.y - 7), crossPaint);
        canvas.drawLine(Offset(p.x, p.y + 7), Offset(p.x, p.y + 13), crossPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EarthGlobePainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.zoom != zoom ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.theme.id != theme.id;
}

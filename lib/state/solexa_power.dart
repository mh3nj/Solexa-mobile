import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/solexa_models.dart';

class MobileFieldPin {
  const MobileFieldPin({
    required this.id,
    required this.label,
    required this.region,
    required this.lat,
    required this.lon,
    required this.note,
    required this.capturedAt,
    required this.e2eeSignature,
  });

  final String id;
  final String label;
  final String region;
  final double lat;
  final double lon;
  final String note;
  final String capturedAt;
  final String e2eeSignature;
}

class CounterfactualSummary {
  const CounterfactualSummary({
    required this.quarantinedNodeIds,
    required this.baselineScore,
    required this.adjustedScore,
    required this.adjustedBand,
    required this.shiftedFindingCount,
  });

  final List<String> quarantinedNodeIds;
  final int baselineScore;
  final int adjustedScore;
  final DivergenceBand adjustedBand;
  final int shiftedFindingCount;
}

class TimelineFrame {
  const TimelineFrame({
    required this.id,
    required this.index,
    required this.label,
    required this.timestampLabel,
    required this.divergenceScore,
    required this.stage,
  });

  final String id;
  final int index;
  final String label;
  final String timestampLabel;
  final int divergenceScore;
  final int stage;
}

class ProofBundle {
  const ProofBundle({
    required this.format,
    required this.hashAlgorithm,
    required this.investigationId,
    required this.investigationName,
    required this.generatedAt,
    required this.stage,
    required this.divergenceScore,
    required this.policyCount,
    required this.modelId,
    required this.merkleRoot,
    required this.payload,
  });

  final String format;
  final String hashAlgorithm;
  final String investigationId;
  final String investigationName;
  final String generatedAt;
  final int stage;
  final int divergenceScore;
  final int policyCount;
  final String modelId;
  final String merkleRoot;
  final Map<String, dynamic> payload;

  List<Map<String, dynamic>> get nodeDigests =>
      (payload['nodeDigests'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();

  Map<String, dynamic> toJson() => {
        'format': format,
        'hashAlgorithm': hashAlgorithm,
        'investigationId': investigationId,
        'investigationName': investigationName,
        'generatedAt': generatedAt,
        'stage': stage,
        'divergenceScore': divergenceScore,
        'policyCount': policyCount,
        'modelId': modelId,
        'merkleRoot': merkleRoot,
        'payload': payload,
      };
}

String computeDeterministicHash(String input) {
  return sha256.convert(utf8.encode(input)).toString();
}

String canonicalJsonCompact(dynamic value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    final pairs = keys.map((k) => '${jsonEncode(k)}:${canonicalJsonCompact(value[k])}');
    return '{${pairs.join(',')}}';
  }
  if (value is List) {
    return '[${value.map(canonicalJsonCompact).join(',')}]';
  }
  return jsonEncode(value);
}

String canonicalNodeDigest(
  String nodeId,
  String code,
  RegionSentiment sentiment,
  String headlineFraming,
  Map<String, dynamic> rawPayload,
) {
  return computeDeterministicHash(
    'node|$nodeId|$code|${sentiment.name}|$headlineFraming|${canonicalJsonCompact(rawPayload)}',
  );
}

String computeCanonicalMerkleRoot({
  required String investigationId,
  required String investigationName,
  required int stage,
  required int divergenceScore,
  required List<Map<String, dynamic>> nodeDigests,
  required List<String> consensusPoints,
  required List<String> blindSpots,
  required List<Map<String, dynamic>> policySnapshot,
}) {
  final lines = <String>[
    'SOLEXA-PROOF-V1',
    'investigation_id:$investigationId',
    'investigation_name:$investigationName',
    'lifecycle_stage:$stage',
    'divergence_score:$divergenceScore',
  ];

  final sortedNodes = List<Map<String, dynamic>>.from(nodeDigests)
    ..sort((a, b) => (a['nodeId'] as String).compareTo(b['nodeId'] as String));
  for (final n in sortedNodes) {
    lines.add('node:${n['nodeId']}|${n['code']}|${n['digest']}');
  }

  final sortedConsensus = List<String>.from(consensusPoints)..sort();
  for (final c in sortedConsensus) {
    lines.add('consensus:$c');
  }

  final sortedBlinds = List<String>.from(blindSpots)..sort();
  for (final b in sortedBlinds) {
    lines.add('blind_spot:$b');
  }

  final sortedPolicies = List<Map<String, dynamic>>.from(policySnapshot)
    ..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
  for (final p in sortedPolicies) {
    lines.add('policy:${p['id']}:${p['enabled']}:${p['action']}');
  }

  return computeDeterministicHash(lines.join('\n'));
}

CounterfactualSummary simulateCounterfactual(
  Investigation inv,
  RealityDiffReport diff,
  List<String> quarantinedNodeIds,
) {
  final qSet = quarantinedNodeIds.toSet();
  final removedNeg = diff.regionBreakdowns
      .where((r) =>
          qSet.contains(r.nodeId) &&
          (r.sentiment == RegionSentiment.negative ||
              r.sentiment == RegionSentiment.blocked ||
              r.sentiment == RegionSentiment.skeptical))
      .length;
  final removedPos = diff.regionBreakdowns
      .where((r) => qSet.contains(r.nodeId) && r.sentiment == RegionSentiment.positive)
      .length;

  final delta = removedPos * 9 - removedNeg * 14;
  final adjustedScore = quarantinedNodeIds.isEmpty
      ? diff.divergenceScore
      : (diff.divergenceScore + delta).clamp(6, 96);

  int shifted = 0;
  for (final f in inv.findings) {
    if (removedPos >= 1 &&
        (f.confidence == FindingConfidence.established ||
            f.confidence == FindingConfidence.probable)) {
      shifted++;
    }
  }

  final band = adjustedScore <= 30
      ? DivergenceBand.consensus
      : adjustedScore <= 65
          ? DivergenceBand.regionalShift
          : DivergenceBand.majorSplit;

  return CounterfactualSummary(
    quarantinedNodeIds: quarantinedNodeIds,
    baselineScore: diff.divergenceScore,
    adjustedScore: adjustedScore,
    adjustedBand: band,
    shiftedFindingCount: shifted,
  );
}

List<TimelineFrame> getTimelineFrames(Investigation? inv) {
  if (inv == null) return const [];
  return [
    TimelineFrame(
      id: 't-live',
      index: 0,
      label: inv.findings.isNotEmpty
          ? 'T1 · Attributed Evidence Analysis'
          : 'T0 · Investigation Initialized',
      timestampLabel: inv.lastActivity,
      divergenceScore: inv.contradictions.length * 32,
      stage: (inv.pipelineStage ?? 0).clamp(0, 3),
    ),
  ];
}

ProofBundle buildProofBundle(
  Investigation inv,
  RealityDiffReport diff,
  List<SourcePolicyRule> rules, {
  String? generatedAtIso,
}) {
  final nodeDigests = diff.regionBreakdowns
      .map((r) => <String, dynamic>{
            'nodeId': r.nodeId,
            'code': r.code,
            'digest': canonicalNodeDigest(
              r.nodeId,
              r.code,
              r.sentiment,
              r.headlineFraming,
              r.rawPayload,
            ),
          })
      .toList();

  final consensusPoints = diff.globalConsensus.map((c) => c.point).toList();
  final blindSpots = diff.regionalBlindSpots.map((b) => b.point).toList();
  final policySnapshot = rules
      .map((p) => <String, dynamic>{
            'id': p.id,
            'action': p.action.name,
            'enabled': p.enabled,
          })
      .toList();

  final merkleRoot = computeCanonicalMerkleRoot(
    investigationId: inv.id,
    investigationName: inv.name,
    stage: diff.stage,
    divergenceScore: diff.divergenceScore,
    nodeDigests: nodeDigests,
    consensusPoints: consensusPoints,
    blindSpots: blindSpots,
    policySnapshot: policySnapshot,
  );

  return ProofBundle(
    format: 'solexa-proof-v1',
    hashAlgorithm: 'sha256',
    investigationId: inv.id,
    investigationName: inv.name,
    generatedAt: generatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
    stage: diff.stage,
    divergenceScore: diff.divergenceScore,
    policyCount: rules.length,
    modelId: inv.modelId,
    merkleRoot: merkleRoot,
    payload: {
      'findingsCount': inv.findings.length,
      'consensusPoints': consensusPoints,
      'blindSpots': blindSpots,
      'nodeDigests': nodeDigests,
      'policySnapshot': policySnapshot,
    },
  );
}

bool verifyProofBundleJson(String rawJson) {
  try {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    if (map['format'] != 'solexa-proof-v1') return false;
    final payload = map['payload'] as Map<String, dynamic>?;
    if (payload == null) return false;
    final nodeDigests = (payload['nodeDigests'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final consensusPoints =
        (payload['consensusPoints'] as List<dynamic>? ?? const []).cast<String>();
    final blindSpots =
        (payload['blindSpots'] as List<dynamic>? ?? const []).cast<String>();
    final policySnapshot = (payload['policySnapshot'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    final recomputed = computeCanonicalMerkleRoot(
      investigationId: map['investigationId'] as String,
      investigationName: map['investigationName'] as String,
      stage: map['stage'] as int,
      divergenceScore: map['divergenceScore'] as int,
      nodeDigests: nodeDigests,
      consensusPoints: consensusPoints,
      blindSpots: blindSpots,
      policySnapshot: policySnapshot,
    );
    return recomputed == map['merkleRoot'];
  } catch (_) {
    return false;
  }
}

GeoGraphData mergeMobilePinsIntoGraph(GeoGraphData base, List<MobileFieldPin> pins) {
  if (pins.isEmpty) return base;
  final hubId = base.nodes.isNotEmpty ? base.nodes.first.id : 'node-desktop-hub';
  final pinNodes = pins
      .map((p) => GeoNode(
            id: p.id,
            label: p.label,
            region: p.region,
            lat: p.lat,
            lon: p.lon,
            kind: GeoNodeKind.mobile,
            status: 'probable',
            detail: 'Mobile E2EE Field Capture · ${p.note}',
            confidenceScore: 84,
          ))
      .toList();
  final pinArcs = pins.asMap().entries.map((e) {
    final idx = e.key;
    final p = e.value;
    return GeoArc(
      id: 'arc-pin-${p.id}-$idx',
      fromId: hubId,
      toId: p.id,
      kind: GeoArcKind.sync,
      label: 'E2EE mobile field relay: ${p.label}',
    );
  }).toList();
  return GeoGraphData(
    nodes: [...base.nodes, ...pinNodes],
    arcs: [...base.arcs, ...pinArcs],
  );
}

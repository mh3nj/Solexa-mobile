import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:solexa_mobile/models/solexa_models.dart';
import 'package:solexa_mobile/state/solexa_power.dart';
import 'package:solexa_mobile/state/solexa_store.dart';
import 'package:solexa_mobile/theme/mh3nj_themes.dart';
import 'package:solexa_mobile/theme/solexa_theme.dart';

void main() {
  test('allBuiltinThemes includes SOLEXA Graphite plus all 34 mh3nj-themes', () {
    expect(allBuiltinThemes.length, 35);
    expect(allBuiltinThemes.first.id, 'solexa-graphite');
  });

  test('parseThemeJson imports VS Code mh3nj theme format', () {
    const sample = '''
    {
      "name": "Firouzeh Light",
      "type": "light",
      "colors": {
        "editor.background": "#daeeed",
        "sideBar.background": "#d0e8e8",
        "editor.foreground": "#081716",
        "activityBarBadge.background": "#c03820"
      }
    }
    ''';
    final (theme, error) = parseThemeJson(sample);
    expect(error, isNull);
    expect(theme, isNotNull);
    expect(theme!.bgHex, '#daeeed');
    expect(theme.accentHex, '#c03820');
    expect(theme.kind, ThemeKind.light);
  });

  test('SolexaStore starts empty with honest empty-state graphs and reports', () {
    final store = SolexaStore();
    expect(store.investigations, isEmpty);
    expect(store.sources, isEmpty);
    expect(store.policyRules, isEmpty);
    expect(store.activity, isEmpty);
    expect(store.extensions, isEmpty);
    expect(store.models, isEmpty);

    expect(store.getGeoGraph(null).nodes, isEmpty);
    expect(store.getGeoGraph(null).arcs, isEmpty);
    final emptyDiff = store.getRealityDiff(null);
    expect(emptyDiff.regionBreakdowns, isEmpty);
    expect(emptyDiff.divergenceScore, 0);
    expect(emptyDiff.globalConsensus, isEmpty);
    expect(getTimelineFrames(null), isEmpty);
  });

  test('SolexaStore manages unexecuted creation, local ingestion, deterministic analysis, and policy precedence', () {
    final store = SolexaStore();
    store.addPolicyRule(
      label: 'Allow national lab',
      pattern: 'nist.gov',
      action: PolicyAction.allow,
    );
    final created = store.createInvestigation(
      name: 'Mobile Policy Check',
      objective: 'Verify mobile precedence matches desktop.',
    );
    expect(created.status, InvestigationStatus.running);
    expect(created.executionMode, ExecutionMode.unexecuted);
    expect(created.findings, isEmpty);

    // Before ingestion, RealityDiff refuses to emit fabricated nodes
    final unexecDiff = store.getRealityDiff(created);
    expect(unexecDiff.divergenceScore, 0);
    expect(unexecDiff.regionBreakdowns.length, 1);
    expect(unexecDiff.regionBreakdowns.first.code, 'LOCAL');

    // Ingest two admissible sources and run deterministic analysis
    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Primary Spec A',
      domain: 'csrc.nist.gov',
      content: 'Cryptographic SHA-256 verification establishes 100% reproducible audit trails.',
    );
    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Audit Spec B',
      domain: 'standards.org',
      content: 'Independent SHA-256 verification confirms 95% audit replay coverage.',
    );
    final analyzed = store.runDeterministicAnalysis(created.id)!;
    expect(analyzed.executionMode, ExecutionMode.offlineDeterministic);
    expect(analyzed.findings.length, 2);
    expect(analyzed.findings.any((f) => f.confidence == FindingConfidence.established), isTrue);
    expect(analyzed.contradictions, isNotEmpty);

    final diff = store.getRealityDiff(analyzed);
    expect(diff.regionBreakdowns.length, 2);
    expect(diff.divergenceScore, greaterThan(0));

    store.transitionInvestigation(created.id, InvestigationStatus.completed);
    expect(store.investigations.first.progress, 100);

    final (action, rule) = store.evaluateSource('https://csrc.nist.gov/spec');
    expect(action, PolicyAction.allow);
    expect(rule?.pattern, 'nist.gov');
  });

  test('SolexaStore saves, applies, and deletes custom themes', () {
    final store = SolexaStore();
    final custom = solexaGraphiteTheme.copyWith(
      id: 'custom-mobile-1',
      name: 'Mobile Custom',
      builtin: false,
      accentHex: '#ef8093',
    );
    store.saveCustomTheme(custom, andApply: true);
    expect(store.activeTheme.id, 'custom-mobile-1');

    store.deleteCustomTheme('custom-mobile-1');
    expect(store.activeTheme.id, 'solexa-graphite');
  });

  test('SolexaStore builds geo graph only from real investigations and sources', () {
    final store = SolexaStore();
    final created = store.createInvestigation(
      name: 'Graph Check',
      objective: 'Verify real source nodes.',
    );
    final emptyGraph = store.getGeoGraph(created);
    expect(emptyGraph.nodes.length, 1);
    expect(emptyGraph.nodes.first.status, 'unexecuted');
    expect(emptyGraph.arcs, isEmpty);

    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Primary Spec',
      domain: 'nist.gov',
      content: 'Cryptographic SHA-256 verification establishes reproducible audit trails.',
    );
    final graph = store.getGeoGraph(created);
    expect(graph.nodes.length, 2);
    expect(graph.arcs.length, 1);
    final ids = graph.nodes.map((n) => n.id).toSet();
    for (final arc in graph.arcs) {
      expect(ids.contains(arc.fromId), isTrue);
      expect(ids.contains(arc.toId), isTrue);
    }
  });

  test('SolexaStore maps divergence bands and computes lattice values from real sources', () {
    expect(SolexaStore.bandForScore(18), DivergenceBand.consensus);
    expect(SolexaStore.bandForScore(44), DivergenceBand.regionalShift);
    expect(SolexaStore.bandForScore(72), DivergenceBand.majorSplit);

    final store = SolexaStore();
    store.addPolicyRule(
      label: 'Flag mirrors',
      pattern: 'mirror.example',
      action: PolicyAction.flag,
    );
    final created = store.createInvestigation(
      name: 'Lattice Check',
      objective: 'Verify lattice from real sources.',
    );
    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Primary Spec',
      domain: 'nist.gov',
      content: 'Cryptographic SHA-256 verification establishes 100% reproducible audit trails.',
    );
    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Mirror Note',
      domain: 'mirror.example',
      content: 'Mirror note omits 100% of verification metadata.',
    );
    final analyzed = store.runDeterministicAnalysis(created.id)!;
    final diff = store.getRealityDiff(analyzed);
    expect(diff.regionBreakdowns.length, 2);

    final lattice = SolexaStore.computeDivergenceLattice(diff);
    expect(lattice.nodes.length, 2);
    final positive = lattice.nodes.firstWhere((n) => n.sentiment == RegionSentiment.positive);
    final skeptical = lattice.nodes.firstWhere((n) => n.sentiment == RegionSentiment.skeptical);
    expect(positive.align, greaterThan(skeptical.align));
    expect(skeptical.drift, greaterThan(positive.drift));
  });

  test('SolexaPower simulates counterfactual quarantine, seals real SHA-256 SOLEXA-PROOF-V1, and merges mobile pins', () {
    final store = SolexaStore();
    store.addPolicyRule(
      label: 'Flag mirrors',
      pattern: 'mirror.example',
      action: PolicyAction.flag,
    );
    final created = store.createInvestigation(
      name: 'Proof Check',
      objective: 'Verify proof bundle over real evidence.',
    );
    final flagged = store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Mirror Report',
      domain: 'mirror.example',
      content: 'Mirror report claims 420% verification speedup without metadata.',
    );
    store.ingestLocalDocument(
      investigationId: created.id,
      title: 'Primary Spec',
      domain: 'nist.gov',
      content: 'Cryptographic SHA-256 verification establishes 100% reproducible audit trails.',
    );
    final inv = store.runDeterministicAnalysis(created.id)!;
    final diff = store.getRealityDiff(inv);

    final flaggedNodeId = 'node-src-${flagged.id}';
    final sim = simulateCounterfactual(inv, diff, [flaggedNodeId]);
    expect(sim.adjustedScore, lessThan(sim.baselineScore));

    final positiveNodeId = diff.regionBreakdowns
        .firstWhere((r) => r.sentiment == RegionSentiment.positive)
        .nodeId;
    final simPositive = simulateCounterfactual(inv, diff, [positiveNodeId]);
    expect(simPositive.shiftedFindingCount, greaterThan(0));
    expect(getTimelineFrames(inv).length, 1);

    final proof = buildProofBundle(inv, diff, store.policyRules);
    expect(proof.hashAlgorithm, 'sha256');
    expect(proof.merkleRoot.length, 64);

    final raw = jsonEncode(proof.toJson());
    expect(verifyProofBundleJson(raw), isTrue);

    final tampered = raw.replaceFirst(
      '"divergenceScore":${proof.divergenceScore}',
      '"divergenceScore":${proof.divergenceScore + 1}',
    );
    expect(verifyProofBundleJson(tampered), isFalse);

    final syncRaw = store.exportSyncBundleJson();
    expect(syncRaw.contains('solexa-sync-v1'), isTrue);

    store.addMobileFieldPin(
      label: 'Geneva Pin',
      region: 'Geneva, CH',
      lat: 46.2,
      lon: 6.14,
      note: 'Verified sensor.',
    );
    final withPin = store.getGeoGraph(inv);
    expect(withPin.nodes.any((n) => n.label == 'Geneva Pin'), isTrue);
  });
}

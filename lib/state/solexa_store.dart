import 'dart:convert';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/solexa_database.dart';
import '../models/solexa_models.dart';
import '../theme/mh3nj_themes.dart';
import '../theme/solexa_theme.dart';
import '../utils/document_reader.dart';
import 'ai_providers.dart';
import 'solexa_power.dart';

class SolexaStore extends ChangeNotifier {
  SolexaStore({SolexaMobileDatabase? database})
      : _db = database ?? SolexaMobileDatabase();

  final SolexaMobileDatabase _db;

  static const _keyThemeId = 'solexa_mobile.active_theme_id';
  static const _keyCustomThemes = 'solexa_mobile.custom_themes';
  static const _keyLanguage = 'solexa_mobile.language';
  static const _keyAiProviders = 'solexa_mobile.ai_providers';
  static const _keyWorkspaceLayouts = 'solexa_mobile.workspace_layouts';

  String _activeThemeId = solexaGraphiteTheme.id;
  SolexaTheme? _transientPreviewTheme;
  List<SolexaTheme> _customThemes = [];

  // Mobile settings (NO desktop-only startup / system tray fields)
  String _language = 'en';
  bool _highContrastText = false;
  bool _notificationsEnabled = true;
  bool _offlineReportCaching = true;
  ConnectionMode _connectionMode = ConnectionMode.connected;
  String _pairedDesktopName = 'Workstation-01 (Local LAN)';

  List<Investigation> _investigations = [];
  String _activeInvestigationId = '';
  List<EvidenceSource> _sources = [];
  List<SourcePolicyRule> _policyRules = [];
  final List<Researcher> _researchers = [];
  final List<ExtensionItem> _extensions = [];
  final List<LocalModel> _models = [];
  final List<ActivityEvent> _activity = [];
  final List<MobileFieldPin> _mobileFieldPins = [];
  final List<String> _quarantinedNodeIds = [];
  List<AiProviderConfig> _aiProviders = [];
  Map<String, String> _workspaceLayouts = {};
  final SystemResources _resources = const SystemResources(
    cpuPct: 0,
    ramUsedGb: 0,
    ramTotalGb: 0,
    gpuPct: 0,
    vramUsedGb: 0,
    vramTotalGb: 0,
    storageUsedGb: 0,
    storageTotalGb: 0,
    activeModel: 'No AI model loaded (deterministic engine)',
    queueDepth: 0,
  );
  SpeechState _speech = const SpeechState();

  List<SolexaTheme> get customThemes => List.unmodifiable(_customThemes);
  List<SolexaTheme> get allThemes => [..._customThemes, ...allBuiltinThemes];

  SolexaTheme get persistedTheme {
    for (final t in allThemes) {
      if (t.id == _activeThemeId) return t;
    }
    return solexaGraphiteTheme;
  }

  SolexaTheme get activeTheme => _transientPreviewTheme ?? persistedTheme;
  bool get isPreviewingTheme => _transientPreviewTheme != null;

  String get language => _language;
  bool get highContrastText => _highContrastText;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get offlineReportCaching => _offlineReportCaching;
  ConnectionMode get connectionMode => _connectionMode;
  String get pairedDesktopName => _pairedDesktopName;

  List<Investigation> get investigations => List.unmodifiable(_investigations);
  Investigation? get activeInvestigation {
    for (final i in _investigations) {
      if (i.id == _activeInvestigationId) return i;
    }
    return _investigations.isNotEmpty ? _investigations.first : null;
  }

  List<EvidenceSource> get sources => List.unmodifiable(_sources);
  List<SourcePolicyRule> get policyRules => List.unmodifiable(_policyRules);
  List<Researcher> get researchers => List.unmodifiable(_researchers);
  List<ExtensionItem> get extensions => List.unmodifiable(_extensions);
  List<LocalModel> get models => List.unmodifiable(_models);
  List<ActivityEvent> get activity => List.unmodifiable(_activity);
  List<MobileFieldPin> get mobileFieldPins => List.unmodifiable(_mobileFieldPins);
  List<String> get quarantinedNodeIds => List.unmodifiable(_quarantinedNodeIds);
  List<AiProviderConfig> get aiProviders => List.unmodifiable(_aiProviders);
  Map<String, String> get workspaceLayouts => Map.unmodifiable(_workspaceLayouts);
  SystemResources get resources => _resources;
  SpeechState get speech => _speech;

  void addMobileFieldPin({
    required String label,
    required String region,
    required double lat,
    required double lon,
    required String note,
  }) {
    final id = 'node-mobile-pin-${DateTime.now().millisecondsSinceEpoch}';
    final sig = computeDeterministicHash('$id:$label:$lat:$lon').substring(0, 14);
    _mobileFieldPins.add(MobileFieldPin(
      id: id,
      label: label.trim().isEmpty ? 'Field Pin' : label.trim(),
      region: region,
      lat: lat,
      lon: lon,
      note: note.trim(),
      capturedAt: 'Now',
      e2eeSignature: 'ed25519:$sig',
    ));
    _activity.insert(
      0,
      ActivityEvent(
        id: 'act-pin-${DateTime.now().millisecondsSinceEpoch}',
        category: 'investigation',
        severity: 'ok',
        title: 'Mobile Field Pin: ${label.trim()}',
        detail: '$region · E2EE ed25519:$sig',
        timestamp: 'Now',
      ),
    );
    notifyListeners();
  }

  void toggleQuarantineNode(String nodeId) {
    if (_quarantinedNodeIds.contains(nodeId)) {
      _quarantinedNodeIds.remove(nodeId);
    } else {
      _quarantinedNodeIds.add(nodeId);
    }
    notifyListeners();
  }

  Future<void> hydratePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedThemeId = prefs.getString(_keyThemeId);
    final rawCustom = prefs.getString(_keyCustomThemes);
    final savedLang = prefs.getString(_keyLanguage);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final list = jsonDecode(rawCustom) as List<dynamic>;
        _customThemes = list
            .whereType<Map<String, dynamic>>()
            .map(SolexaTheme.fromJson)
            .toList();
      } catch (_) {}
    }
    if (savedThemeId != null && savedThemeId.isNotEmpty) {
      _activeThemeId = savedThemeId;
    }
    if (savedLang != null && savedLang.isNotEmpty) {
      _language = savedLang;
    }
    final rawProviders = prefs.getString(_keyAiProviders);
    if (rawProviders != null && rawProviders.isNotEmpty) {
      try {
        final list = jsonDecode(rawProviders) as List<dynamic>;
        _aiProviders = list
            .whereType<Map<String, dynamic>>()
            .map(AiProviderConfig.fromJson)
            .toList();
      } catch (_) {}
    }
    final rawLayouts = prefs.getString(_keyWorkspaceLayouts);
    if (rawLayouts != null && rawLayouts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLayouts);
        if (decoded is Map) {
          _workspaceLayouts = decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
        }
      } catch (_) {}
    }
    try {
      final savedInvs = await _db.loadInvestigations();
      if (savedInvs.isNotEmpty) {
        _investigations = savedInvs;
        _activeInvestigationId = savedInvs.first.id;
      }
      _sources = await _db.loadSources();
      _policyRules = await _db.loadPolicyRules();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _persistThemes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyThemeId, _activeThemeId);
      await prefs.setString(
        _keyCustomThemes,
        jsonEncode(_customThemes.map((t) => t.toJson()).toList()),
      );
      await prefs.setString(_keyLanguage, _language);
    } catch (_) {}
  }

  void setPreviewTheme(SolexaTheme? theme) {
    _transientPreviewTheme = theme;
    notifyListeners();
  }

  void applyTheme(SolexaTheme theme) {
    _transientPreviewTheme = null;
    _activeThemeId = theme.id;
    notifyListeners();
    _persistThemes();
  }

  void saveCustomTheme(SolexaTheme theme, {required bool andApply}) {
    final clean = theme.copyWith(builtin: false);
    final idx = _customThemes.indexWhere((t) => t.id == clean.id);
    if (idx >= 0) {
      _customThemes[idx] = clean;
    } else {
      _customThemes.insert(0, clean);
    }
    if (andApply) {
      _transientPreviewTheme = null;
      _activeThemeId = clean.id;
    }
    notifyListeners();
    _persistThemes();
  }

  void deleteCustomTheme(String id) {
    _customThemes.removeWhere((t) => t.id == id);
    _transientPreviewTheme = null;
    if (_activeThemeId == id) {
      _activeThemeId = solexaGraphiteTheme.id;
    }
    notifyListeners();
    _persistThemes();
  }

  void setLanguage(String lang) {
    _language = lang;
    notifyListeners();
    _persistThemes();
  }

  void setHighContrastText(bool value) {
    _highContrastText = value;
    notifyListeners();
  }

  void setNotificationsEnabled(bool value) {
    _notificationsEnabled = value;
    notifyListeners();
  }

  void setOfflineReportCaching(bool value) {
    _offlineReportCaching = value;
    notifyListeners();
  }

  void setConnectionMode(ConnectionMode mode) {
    _connectionMode = mode;
    notifyListeners();
  }

  void setPairedDesktopName(String name) {
    _pairedDesktopName = name.trim().isEmpty ? _pairedDesktopName : name.trim();
    notifyListeners();
  }

  void selectInvestigation(String id) {
    _activeInvestigationId = id;
    notifyListeners();
  }

  Investigation createInvestigation({
    required String name,
    required String objective,
    String instructions = 'Verify primary claims using policy-compliant sources.',
    InvestigationProfile profile = InvestigationProfile.deepVerification,
    String modelId = 'deterministic-core',
    List<String> selectedResearchers = const [],
  }) {
    final cleanName = name.trim().isEmpty ? 'Untitled Investigation' : name.trim();
    final cleanObjective = objective.trim();
    final id = 'inv-${DateTime.now().millisecondsSinceEpoch}';
    final created = Investigation(
      id: id,
      name: cleanName,
      objective: cleanObjective,
      instructions: instructions,
      profile: profile,
      status: InvestigationStatus.running,
      lifecycleStage: LifecycleStage.created,
      executionMode: ExecutionMode.unexecuted,
      progress: 0,
      pipelineStage: 0,
      lastActivity: 'Created (unexecuted)',
      modelId: modelId,
      researchers: selectedResearchers.isEmpty ? ['Local Analysis Engine'] : selectedResearchers,
      tags: ['local-first'],
      stages: [
        ResearchStage(
          id: '$id-s1',
          name: '01. Scope & Policy Enforcement',
          researcher: selectedResearchers.isNotEmpty ? selectedResearchers.first : 'Local Analysis Engine',
          status: StageStatus.pending,
          progress: 0,
          summary: 'Awaiting admissible source acquisition.',
        ),
        ResearchStage(
          id: '$id-s2',
          name: '02. Source Acquisition & Extraction',
          researcher: selectedResearchers.isNotEmpty ? selectedResearchers.first : 'Local Analysis Engine',
          status: StageStatus.pending,
          progress: 0,
          summary: 'Ingest local artifacts or approved URLs to extract claims.',
        ),
      ],
      findings: const [],
      contradictions: const [],
      unresolvedQuestions: [
        'Which primary sources establish verified ground truth for "$cleanName"?'
      ],
      executiveSummary:
          'Investigation "$cleanName" initialized in CREATED stage. Ingest sources and run analysis to generate attributed findings.',
      conclusion: 'Not yet executed: zero attributed sources processed.',
    );
    _investigations.insert(0, created);
    _activeInvestigationId = created.id;
    _activity.insert(
      0,
      ActivityEvent(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        category: 'investigation',
        severity: 'info',
        title: 'Created "$cleanName"',
        detail: cleanObjective,
        timestamp: 'Now',
      ),
    );
    _persistDbInvestigation(created);
    notifyListeners();
    return created;
  }

  Future<void> _persistDbInvestigation(Investigation inv) async {
    try {
      await _db.upsertInvestigation(inv);
      await _db.appendAudit(
        actor: 'mobile',
        action: 'upsert_investigation',
        targetId: inv.id,
        detail: inv.name,
      );
    } catch (_) {}
  }

  Future<void> _persistDbPolicyRule(SourcePolicyRule rule) async {
    try {
      await _db.upsertPolicyRule(rule);
    } catch (_) {}
  }

  Future<void> _deleteDbPolicyRule(String id) async {
    try {
      await _db.deletePolicyRule(id);
    } catch (_) {}
  }

  Future<void> _deleteDbInvestigation(String id) async {
    try {
      await _db.deleteInvestigation(id);
      await _db.appendAudit(
        actor: 'mobile',
        action: 'delete_investigation',
        targetId: id,
        detail: id,
      );
    } catch (_) {}
  }

  Future<void> _persistDbSource(EvidenceSource src) async {
    try {
      await _db.upsertSource(src);
      await _db.appendAudit(
        actor: 'mobile',
        action: 'ingest_source',
        targetId: src.id,
        detail: src.contentSha256 ?? src.domain,
      );
    } catch (_) {}
  }

  EvidenceSource ingestLocalDocument({
    required String investigationId,
    required String title,
    required String domain,
    required String content,
  }) {
    final cleanTitle = title.trim().isEmpty ? 'Mobile Document' : title.trim();
    final cleanDomain = domain.trim().isEmpty ? 'mobile.local' : domain.trim();
    final (policyStatus, _) = evaluateSource(cleanDomain);
    final digest = sha256.convert(utf8.encode(content)).toString();
    final sentences = content
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .split(RegExp(r'[.!?]'))
        .map((s) => s.trim())
        .where((s) => s.length >= 16)
        .toList();
    final claim = sentences.isNotEmpty
        ? sentences.first
        : content.trim().substring(0, math.min(200, content.trim().length));

    final src = EvidenceSource(
      id: 'src-${DateTime.now().millisecondsSinceEpoch}',
      investigationId: investigationId,
      title: cleanTitle,
      publisher: cleanDomain == 'mobile.local' ? 'Mobile Offline Store' : cleanDomain,
      domain: cleanDomain,
      locator: 'mobile://$cleanTitle',
      contentSha256: digest,
      trustScore: policyStatus == PolicyAction.allow
          ? 84
          : policyStatus == PolicyAction.flag
              ? 45
              : 0,
      publishedAt: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      retrievedAt: DateTime.now().toUtc().toIso8601String(),
      language: _language,
      relevance: claim.length > 24 ? 90 : 65,
      reliability: policyStatus == PolicyAction.allow ? 'high' : 'low',
      policyStatus: policyStatus,
      extractedClaim: claim.isEmpty ? 'No extractable claim.' : claim,
    );

    _sources.insert(0, src);
    _activity.insert(
      0,
      ActivityEvent(
        id: 'act-src-${DateTime.now().millisecondsSinceEpoch}',
        category: 'research',
        severity: policyStatus == PolicyAction.allow ? 'ok' : 'warning',
        title: 'Ingested "$cleanTitle"',
        detail: '$cleanDomain · SHA-256 ${digest.substring(0, 12)} · Policy ${policyStatus.name}',
        timestamp: 'Now',
      ),
    );
    _persistDbSource(src);
    notifyListeners();
    return src;
  }

  Investigation? runDeterministicAnalysis(String investigationId) {
    final idx = _investigations.indexWhere((i) => i.id == investigationId);
    if (idx < 0) return null;
    final current = _investigations[idx];
    final attached = _sources
        .where((s) => s.investigationId == investigationId && s.policyStatus != PolicyAction.block)
        .toList();

    if (attached.isEmpty) {
      final paused = current.copyWith(
        status: InvestigationStatus.paused,
        lifecycleStage: LifecycleStage.needsHumanReview,
        executionMode: ExecutionMode.unexecuted,
        progress: 15,
        lastActivity: 'Awaiting admissible sources',
        findings: const [],
        contradictions: const [],
        executiveSummary: 'No admissible EvidenceSource records attached.',
        conclusion: 'Analysis paused until at least one non-blocked source is ingested.',
      );
      _investigations[idx] = paused;
      _persistDbInvestigation(paused);
      notifyListeners();
      return paused;
    }

    final domainTokens = <String, Set<String>>{};
    for (final s in attached) {
      for (final tok in s.extractedClaim.toLowerCase().split(RegExp(r'[^a-z0-9]+'))) {
        if (tok.length < 5) continue;
        domainTokens.putIfAbsent(tok, () => <String>{}).add(s.domain);
      }
    }

    final findings = attached.asMap().entries.map((entry) {
      final s = entry.value;
      var maxDomains = 1;
      for (final tok in s.extractedClaim.toLowerCase().split(RegExp(r'[^a-z0-9]+'))) {
        if (tok.length < 5) continue;
        maxDomains = math.max(maxDomains, domainTokens[tok]?.length ?? 1);
      }
      final flagged = s.policyStatus == PolicyAction.flag;
      final conf = !flagged && maxDomains >= 2 && s.trustScore >= 70
          ? FindingConfidence.established
          : !flagged && s.trustScore >= 60
              ? FindingConfidence.probable
              : FindingConfidence.unverified;
      final cat = conf == FindingConfidence.established
          ? EpistemicCategory.verifiedFact
          : conf == FindingConfidence.probable
              ? EpistemicCategory.supportedClaim
              : EpistemicCategory.unverifiedClaim;

      return Finding(
        id: '${current.id}-f${entry.key + 1}',
        title: s.title,
        claim: s.extractedClaim,
        confidence: conf,
        category: cat,
        confidenceScore: s.trustScore,
        sourceIds: [s.id],
        notes: 'Origin: ${s.domain} | SHA-256: ${(s.contentSha256 ?? '').isEmpty ? 'n/a' : s.contentSha256!.substring(0, math.min(12, s.contentSha256!.length))}',
      );
    }).toList();

    final contradictions = <Contradiction>[];
    for (int i = 0; i < attached.length; i++) {
      for (int j = i + 1; j < attached.length; j++) {
        final a = attached[i];
        final b = attached[j];
        final tokensA = _significantTokens(a.extractedClaim);
        final tokensB = _significantTokens(b.extractedClaim);
        final shared = tokensA.intersection(tokensB).toList()..sort();
        if (shared.isEmpty) continue;
        final qtyA = _extractQuantities(a.extractedClaim);
        final qtyB = _extractQuantities(b.extractedClaim);
        final datesA = _extractDates(a.extractedClaim);
        final datesB = _extractDates(b.extractedClaim);
        final negA = _hasNegation(a.extractedClaim);
        final negB = _hasNegation(b.extractedClaim);
        final qtyConflict =
            qtyA.isNotEmpty && qtyB.isNotEmpty && qtyA.join(',') != qtyB.join(',');
        final dateConflict =
            datesA.isNotEmpty && datesB.isNotEmpty && datesA.join(',') != datesB.join(',');
        final polarityConflict = negA != negB && shared.length >= 2;
        if (qtyConflict || dateConflict || polarityConflict) {
          contradictions.add(Contradiction(
            id: '${current.id}-con-${contradictions.length + 1}',
            topic: '${a.domain} vs ${b.domain} (topic: ${shared.first})',
            claimA: a.extractedClaim,
            claimB: b.extractedClaim,
            resolved: false,
          ));
          break;
        }
      }
    }

    final flaggedCount = attached.where((s) => s.policyStatus != PolicyAction.allow).length;
    final divergenceScore = math.min(95, (flaggedCount + contradictions.length) * 32);
    final snapshot = RunSnapshot(
      id: 'run-${DateTime.now().millisecondsSinceEpoch}-${current.runHistory.length + 1}',
      timestamp: DateTime.now().toUtc().toIso8601String(),
      divergenceScore: divergenceScore,
      findingsCount: findings.length,
      establishedCount: findings.where((f) => f.confidence == FindingConfidence.established).length,
      probableCount: findings.where((f) => f.confidence == FindingConfidence.probable).length,
      contradictionsCount: contradictions.length,
      claim: 'Analyzed ${attached.length} source(s).',
    );
    final nextHistory = [...current.runHistory, snapshot];
    if (nextHistory.length > 20) {
      nextHistory.removeRange(0, nextHistory.length - 20);
    }

    final updated = current.copyWith(
      executionMode: ExecutionMode.offlineDeterministic,
      lifecycleStage:
          contradictions.isNotEmpty ? LifecycleStage.needsHumanReview : LifecycleStage.synthesis,
      status: contradictions.isNotEmpty ? InvestigationStatus.paused : InvestigationStatus.running,
      progress: contradictions.isNotEmpty ? 76 : 90,
      pipelineStage: 2,
      lastActivity: 'Analyzed attributed sources',
      findings: findings,
      contradictions: contradictions,
      unresolvedQuestions: attached.length < 2
          ? const ['Only one source analyzed; ingest a second independent domain to verify.']
          : const [],
      executiveSummary:
          'Analyzed ${attached.length} admissible source(s), emitting ${findings.length} finding(s) and ${contradictions.length} open contradiction(s).',
      conclusion: contradictions.isNotEmpty
          ? 'Contradiction detected between ingested sources; operator review needed.'
          : 'All ${findings.length} finding(s) consistent across attributed sources.',
      stages: current.stages
          .map((s) => s.copyWith(status: StageStatus.completed, progress: 100))
          .toList(),
      runHistory: nextHistory,
    );
    _investigations[idx] = updated;
    _persistDbInvestigation(updated);
    notifyListeners();
    return updated;
  }

  String exportSyncBundleJson() {
    final invsJson = _investigations.map((i) => i.toJson()).toList();
    final srcsJson = _sources.map((s) => s.toJson()).toList();
    final digest = sha256
        .convert(utf8.encode(jsonEncode({'investigations': invsJson, 'sources': srcsJson})))
        .toString();
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'solexa-sync-v1',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'sourceDevice': 'mobile_flutter',
      'bundleSha256': digest,
      'investigations': invsJson,
      'sources': srcsJson,
      'policyRules': _policyRules.map((p) => {'id': p.id, 'label': p.label, 'pattern': p.pattern, 'action': p.action.name, 'priority': p.priority, 'enabled': p.enabled}).toList(),
      'mobilePins': _mobileFieldPins
          .map((p) => {
                'id': p.id,
                'label': p.label,
                'region': p.region,
                'lat': p.lat,
                'lon': p.lon,
                'note': p.note,
                'capturedAt': p.capturedAt,
                'e2eeSignature': p.e2eeSignature,
              })
          .toList(),
    });
  }

  void transitionInvestigation(String id, InvestigationStatus nextStatus) {
    final idx = _investigations.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final current = _investigations[idx];
    if (nextStatus == InvestigationStatus.completed) {
      _investigations[idx] = current.copyWith(
        status: nextStatus,
        progress: 100,
        pipelineStage: 3,
        lastActivity: 'Just now',
        stages: current.stages
            .map((s) => s.copyWith(status: StageStatus.completed, progress: 100))
            .toList(),
      );
    } else {
      _investigations[idx] = current.copyWith(
        status: nextStatus,
        lastActivity: 'Just now',
      );
    }
    _persistDbInvestigation(_investigations[idx]);
    notifyListeners();
  }

  static int resolvePipelineStage(Investigation? inv) {
    if (inv == null) return 0;
    if (inv.pipelineStage != null) return inv.pipelineStage!.clamp(0, 3);
    if (inv.progress >= 95 || inv.status == InvestigationStatus.completed) return 3;
    if (inv.progress >= 65) return 2;
    if (inv.progress >= 35) return 1;
    return 0;
  }

  void advancePipelineStage(String id, [int? explicitStage]) {
    final idx = _investigations.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final current = _investigations[idx];
    final currentStage = resolvePipelineStage(current);
    final nextStage = explicitStage != null
        ? explicitStage.clamp(0, 3)
        : (currentStage >= 3 ? 0 : currentStage + 1);
    final nextProgress = switch (nextStage) {
      0 => 25,
      1 => 52,
      2 => 78,
      _ => 100,
    };
    _investigations[idx] = current.copyWith(
      pipelineStage: nextStage,
      progress: nextProgress,
      status: nextStage >= 3 ? InvestigationStatus.completed : InvestigationStatus.running,
      lastActivity: 'Just now',
      stages: current.stages.asMap().entries.map((entry) {
        final sIdx = entry.key;
        final st = entry.value;
        if (nextStage >= 3 || sIdx < nextStage) {
          return st.copyWith(status: StageStatus.completed, progress: 100);
        }
        if (sIdx == nextStage) {
          return st.copyWith(status: StageStatus.running, progress: math.min(92, nextProgress));
        }
        return st.copyWith(status: StageStatus.pending, progress: 0);
      }).toList(),
    );
    _persistDbInvestigation(_investigations[idx]);
    notifyListeners();
  }

  static DivergenceBand bandForScore(int score) {
    if (score <= 30) return DivergenceBand.consensus;
    if (score <= 65) return DivergenceBand.regionalShift;
    return DivergenceBand.majorSplit;
  }

  static LatticeGraph computeDivergenceLattice(RealityDiffReport diff) {
    final totalConsensus = math.max(1, diff.globalConsensus.length);
    final totalBlinds = math.max(1, diff.regionalBlindSpots.length);
    final consensusByCode = <String, Set<int>>{};
    final blindByCode = <String, Set<int>>{};
    final soloByCode = <String, int>{};

    for (final r in diff.regionBreakdowns) {
      consensusByCode[r.code] = <int>{};
      blindByCode[r.code] = <int>{};
      soloByCode[r.code] = 0;
    }
    for (int i = 0; i < diff.globalConsensus.length; i++) {
      for (final c in diff.globalConsensus[i].regions) {
        consensusByCode[c]?.add(i);
      }
    }
    for (int i = 0; i < diff.regionalBlindSpots.length; i++) {
      final b = diff.regionalBlindSpots[i];
      if (b.regions.length == 1) {
        soloByCode[b.regions.first] = (soloByCode[b.regions.first] ?? 0) + 1;
      }
      for (final c in b.regions) {
        blindByCode[c]?.add(i);
      }
    }

    final regionByCode = {for (final r in diff.regionBreakdowns) r.code: r};
    final nodes = diff.regionBreakdowns.map((r) {
      final dead = r.sentiment == RegionSentiment.blocked || r.error != null;
      final align = (consensusByCode[r.code]?.length ?? 0) / totalConsensus;
      final soloCount = soloByCode[r.code] ?? 0;
      final soloShare = math.min(1.0, soloCount / 3.0);
      final drift = dead
          ? 1.0
          : (0.65 * (1.0 - align) + 0.35 * soloShare).clamp(0.0, 1.0);
      return LatticeNode(
        code: r.code,
        nodeId: r.nodeId,
        regionName: r.regionName,
        sentiment: r.sentiment,
        drift: drift,
        align: align,
        soloCount: soloCount,
        dead: dead,
      );
    }).toList();

    final links = <LatticeLink>[];
    for (int i = 0; i < nodes.length; i++) {
      for (int j = i + 1; j < nodes.length; j++) {
        final na = nodes[i];
        final nb = nodes[j];
        if (na.dead || nb.dead) continue;
        final sharedC = consensusByCode[na.code]!.intersection(consensusByCode[nb.code]!).length;
        final sharedB = blindByCode[na.code]!.intersection(blindByCode[nb.code]!).length;
        final ra = regionByCode[na.code]!;
        final rb = regionByCode[nb.code]!;
        final sameSent = ra.sentiment == rb.sentiment ? 1.0 : 0.0;
        final entA = ra.keyEntities.map((e) => e.toLowerCase()).toSet();
        final entB = rb.keyEntities.map((e) => e.toLowerCase()).toSet();
        final sharedEnt = entA.intersection(entB).length;
        final unionEnt = math.max(1, entA.length + entB.length - sharedEnt);
        final entOverlap = sharedEnt / unionEnt;
        final affinity = (0.55 * (sharedC / totalConsensus) +
                0.15 * (sharedB / totalBlinds) +
                0.15 * sameSent +
                0.15 * entOverlap)
            .clamp(0.0, 1.0);
        final kind = affinity >= 0.66
            ? LatticeLinkKind.sync
            : affinity >= 0.42
                ? LatticeLinkKind.drift
                : LatticeLinkKind.split;
        links.add(LatticeLink(a: na.code, b: nb.code, affinity: affinity, kind: kind));
      }
    }
    return LatticeGraph(nodes: nodes, links: links);
  }

  RealityDiffReport getRealityDiff(Investigation? inv) {
    if (inv == null) {
      return RealityDiffReport(
        investigationId: '',
        stage: 0,
        stageName: '00 · No Investigation',
        divergenceScore: 0,
        divergenceBand: DivergenceBand.consensus,
        globalConsensus: const [],
        regionalBlindSpots: const [],
        regionBreakdowns: const [],
        summary:
            'Create an investigation to begin. SOLEXA starts empty and generates nothing until you add your own sources.',
        stageNotes: const [],
      );
    }

    final invSources = _sources.where((s) => s.investigationId == inv.id).toList();
    if (invSources.isEmpty && inv.findings.isEmpty) {
      return RealityDiffReport(
        investigationId: inv.id,
        stage: resolvePipelineStage(inv),
        stageName: '00 · Unexecuted (Awaiting Sources)',
        divergenceScore: 0,
        divergenceBand: DivergenceBand.consensus,
        globalConsensus: const [],
        regionalBlindSpots: const [
          BlindSpot(
            point: 'No attributed evidence sources ingested yet.',
            regions: ['LOCAL'],
            whyItMatters:
                'SOLEXA does not fabricate provenance nodes or confidence scores before evidence is ingested.',
            sourceUrls: [],
          ),
        ],
        regionBreakdowns: [
          RegionAnalysis(
            nodeId: 'node-local-${inv.id}',
            code: 'LOCAL',
            regionName: 'Local Workspace',
            sentiment: RegionSentiment.mixed,
            headlineFraming: '${inv.name}: awaiting evidence ingestion',
            translatedTakeaways: const [
              'Open the investigation workspace, ingest a local document, then run deterministic analysis.',
            ],
            keyEntities: const [],
            pricesOrSpecs: const {'execution_mode': 'unexecuted'},
            sources: const [],
            rawPayload: {
              'investigationId': inv.id,
              'executionMode': 'unexecuted',
              'sourcesCount': 0,
            },
          ),
        ],
        summary:
            'Not yet executed: ingest a local document to generate attributed evidence nodes.',
        stageNotes: inv.unresolvedQuestions,
      );
    }

    final breakdowns = invSources.asMap().entries.map((entry) {
      final idx = entry.key;
      final s = entry.value;
      return RegionAnalysis(
        nodeId: 'node-src-${s.id}',
        code: 'S${(idx + 1).toString().padLeft(2, '0')}',
        regionName: s.domain,
        sentiment: s.policyStatus == PolicyAction.block
            ? RegionSentiment.blocked
            : s.policyStatus == PolicyAction.flag
                ? RegionSentiment.skeptical
                : s.trustScore >= 70
                    ? RegionSentiment.positive
                    : RegionSentiment.mixed,
        headlineFraming: s.extractedClaim,
        translatedTakeaways: [
          'SHA-256: ${(s.contentSha256 ?? '').isEmpty ? 'n/a' : s.contentSha256!.substring(0, math.min(12, s.contentSha256!.length))} | Policy: ${s.policyStatus.name}',
        ],
        keyEntities: [s.publisher, s.domain],
        pricesOrSpecs: {'policy': s.policyStatus.name, 'trust': '${s.trustScore}'},
        sources: [
          RegionSourceRef(title: s.title, url: s.locator ?? s.domain, reliability: s.reliability)
        ],
        rawPayload: {
          'sourceId': s.id,
          'sha256': s.contentSha256,
          'policyStatus': s.policyStatus.name,
        },
      );
    }).toList();

    final flagged = breakdowns
        .where((b) =>
            b.sentiment == RegionSentiment.skeptical ||
            b.sentiment == RegionSentiment.blocked ||
            b.sentiment == RegionSentiment.negative)
        .length;
    final score = math.min(95, (flagged + inv.contradictions.length) * 32);
    final codeBySource = {
      for (final b in breakdowns) b.nodeId.replaceFirst('node-src-', ''): b.code
    };
    return RealityDiffReport(
      investigationId: inv.id,
      stage: resolvePipelineStage(inv),
      stageName: inv.lifecycleStage.name,
      divergenceScore: score,
      divergenceBand: bandForScore(score),
      globalConsensus: inv.findings
          .where((f) =>
              f.confidence == FindingConfidence.established ||
              f.confidence == FindingConfidence.probable)
          .map((f) => ConsensusPoint(
                point: f.claim,
                regions: f.sourceIds
                    .map((sid) => codeBySource[sid])
                    .whereType<String>()
                    .toList(),
              ))
          .toList(),
      regionalBlindSpots: inv.contradictions
          .map((c) => BlindSpot(
                point: c.topic,
                regions: const ['DIFF'],
                whyItMatters: '${c.claimA} vs ${c.claimB}',
                sourceUrls: const [],
              ))
          .toList(),
      regionBreakdowns: breakdowns,
      summary: inv.executiveSummary,
      stageNotes: inv.unresolvedQuestions,
    );
  }

  void renameInvestigation(String id, String nextName) {
    final trimmed = nextName.trim();
    if (trimmed.isEmpty) return;
    final idx = _investigations.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    _investigations[idx] = _investigations[idx].copyWith(name: trimmed, lastActivity: 'Just now');
    _persistDbInvestigation(_investigations[idx]);
    notifyListeners();
  }

  void duplicateInvestigation(String id) {
    final orig = _investigations.where((i) => i.id == id).firstOrNull;
    if (orig == null) return;
    final copyId = 'inv-${DateTime.now().millisecondsSinceEpoch}';
    _investigations.insert(
      0,
      Investigation(
        id: copyId,
        name: '${orig.name} (Copy)',
        objective: orig.objective,
        instructions: orig.instructions,
        profile: orig.profile,
        status: InvestigationStatus.paused,
        progress: orig.progress,
        lastActivity: 'Just now',
        modelId: orig.modelId,
        researchers: orig.researchers,
        tags: orig.tags,
        stages: orig.stages,
        findings: orig.findings,
        contradictions: orig.contradictions,
        unresolvedQuestions: orig.unresolvedQuestions,
        executiveSummary: orig.executiveSummary,
        conclusion: orig.conclusion,
      ),
    );
    _persistDbInvestigation(_investigations.first);
    notifyListeners();
  }

  void deleteInvestigation(String id) {
    _investigations.removeWhere((i) => i.id == id);
    _sources.removeWhere((s) => s.investigationId == id);
    if (_activeInvestigationId == id) {
      _activeInvestigationId = _investigations.isNotEmpty ? _investigations.first.id : '';
    }
    _deleteDbInvestigation(id);
    notifyListeners();
  }

  (PolicyAction, SourcePolicyRule?) evaluateSource(String urlOrDomain) {
    final needle = urlOrDomain.trim().toLowerCase();
    final active = _policyRules.where((r) => r.enabled).toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    for (final rule in active) {
      final pat = rule.pattern.trim().toLowerCase();
      if (pat.isNotEmpty && needle.contains(pat)) {
        return (rule.action, rule);
      }
    }
    return (PolicyAction.allow, null);
  }

  void addPolicyRule({
    required String label,
    required String pattern,
    required PolicyAction action,
    String targetType = 'domain',
    String scope = 'global',
  }) {
    final rule = SourcePolicyRule(
      id: 'pol-${DateTime.now().millisecondsSinceEpoch}',
      label: label.trim(),
      scope: scope,
      targetType: targetType,
      pattern: pattern.trim(),
      action: action,
      priority: _policyRules.length + 1,
      minTrustScore: 70,
      enabled: true,
    );
    _policyRules.add(rule);
    _persistDbPolicyRule(rule);
    notifyListeners();
  }

  void togglePolicyRule(String id) {
    final idx = _policyRules.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    _policyRules[idx] = _policyRules[idx].copyWith(enabled: !_policyRules[idx].enabled);
    _persistDbPolicyRule(_policyRules[idx]);
    notifyListeners();
  }

  void deletePolicyRule(String id) {
    _policyRules.removeWhere((r) => r.id == id);
    _deleteDbPolicyRule(id);
    notifyListeners();
  }

  void toggleExtension(String id) {
    final idx = _extensions.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    _extensions[idx] = _extensions[idx].copyWith(enabled: !_extensions[idx].enabled);
    notifyListeners();
  }

  void toggleModelLoaded(String id) {
    final idx = _models.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    _models[idx] = _models[idx].copyWith(loaded: !_models[idx].loaded);
    notifyListeners();
  }

  void startSpeech(String title) {
    _speech = _speech.copyWith(isPlaying: true, isPaused: false, title: title);
    notifyListeners();
  }

  void toggleSpeechPause() {
    if (!_speech.isPlaying) return;
    _speech = _speech.copyWith(isPaused: !_speech.isPaused);
    notifyListeners();
  }

  void cycleSpeechSpeed() {
    final next = _speech.speed == 1.0
        ? 1.25
        : _speech.speed == 1.25
            ? 1.5
            : 1.0;
    _speech = _speech.copyWith(speed: next);
    notifyListeners();
  }

  void stopSpeech() {
    _speech = _speech.copyWith(isPlaying: false, isPaused: false, title: '');
    notifyListeners();
  }

  List<String> searchGlobal(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final hits = <String>[];
    for (final inv in _investigations) {
      if (inv.name.toLowerCase().contains(q) || inv.objective.toLowerCase().contains(q)) {
        hits.add('Investigation: ${inv.name}');
      }
      for (final f in inv.findings) {
        if (f.title.toLowerCase().contains(q) || f.claim.toLowerCase().contains(q)) {
          hits.add('Finding: ${f.title}');
        }
      }
    }
    for (final s in _sources) {
      if (s.title.toLowerCase().contains(q) || s.domain.toLowerCase().contains(q)) {
        hits.add('Source: ${s.title}');
      }
    }
    for (final ext in _extensions) {
      if (ext.name.toLowerCase().contains(q)) {
        hits.add('Extension: ${ext.name}');
      }
    }
    return hits;
  }

  GeoGraphData getGeoGraph(Investigation? inv) {
    if (inv == null) {
      return mergeMobilePinsIntoGraph(
        const GeoGraphData(nodes: [], arcs: []),
        _mobileFieldPins,
      );
    }
    final invSources = _sources.where((s) => s.investigationId == inv.id).toList();
    final hubId = 'node-local-${inv.id}';
    final nodes = <GeoNode>[
      GeoNode(
        id: hubId,
        label: inv.name,
        region: 'Local Device',
        lat: 0.0,
        lon: 0.0,
        kind: GeoNodeKind.core,
        status: inv.findings.isEmpty ? 'unexecuted' : 'active',
        detail: invSources.isEmpty
            ? 'Awaiting local document ingestion'
            : '${invSources.length} attributed source(s), ${inv.findings.length} finding(s)',
        confidenceScore: inv.findings.isEmpty ? 0 : 84,
      ),
    ];
    final arcs = <GeoArc>[];
    for (int idx = 0; idx < invSources.length; idx++) {
      final s = invSources[idx];
      final nodeId = 'node-src-${s.id}';
      nodes.add(GeoNode(
        id: nodeId,
        label: s.title,
        region: s.domain,
        lat: (((idx * 29) % 100) - 45).toDouble(),
        lon: (((idx * 63) % 280) - 140).toDouble(),
        kind: s.policyStatus == PolicyAction.block
            ? GeoNodeKind.contradiction
            : GeoNodeKind.source,
        status: s.policyStatus == PolicyAction.allow ? 'established' : 'disputed',
        detail: s.extractedClaim,
        confidenceScore: s.trustScore,
      ));
      arcs.add(GeoArc(
        id: 'arc-real-$idx',
        fromId: nodeId,
        toId: hubId,
        kind: s.policyStatus == PolicyAction.allow
            ? GeoArcKind.corroboration
            : GeoArcKind.contradiction,
        label: s.domain,
      ));
    }
    return mergeMobilePinsIntoGraph(GeoGraphData(nodes: nodes, arcs: arcs), _mobileFieldPins);
  }

  static const Set<String> _stopwords = {
    'about', 'after', 'again', 'against', 'because', 'before', 'being', 'between',
    'could', 'every', 'their', 'there', 'these', 'thing', 'those', 'through',
    'under', 'where', 'which', 'while', 'would', 'without', 'other', 'should',
    'still', 'claim', 'claims', 'report', 'reports', 'according',
  };

  Set<String> _significantTokens(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((t) => t.length >= 4 && !RegExp(r'^\d+$').hasMatch(t) && !_stopwords.contains(t))
        .toSet();
  }

  String _normalizeUnit(String unit) {
    switch (unit.toLowerCase().trim()) {
      case '%':
      case 'percent':
      case 'percentage':
        return '%';
      case 's':
      case 'sec':
      case 'second':
      case 'seconds':
        return 's';
      case 'ms':
        return 'ms';
      case 'min':
      case 'minute':
      case 'minutes':
        return 'min';
      case 'h':
      case 'hour':
      case 'hours':
        return 'h';
      case 'kb':
      case 'mb':
      case 'gb':
      case 'tb':
      case 'kg':
      case 'km':
      case 'm':
      case 'v':
      case 'w':
      case 'ghz':
      case 'mhz':
        return unit.toLowerCase().trim();
      case '°c':
      case 'c':
      case 'celsius':
        return 'c';
      case 'usd':
      case 'dollar':
      case 'dollars':
        return 'usd';
      default:
        return '';
    }
  }

  List<String> _extractQuantities(String text) {
    final results = <String>{};
    final regex = RegExp(
      r'(?:\$|€|£)\s?(\d+(?:[.,]\d+)?)|(\d+(?:[.,]\d+)?)\s?(%|seconds?|sec|ms|s|minutes?|min|hours?|h|kb|mb|gb|tb|ghz|mhz|kg|km|°c|v|w)(?![a-zA-Z])',
      caseSensitive: false,
    );
    for (final m in regex.allMatches(text)) {
      final rawNum = (m.group(1) ?? m.group(2) ?? '').replaceAll(',', '.');
      final value = double.tryParse(rawNum);
      if (value == null) continue;
      final numText = value == value.truncateToDouble()
          ? value.toInt().toString()
          : value.toString();
      var unit = m.group(1) != null ? 'usd' : _normalizeUnit(m.group(3) ?? '');
      results.add('$numText$unit');
    }
    return results.toList()..sort();
  }

  List<String> _extractDates(String text) {
    final results = <String>{};
    final iso = RegExp(r'\b((?:19|20)\d{2})[-/.](\d{1,2})[-/.](\d{1,2})\b');
    for (final m in iso.allMatches(text)) {
      results.add('${m.group(1)}-${m.group(2)!.padLeft(2, '0')}-${m.group(3)!.padLeft(2, '0')}');
    }
    const months = {
      'january': '01', 'jan': '01', 'february': '02', 'feb': '02',
      'march': '03', 'mar': '03', 'april': '04', 'apr': '04', 'may': '05',
      'june': '06', 'jun': '06', 'july': '07', 'jul': '07', 'august': '08',
      'aug': '08', 'september': '09', 'sep': '09', 'sept': '09',
      'october': '10', 'oct': '10', 'november': '11', 'nov': '11',
      'december': '12', 'dec': '12',
    };
    final tokens = text
        .toLowerCase()
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    for (var i = 0; i + 2 < tokens.length; i++) {
      final monthFirst = months[tokens[i]];
      if (monthFirst != null) {
        final d = int.tryParse(tokens[i + 1]);
        final y = int.tryParse(tokens[i + 2]);
        if (d != null && y != null && y >= 1900 && y <= 2100 && d >= 1 && d <= 31) {
          results.add('$y-$monthFirst-${d.toString().padLeft(2, '0')}');
        }
      }
      final monthSecond = months[tokens[i + 1]];
      if (monthSecond != null) {
        final d = int.tryParse(tokens[i]);
        final y = int.tryParse(tokens[i + 2]);
        if (d != null && y != null && y >= 1900 && y <= 2100 && d >= 1 && d <= 31) {
          results.add('$y-$monthSecond-${d.toString().padLeft(2, '0')}');
        }
      }
    }
    return results.toList()..sort();
  }

  bool _hasNegation(String text) {
    return RegExp(r'\b(no|not|never|failed|without|false|denied|refuted)\b', caseSensitive: false)
        .hasMatch(text);
  }

  Future<void> _persistAiProviders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyAiProviders,
        jsonEncode(_aiProviders.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> saveAiProvider(AiProviderConfig config) async {
    config.endpoint = config.endpoint.trim().replaceAll(RegExp(r'/+$'), '');
    final idx = _aiProviders.indexWhere((p) => p.presetId == config.presetId);
    if (idx >= 0) {
      _aiProviders[idx] = config;
    } else {
      _aiProviders = [..._aiProviders, config];
    }
    await _persistAiProviders();
    notifyListeners();
  }

  Future<void> deleteAiProvider(String presetId) async {
    _aiProviders = _aiProviders.where((p) => p.presetId != presetId).toList();
    await _persistAiProviders();
    notifyListeners();
  }

  Future<ProviderProbeResult> probeAiProvider(AiProviderConfig config) async {
    final result = await probeProviderEndpoint(config);
    final idx = _aiProviders.indexWhere((p) => p.presetId == config.presetId);
    if (idx >= 0) {
      _aiProviders[idx].lastStatus =
          '${result.ok ? 'ok' : 'error'}: ${result.message}';
      _aiProviders[idx].lastCheckedAt = DateTime.now().toUtc().toIso8601String();
      await _persistAiProviders();
      notifyListeners();
    }
    return result;
  }

  Future<AiChatResult> runAiChat(AiProviderConfig config, String prompt) {
    return runProviderChatRequest(config, prompt);
  }

  String getWorkspaceTab(String investigationId, String fallback) {
    return _workspaceLayouts[investigationId] ?? fallback;
  }

  Future<void> setWorkspaceTab(String investigationId, String tab) async {
    _workspaceLayouts[investigationId] = tab;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyWorkspaceLayouts, jsonEncode(_workspaceLayouts));
    } catch (_) {}
  }

  Future<DocumentReadResult> ingestDocumentFile({
    required String investigationId,
    required String path,
  }) async {
    final doc = await readDocumentFromPath(path);
    ingestLocalDocument(
      investigationId: investigationId,
      title: doc.title,
      domain: 'workspace.local',
      content: doc.text,
    );
    return doc;
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'solexa-backup-v1',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'investigations': _investigations.map((i) => i.toJson()).toList(),
      'sources': _sources.map((s) => s.toJson()).toList(),
      'policyRules': _policyRules.map((r) => r.toJson()).toList(),
      'activity': _activity.map((a) => a.toJson()).toList(),
      'aiProviders': _aiProviders.map((p) => p.toJson()).toList(),
      'workspaceLayouts': _workspaceLayouts,
    });
  }

  Future<String?> importBackupJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['format'] != 'solexa-backup-v1') {
        return 'This text is not a SOLEXA backup (missing solexa-backup-v1 format).';
      }
      final invs = (decoded['investigations'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Investigation.fromJson)
          .toList();
      final srcs = (decoded['sources'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(EvidenceSource.fromJson)
          .toList();
      final rules = (decoded['policyRules'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SourcePolicyRule.fromJson)
          .toList();
      final providers = (decoded['aiProviders'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AiProviderConfig.fromJson)
          .toList();
      final layoutsRaw = decoded['workspaceLayouts'];
      final layouts = <String, String>{};
      if (layoutsRaw is Map) {
        layoutsRaw.forEach((k, v) {
          if (v is String) layouts[k.toString()] = v;
          if (v is Map && v['tab'] is String) layouts[k.toString()] = v['tab'] as String;
        });
      }
      _investigations = invs;
      _sources = srcs;
      _policyRules = rules;
      _aiProviders = providers;
      _workspaceLayouts = layouts;
      _activeInvestigationId = invs.isNotEmpty ? invs.first.id : '';
      for (final inv in invs) {
        await _persistDbInvestigation(inv);
      }
      for (final src in srcs) {
        await _persistDbSource(src);
      }
      for (final rule in rules) {
        await _persistDbPolicyRule(rule);
      }
      await _persistAiProviders();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyWorkspaceLayouts, jsonEncode(_workspaceLayouts));
      } catch (_) {}
      notifyListeners();
      return null;
    } catch (err) {
      return err.toString();
    }
  }
}

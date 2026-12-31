enum InvestigationStatus { running, paused, completed, stopped, archived }

enum LifecycleStage {
  created,
  planning,
  discovery,
  acquisition,
  extraction,
  analysis,
  verification,
  adversarialReview,
  synthesis,
  completed,
  paused,
  needsHumanReview,
  cancelled,
  failed,
  archived,
}

enum EpistemicCategory {
  verifiedFact,
  supportedClaim,
  unverifiedClaim,
  hypothesis,
  assumption,
  contradiction,
  unknown,
}

enum ExecutionMode {
  unexecuted,
  liveProvider,
  offlineDeterministic,
  deterministicFixture,
  previewSandbox,
}

enum InvestigationProfile { deepVerification, rapidTriage, complianceAudit }

enum FindingConfidence { established, probable, disputed, unverified, unknown }

enum PolicyAction { allow, block, flag }

enum ExtensionKind { customResearcher, plugin, skill, mcp }

enum ConnectionMode { standalone, connected, disconnected, reconnecting }

enum StageStatus { completed, running, pending }

class ResearchStage {
  const ResearchStage({
    required this.id,
    required this.name,
    required this.researcher,
    required this.status,
    required this.progress,
    required this.summary,
  });

  final String id;
  final String name;
  final String researcher;
  final StageStatus status;
  final int progress;
  final String summary;

  ResearchStage copyWith({StageStatus? status, int? progress}) => ResearchStage(
        id: id,
        name: name,
        researcher: researcher,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        summary: summary,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'researcher': researcher,
        'status': status.name,
        'progress': progress,
        'summary': summary,
      };

  static ResearchStage fromJson(Map<String, dynamic> json) => ResearchStage(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        researcher: json['researcher'] as String? ?? '',
        status: StageStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => StageStatus.pending,
        ),
        progress: (json['progress'] as num?)?.toInt() ?? 0,
        summary: json['summary'] as String? ?? '',
      );
}

class Finding {
  const Finding({
    required this.id,
    required this.title,
    required this.claim,
    required this.confidence,
    required this.sourceIds,
    required this.notes,
    this.category = EpistemicCategory.unverifiedClaim,
    this.confidenceScore,
  });

  final String id;
  final String title;
  final String claim;
  final FindingConfidence confidence;
  final List<String> sourceIds;
  final String notes;
  final EpistemicCategory category;
  final int? confidenceScore;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'claim': claim,
        'confidence': confidence.name,
        'category': category.name,
        if (confidenceScore != null) 'confidenceScore': confidenceScore,
        'sourceIds': sourceIds,
        'notes': notes,
      };

  static Finding fromJson(Map<String, dynamic> json) => Finding(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        claim: json['claim'] as String? ?? '',
        confidence: FindingConfidence.values.firstWhere(
          (c) => c.name == json['confidence'],
          orElse: () => FindingConfidence.unverified,
        ),
        sourceIds: (json['sourceIds'] as List<dynamic>? ?? const []).cast<String>(),
        notes: json['notes'] as String? ?? '',
        category: EpistemicCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => EpistemicCategory.unverifiedClaim,
        ),
        confidenceScore: (json['confidenceScore'] as num?)?.toInt(),
      );
}

class Contradiction {
  const Contradiction({
    required this.id,
    required this.topic,
    required this.claimA,
    required this.claimB,
    required this.resolved,
  });

  final String id;
  final String topic;
  final String claimA;
  final String claimB;
  final bool resolved;

  Map<String, dynamic> toJson() => {
        'id': id,
        'topic': topic,
        'claimA': claimA,
        'claimB': claimB,
        'status': resolved ? 'resolved' : 'open',
      };

  static Contradiction fromJson(Map<String, dynamic> json) => Contradiction(
        id: json['id'] as String,
        topic: json['topic'] as String? ?? '',
        claimA: json['claimA'] as String? ?? '',
        claimB: json['claimB'] as String? ?? '',
        resolved: json['status'] == 'resolved',
      );
}

class RunSnapshot {
  const RunSnapshot({
    required this.id,
    required this.timestamp,
    required this.divergenceScore,
    required this.findingsCount,
    required this.establishedCount,
    required this.probableCount,
    required this.contradictionsCount,
    required this.claim,
  });

  final String id;
  final String timestamp;
  final int divergenceScore;
  final int findingsCount;
  final int establishedCount;
  final int probableCount;
  final int contradictionsCount;
  final String claim;

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp,
        'divergenceScore': divergenceScore,
        'findingsCount': findingsCount,
        'establishedCount': establishedCount,
        'probableCount': probableCount,
        'contradictionsCount': contradictionsCount,
        'claim': claim,
      };

  static RunSnapshot fromJson(Map<String, dynamic> json) => RunSnapshot(
        id: json['id'] as String? ?? '',
        timestamp: json['timestamp'] as String? ?? '',
        divergenceScore: (json['divergenceScore'] as num?)?.toInt() ?? 0,
        findingsCount: (json['findingsCount'] as num?)?.toInt() ?? 0,
        establishedCount: (json['establishedCount'] as num?)?.toInt() ?? 0,
        probableCount: (json['probableCount'] as num?)?.toInt() ?? 0,
        contradictionsCount: (json['contradictionsCount'] as num?)?.toInt() ?? 0,
        claim: json['claim'] as String? ?? '',
      );
}

class Investigation {
  const Investigation({
    required this.id,
    required this.name,
    required this.objective,
    required this.instructions,
    required this.profile,
    required this.status,
    required this.progress,
    required this.lastActivity,
    required this.modelId,
    required this.researchers,
    required this.tags,
    required this.stages,
    required this.findings,
    required this.contradictions,
    required this.unresolvedQuestions,
    required this.executiveSummary,
    required this.conclusion,
    this.pipelineStage,
    this.lifecycleStage = LifecycleStage.created,
    this.executionMode = ExecutionMode.unexecuted,
    this.savedOffline = true,
    this.runHistory = const [],
  });

  final String id;
  final String name;
  final String objective;
  final String instructions;
  final InvestigationProfile profile;
  final InvestigationStatus status;
  final int progress;
  final String lastActivity;
  final String modelId;
  final List<String> researchers;
  final List<String> tags;
  final List<ResearchStage> stages;
  final List<Finding> findings;
  final List<Contradiction> contradictions;
  final List<String> unresolvedQuestions;
  final String executiveSummary;
  final String conclusion;
  final int? pipelineStage;
  final LifecycleStage lifecycleStage;
  final ExecutionMode executionMode;
  final bool savedOffline;
  final List<RunSnapshot> runHistory;

  bool get isSeedFixture =>
      executionMode == ExecutionMode.deterministicFixture ||
      id == 'inv-401' ||
      id == 'inv-402' ||
      id == 'inv-403';

  Investigation copyWith({
    String? name,
    InvestigationStatus? status,
    int? progress,
    int? pipelineStage,
    LifecycleStage? lifecycleStage,
    ExecutionMode? executionMode,
    String? lastActivity,
    List<ResearchStage>? stages,
    List<Finding>? findings,
    List<Contradiction>? contradictions,
    List<String>? unresolvedQuestions,
    String? executiveSummary,
    String? conclusion,
    bool? savedOffline,
    List<RunSnapshot>? runHistory,
  }) =>
      Investigation(
        id: id,
        name: name ?? this.name,
        objective: objective,
        instructions: instructions,
        profile: profile,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        pipelineStage: pipelineStage ?? this.pipelineStage,
        lifecycleStage: lifecycleStage ?? this.lifecycleStage,
        executionMode: executionMode ?? this.executionMode,
        lastActivity: lastActivity ?? this.lastActivity,
        modelId: modelId,
        researchers: researchers,
        tags: tags,
        stages: stages ?? this.stages,
        findings: findings ?? this.findings,
        contradictions: contradictions ?? this.contradictions,
        unresolvedQuestions: unresolvedQuestions ?? this.unresolvedQuestions,
        executiveSummary: executiveSummary ?? this.executiveSummary,
        conclusion: conclusion ?? this.conclusion,
        savedOffline: savedOffline ?? this.savedOffline,
        runHistory: runHistory ?? this.runHistory,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'objective': objective,
        'instructions': instructions,
        'profile': profile.name,
        'status': status.name,
        'lifecycleStage': lifecycleStage.name,
        'executionMode': executionMode.name,
        'progress': progress,
        if (pipelineStage != null) 'pipelineStage': pipelineStage,
        'lastActivity': lastActivity,
        'modelId': modelId,
        'researchers': researchers,
        'tags': tags,
        'stages': stages.map((s) => s.toJson()).toList(),
        'findings': findings.map((f) => f.toJson()).toList(),
        'contradictions': contradictions.map((c) => c.toJson()).toList(),
        'unresolvedQuestions': unresolvedQuestions,
        'runHistory': runHistory.map((r) => r.toJson()).toList(),
        'executiveSummary': executiveSummary,
        'conclusion': conclusion,
      };

  static Investigation fromJson(Map<String, dynamic> json) => Investigation(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        objective: json['objective'] as String? ?? '',
        instructions: json['instructions'] as String? ?? '',
        profile: InvestigationProfile.values.firstWhere(
          (p) => p.name == json['profile'],
          orElse: () => InvestigationProfile.deepVerification,
        ),
        status: InvestigationStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => InvestigationStatus.paused,
        ),
        progress: (json['progress'] as num?)?.toInt() ?? 0,
        lastActivity: json['lastActivity'] as String? ?? '',
        modelId: json['modelId'] as String? ?? 'deterministic-core',
        researchers: (json['researchers'] as List<dynamic>? ?? const []).cast<String>(),
        tags: (json['tags'] as List<dynamic>? ?? const []).cast<String>(),
        stages: (json['stages'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ResearchStage.fromJson)
            .toList(),
        findings: (json['findings'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Finding.fromJson)
            .toList(),
        contradictions: (json['contradictions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Contradiction.fromJson)
            .toList(),
        unresolvedQuestions:
            (json['unresolvedQuestions'] as List<dynamic>? ?? const []).cast<String>(),
        runHistory: (json['runHistory'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RunSnapshot.fromJson)
            .toList(),
        executiveSummary: json['executiveSummary'] as String? ?? '',
        conclusion: json['conclusion'] as String? ?? '',
        pipelineStage: (json['pipelineStage'] as num?)?.toInt(),
        lifecycleStage: LifecycleStage.values.firstWhere(
          (s) => s.name == json['lifecycleStage'],
          orElse: () => LifecycleStage.created,
        ),
        executionMode: ExecutionMode.values.firstWhere(
          (m) => m.name == json['executionMode'],
          orElse: () => ExecutionMode.unexecuted,
        ),
      );
}

class EvidenceSource {
  const EvidenceSource({
    required this.id,
    required this.title,
    required this.publisher,
    required this.domain,
    required this.publishedAt,
    required this.retrievedAt,
    required this.language,
    required this.relevance,
    required this.reliability,
    required this.policyStatus,
    required this.extractedClaim,
    this.investigationId,
    this.locator,
    this.contentSha256,
    this.trustScore = 75,
  });

  final String id;
  final String? investigationId;
  final String title;
  final String publisher;
  final String domain;
  final String? locator;
  final String? contentSha256;
  final int trustScore;
  final String publishedAt;
  final String retrievedAt;
  final String language;
  final int relevance;
  final String reliability;
  final PolicyAction policyStatus;
  final String extractedClaim;

  Map<String, dynamic> toJson() => {
        'id': id,
        if (investigationId != null) 'investigationId': investigationId,
        'title': title,
        'publisher': publisher,
        'domain': domain,
        if (locator != null) 'locator': locator,
        if (contentSha256 != null) 'contentSha256': contentSha256,
        'trustScore': trustScore,
        'publishedAt': publishedAt,
        'retrievedAt': retrievedAt,
        'language': language,
        'relevance': relevance,
        'reliability': reliability,
        'policyStatus': policyStatus.name,
        'extractedClaim': extractedClaim,
      };

  static EvidenceSource fromJson(Map<String, dynamic> json) => EvidenceSource(
        id: json['id'] as String,
        investigationId: json['investigationId'] as String?,
        title: json['title'] as String? ?? '',
        publisher: json['publisher'] as String? ?? '',
        domain: json['domain'] as String? ?? '',
        locator: json['locator'] as String?,
        contentSha256: json['contentSha256'] as String?,
        trustScore: (json['trustScore'] as num?)?.toInt() ?? 75,
        publishedAt: json['publishedAt'] as String? ?? '',
        retrievedAt: json['retrievedAt'] as String? ?? '',
        language: json['language'] as String? ?? 'en',
        relevance: (json['relevance'] as num?)?.toInt() ?? 0,
        reliability: json['reliability'] as String? ?? 'unknown',
        policyStatus: PolicyAction.values.firstWhere(
          (a) => a.name == json['policyStatus'],
          orElse: () => PolicyAction.allow,
        ),
        extractedClaim: json['extractedClaim'] as String? ?? '',
      );
}

class SourcePolicyRule {
  const SourcePolicyRule({
    required this.id,
    required this.label,
    required this.scope,
    required this.targetType,
    required this.pattern,
    required this.action,
    required this.priority,
    required this.minTrustScore,
    required this.enabled,
  });

  final String id;
  final String label;
  final String scope;
  final String targetType;
  final String pattern;
  final PolicyAction action;
  final int priority;
  final int minTrustScore;
  final bool enabled;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'scope': scope,
        'targetType': targetType,
        'pattern': pattern,
        'action': action.name,
        'priority': priority,
        'minTrustScore': minTrustScore,
        'enabled': enabled,
      };

  static SourcePolicyRule fromJson(Map<String, dynamic> json) => SourcePolicyRule(
        id: json['id'] as String,
        label: json['label'] as String? ?? '',
        scope: json['scope'] as String? ?? 'global',
        targetType: json['targetType'] as String? ?? 'domain',
        pattern: json['pattern'] as String? ?? '',
        action: PolicyAction.values.firstWhere(
          (a) => a.name == json['action'],
          orElse: () => PolicyAction.flag,
        ),
        priority: (json['priority'] as num?)?.toInt() ?? 1,
        minTrustScore: (json['minTrustScore'] as num?)?.toInt() ?? 70,
        enabled: json['enabled'] as bool? ?? true,
      );

  SourcePolicyRule copyWith({bool? enabled}) => SourcePolicyRule(
        id: id,
        label: label,
        scope: scope,
        targetType: targetType,
        pattern: pattern,
        action: action,
        priority: priority,
        minTrustScore: minTrustScore,
        enabled: enabled ?? this.enabled,
      );
}

class Researcher {
  const Researcher({
    required this.id,
    required this.name,
    required this.description,
    required this.capabilities,
    required this.version,
    required this.status,
    required this.dependencies,
    required this.permissions,
    required this.memoryMb,
  });

  final String id;
  final String name;
  final String description;
  final List<String> capabilities;
  final String version;
  final String status;
  final List<String> dependencies;
  final List<String> permissions;
  final int memoryMb;
}

class ExtensionItem {
  const ExtensionItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.version,
    required this.compatible,
    required this.enabled,
    required this.description,
    required this.permissions,
    required this.sensitivePermissions,
    required this.dependencies,
    this.updateAvailable,
  });

  final String id;
  final String name;
  final ExtensionKind kind;
  final String version;
  final bool compatible;
  final bool enabled;
  final String description;
  final List<String> permissions;
  final bool sensitivePermissions;
  final List<String> dependencies;
  final String? updateAvailable;

  ExtensionItem copyWith({bool? enabled}) => ExtensionItem(
        id: id,
        name: name,
        kind: kind,
        version: version,
        compatible: compatible,
        enabled: enabled ?? this.enabled,
        description: description,
        permissions: permissions,
        sensitivePermissions: sensitivePermissions,
        dependencies: dependencies,
        updateAvailable: updateAvailable,
      );
}

class LocalModel {
  const LocalModel({
    required this.id,
    required this.name,
    required this.architecture,
    required this.quantization,
    required this.parameters,
    required this.fileSizeGb,
    required this.contextLength,
    required this.vramRequiredMb,
    required this.loaded,
    required this.compatible,
    required this.tokensPerSec,
    required this.ttftMs,
  });

  final String id;
  final String name;
  final String architecture;
  final String quantization;
  final String parameters;
  final double fileSizeGb;
  final int contextLength;
  final int vramRequiredMb;
  final bool loaded;
  final bool compatible;
  final double tokensPerSec;
  final int ttftMs;

  LocalModel copyWith({bool? loaded}) => LocalModel(
        id: id,
        name: name,
        architecture: architecture,
        quantization: quantization,
        parameters: parameters,
        fileSizeGb: fileSizeGb,
        contextLength: contextLength,
        vramRequiredMb: vramRequiredMb,
        loaded: loaded ?? this.loaded,
        compatible: compatible,
        tokensPerSec: tokensPerSec,
        ttftMs: ttftMs,
      );
}

class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.category,
    required this.severity,
    required this.title,
    required this.detail,
    required this.timestamp,
  });

  final String id;
  final String category;
  final String severity;
  final String title;
  final String detail;
  final String timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'severity': severity,
        'title': title,
        'detail': detail,
        'timestamp': timestamp,
      };
}

class SystemResources {
  const SystemResources({
    required this.cpuPct,
    required this.ramUsedGb,
    required this.ramTotalGb,
    required this.gpuPct,
    required this.vramUsedGb,
    required this.vramTotalGb,
    required this.storageUsedGb,
    required this.storageTotalGb,
    required this.activeModel,
    required this.queueDepth,
  });

  final int cpuPct;
  final double ramUsedGb;
  final double ramTotalGb;
  final int gpuPct;
  final double vramUsedGb;
  final double vramTotalGb;
  final double storageUsedGb;
  final double storageTotalGb;
  final String activeModel;
  final int queueDepth;
}

class SpeechState {
  const SpeechState({
    this.isPlaying = false,
    this.isPaused = false,
    this.title = '',
    this.speed = 1.0,
    this.voice = 'Neutral Studio',
  });

  final bool isPlaying;
  final bool isPaused;
  final String title;
  final double speed;
  final String voice;

  SpeechState copyWith({
    bool? isPlaying,
    bool? isPaused,
    String? title,
    double? speed,
    String? voice,
  }) =>
      SpeechState(
        isPlaying: isPlaying ?? this.isPlaying,
        isPaused: isPaused ?? this.isPaused,
        title: title ?? this.title,
        speed: speed ?? this.speed,
        voice: voice ?? this.voice,
      );
}

enum GeoNodeKind { core, source, finding, contradiction, mobile }

enum GeoArcKind { corroboration, contradiction, sync }

class GeoNode {
  const GeoNode({
    required this.id,
    required this.label,
    required this.region,
    required this.lat,
    required this.lon,
    required this.kind,
    required this.status,
    required this.detail,
    required this.confidenceScore,
  });

  final String id;
  final String label;
  final String region;
  final double lat;
  final double lon;
  final GeoNodeKind kind;
  final String status;
  final String detail;
  final int confidenceScore;
}

class GeoArc {
  const GeoArc({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.kind,
    required this.label,
  });

  final String id;
  final String fromId;
  final String toId;
  final GeoArcKind kind;
  final String label;
}

class GeoGraphData {
  const GeoGraphData({required this.nodes, required this.arcs});

  final List<GeoNode> nodes;
  final List<GeoArc> arcs;
}

enum DivergenceBand { consensus, regionalShift, majorSplit }

enum RegionSentiment { positive, mixed, skeptical, negative, blocked }

enum LatticeLinkKind { sync, drift, split }

class ConsensusPoint {
  const ConsensusPoint({required this.point, required this.regions});

  final String point;
  final List<String> regions;
}

class BlindSpot {
  const BlindSpot({
    required this.point,
    required this.regions,
    required this.whyItMatters,
    required this.sourceUrls,
  });

  final String point;
  final List<String> regions;
  final String whyItMatters;
  final List<String> sourceUrls;
}

class RegionSourceRef {
  const RegionSourceRef({
    required this.title,
    required this.url,
    required this.reliability,
  });

  final String title;
  final String url;
  final String reliability;
}

class RegionAnalysis {
  const RegionAnalysis({
    required this.nodeId,
    required this.code,
    required this.regionName,
    required this.sentiment,
    required this.headlineFraming,
    required this.translatedTakeaways,
    required this.keyEntities,
    required this.pricesOrSpecs,
    required this.sources,
    required this.rawPayload,
    this.error,
  });

  final String nodeId;
  final String code;
  final String regionName;
  final RegionSentiment sentiment;
  final String headlineFraming;
  final List<String> translatedTakeaways;
  final List<String> keyEntities;
  final Map<String, String> pricesOrSpecs;
  final List<RegionSourceRef> sources;
  final Map<String, dynamic> rawPayload;
  final String? error;
}

class RealityDiffReport {
  const RealityDiffReport({
    required this.investigationId,
    required this.stage,
    required this.stageName,
    required this.divergenceScore,
    required this.divergenceBand,
    required this.globalConsensus,
    required this.regionalBlindSpots,
    required this.regionBreakdowns,
    required this.summary,
    required this.stageNotes,
  });

  final String investigationId;
  final int stage;
  final String stageName;
  final int divergenceScore;
  final DivergenceBand divergenceBand;
  final List<ConsensusPoint> globalConsensus;
  final List<BlindSpot> regionalBlindSpots;
  final List<RegionAnalysis> regionBreakdowns;
  final String summary;
  final List<String> stageNotes;
}

class LatticeNode {
  const LatticeNode({
    required this.code,
    required this.nodeId,
    required this.regionName,
    required this.sentiment,
    required this.drift,
    required this.align,
    required this.soloCount,
    required this.dead,
  });

  final String code;
  final String nodeId;
  final String regionName;
  final RegionSentiment sentiment;
  final double drift;
  final double align;
  final int soloCount;
  final bool dead;
}

class LatticeLink {
  const LatticeLink({
    required this.a,
    required this.b,
    required this.affinity,
    required this.kind,
  });

  final String a;
  final String b;
  final double affinity;
  final LatticeLinkKind kind;
}

class LatticeGraph {
  const LatticeGraph({required this.nodes, required this.links});

  final List<LatticeNode> nodes;
  final List<LatticeLink> links;
}


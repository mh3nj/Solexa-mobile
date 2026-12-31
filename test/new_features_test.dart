import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:solexa_mobile/l10n/solexa_l10n.dart';
import 'package:solexa_mobile/models/solexa_models.dart';
import 'package:solexa_mobile/state/ai_providers.dart';
import 'package:solexa_mobile/state/solexa_store.dart';
import 'package:solexa_mobile/utils/document_reader.dart';

void main() {
  test('all offered languages translate every new key and avoid em dashes', () {
    const keys = [
      'info.title',
      'info.tooltip',
      'info.credit',
      'ai.tab',
      'ai.subtitle',
      'ai.local',
      'ai.online',
      'ai.endpoint',
      'ai.apiKey',
      'ai.model',
      'ai.save',
      'ai.delete',
      'ai.test',
      'ai.connected',
      'ai.failed',
      'ai.enabled',
      'ai.disabled',
      'ai.keyNote',
      'ai.promptLabel',
      'ai.send',
      'ai.response',
      'ai.sending',
      'ai.optionalNote',
      'data.tab',
      'data.backupTitle',
      'data.backupHint',
      'data.exportBackup',
      'data.importBackup',
      'data.imported',
      'data.importFailed',
      'shortcuts.title',
      'shortcuts.button',
      'docs.loadFile',
      'docs.fileTypes',
      'docs.fileLoaded',
      'docs.fileFailed',
      'history.title',
      'history.empty',
      'common.close',
    ];
    for (final lang in SolexaL10n.languages) {
      final l10n = SolexaL10n(lang.$1);
      for (final key in keys) {
        final text = l10n.t(key);
        expect(text, isNot(key), reason: '${lang.$1} missing $key');
        expect(text.contains('—'), isFalse, reason: '${lang.$1} $key has em dash');
      }
    }
    expect(SolexaL10n('fa').t('info.credit').contains('محسن جعفری'), isTrue);
    expect(SolexaL10n('fa').isRtl, isTrue);
    expect(SolexaL10n('de').t('ai.tab'), 'KI-Anbieter');
  });

  test('all eight language dictionaries have identical keys, values and placeholders', () {
    expect(SolexaL10n.supportedCodes.length, 8);
    final enKeys = SolexaL10n.keysFor('en');
    expect(enKeys, isNotEmpty);
    for (final code in SolexaL10n.supportedCodes) {
      expect(SolexaL10n.languages.any((l) => l.$1 == code), isTrue);
      final keys = SolexaL10n.keysFor(code);
      final missing = enKeys.difference(keys);
      final extra = keys.difference(enKeys);
      expect(missing, isEmpty, reason: '$code missing keys: $missing');
      expect(extra, isEmpty, reason: '$code has extra keys: $extra');
      for (final key in enKeys) {
        final l10n = SolexaL10n(code);
        final value = l10n.t(key);
        expect(value.trim(), isNotEmpty, reason: '$code $key is empty');
        expect(value.contains('—'), isFalse, reason: '$code $key has em dash');
        final enPlaceholders = RegExp(r'\{[a-zA-Z]+\}')
            .allMatches(SolexaL10n('en').t(key))
            .map((m) => m.group(0))
            .toSet();
        final langPlaceholders =
            RegExp(r'\{[a-zA-Z]+\}').allMatches(value).map((m) => m.group(0)).toSet();
        expect(langPlaceholders, enPlaceholders, reason: '$code $key placeholder mismatch');
      }
    }
  });

  test('every provider preset name and note is translated in all eight languages', () {
    for (final preset in aiProviderCatalog) {
      final notesKey = 'ai.preset.${preset.id}.notes';
      for (final code in SolexaL10n.supportedCodes) {
        expect(SolexaL10n.hasKey(code, notesKey), isTrue,
            reason: '$code missing $notesKey');
        expect(SolexaL10n(code).t(notesKey), isNot(notesKey));
      }
    }
    for (final id in ['custom-local', 'custom-online']) {
      final nameKey = 'ai.preset.$id.name';
      for (final code in SolexaL10n.supportedCodes) {
        expect(SolexaL10n.hasKey(code, nameKey), isTrue,
            reason: '$code missing $nameKey');
      }
    }
  });

  test('new mobile screens use only translation keys that exist in English', () {
    final files = [
      'lib/screens/ai_providers_screen.dart',
      'lib/screens/more_screen.dart',
      'lib/screens/shell_screen.dart',
      'lib/screens/settings_screen.dart',
      'lib/screens/investigation_workspace_screen.dart',
    ];
    final keyPattern = RegExp(r"l10n\.t\('([^']+)'");
    for (final path in files) {
      final source = File(path).readAsStringSync();
      for (final match in keyPattern.allMatches(source)) {
        final key = match.group(1)!;
        expect(SolexaL10n.hasKey('en', key), isTrue,
            reason: '$path uses missing key $key');
      }
    }
  });

  test('AI provider catalog covers local and online providers and serializes', () {
    final ids = aiProviderCatalog.map((p) => p.id).toSet();
    for (final id in [
      'ollama',
      'lmstudio',
      'vllm',
      'atomic-chat',
      'openrouter',
      'openai',
      'anthropic',
      'gemini',
      'groq',
      'mistral',
      'deepseek',
      'together',
      'xai',
      'perplexity',
      'fireworks',
      'cohere',
      'azure-openai',
      'custom-online',
      'custom-local',
    ]) {
      expect(ids.contains(id), isTrue, reason: 'missing provider $id');
    }
    final created = createAiProviderConfig('openrouter');
    created.apiKey = 'sk-test';
    created.enabled = true;
    final restored = AiProviderConfig.fromJson(
      jsonDecode(jsonEncode(created.toJson())) as Map<String, dynamic>,
    );
    expect(restored.presetId, 'openrouter');
    expect(restored.group, 'online');
    expect(restored.apiKey, 'sk-test');
    expect(restored.enabled, isTrue);
  });

  test('document reader extracts CSV, HTML and plain text bytes', () async {
    final csv = await readDocumentFromBytes('scores.csv', utf8.encode('name,score\nAlpha,95\nBeta,88\n'));
    expect(csv.text.contains('name: Alpha'), isTrue);
    expect(csv.text.contains('score: 95'), isTrue);

    final html = await readDocumentFromBytes(
      'page.html',
      utf8.encode('<html><body><h1>Title</h1><p>Hello &amp; welcome</p><script>x()</script></body></html>'),
    );
    expect(html.text.contains('Title'), isTrue);
    expect(html.text.contains('Hello & welcome'), isTrue);
    expect(html.text.contains('x()'), isFalse);

    final txt = await readDocumentFromBytes('notes.md', utf8.encode('Primary claim text here.'));
    expect(txt.text, 'Primary claim text here.');
  });

  test('store detects contradictions with units, saves run history, exports and restores backups', () async {
    final store = SolexaStore();
    store.addPolicyRule(label: 'Flag mirrors', pattern: 'mirror.example', action: PolicyAction.flag);
    final inv = store.createInvestigation(name: 'Backup Check', objective: 'Verify run history and backup.');
    store.ingestLocalDocument(
      investigationId: inv.id,
      title: 'Spec A',
      domain: 'nist.gov',
      content: 'Battery runtime reaches 18 hours on the standard load.',
    );
    store.ingestLocalDocument(
      investigationId: inv.id,
      title: 'Spec B',
      domain: 'lab.example',
      content: 'Battery runtime reaches 9 hours on the standard load.',
    );
    final analyzed = store.runDeterministicAnalysis(inv.id)!;
    expect(analyzed.contradictions.length, 1);
    expect(analyzed.runHistory.length, 1);
    expect(analyzed.runHistory.first.contradictionsCount, 1);
    expect(analyzed.runHistory.first.divergenceScore, greaterThan(0));

    final backup = store.exportBackupJson();
    final other = SolexaStore();
    final error = await other.importBackupJson(backup);
    expect(error, isNull);
    expect(other.investigations.length, 1);
    expect(other.sources.length, 2);
    expect(other.policyRules.length, 1);
    expect(other.investigations.first.runHistory.length, 1);

    final badError = await other.importBackupJson('{"format":"other"}');
    expect(badError, isNotNull);
  });

  test('store saves and removes AI provider settings locally', () async {
    final store = SolexaStore();
    final config = createAiProviderConfig('ollama');
    config.model = 'llama3.1';
    config.enabled = true;
    await store.saveAiProvider(config);
    expect(store.aiProviders.length, 1);
    expect(store.aiProviders.first.presetId, 'ollama');
    await store.deleteAiProvider('ollama');
    expect(store.aiProviders, isEmpty);
  });

  test('workspace layout is remembered per investigation', () async {
    final store = SolexaStore();
    expect(store.getWorkspaceTab('inv-x', 'earth'), 'earth');
    await store.setWorkspaceTab('inv-x', 'report');
    expect(store.getWorkspaceTab('inv-x', 'earth'), 'report');
  });

  test('RunSnapshot serializes to JSON', () {
    const snapshot = RunSnapshot(
      id: 'run-1',
      timestamp: '2026-01-01T00:00:00Z',
      divergenceScore: 32,
      findingsCount: 2,
      establishedCount: 1,
      probableCount: 1,
      contradictionsCount: 1,
      claim: 'ok',
    );
    final restored = RunSnapshot.fromJson(
      jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>,
    );
    expect(restored.divergenceScore, 32);
    expect(restored.contradictionsCount, 1);
  });
}

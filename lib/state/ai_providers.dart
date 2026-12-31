import 'dart:async';
import 'dart:convert';
import 'dart:io';

class AiProviderPreset {
  const AiProviderPreset({
    required this.id,
    required this.name,
    required this.group,
    required this.format,
    required this.defaultEndpoint,
    required this.defaultModel,
    required this.requiresKey,
    required this.notes,
  });

  final String id;
  final String name;
  final String group;
  final String format;
  final String defaultEndpoint;
  final String defaultModel;
  final bool requiresKey;
  final String notes;
}

class AiProviderConfig {
  AiProviderConfig({
    required this.presetId,
    required this.name,
    required this.group,
    required this.format,
    required this.endpoint,
    required this.apiKey,
    required this.model,
    required this.enabled,
    this.lastStatus,
    this.lastCheckedAt,
  });

  final String presetId;
  String name;
  String group;
  String format;
  String endpoint;
  String apiKey;
  String model;
  bool enabled;
  String? lastStatus;
  String? lastCheckedAt;

  Map<String, dynamic> toJson() => {
        'presetId': presetId,
        'name': name,
        'group': group,
        'format': format,
        'endpoint': endpoint,
        'apiKey': apiKey,
        'model': model,
        'enabled': enabled,
        if (lastStatus != null) 'lastStatus': lastStatus,
        if (lastCheckedAt != null) 'lastCheckedAt': lastCheckedAt,
      };

  static AiProviderConfig fromJson(Map<String, dynamic> json) => AiProviderConfig(
        presetId: json['presetId'] as String? ?? '',
        name: json['name'] as String? ?? json['presetId'] as String? ?? '',
        group: json['group'] == 'local' ? 'local' : 'online',
        format: const ['openai', 'ollama', 'anthropic', 'gemini', 'cohere']
                .contains(json['format'])
            ? json['format'] as String
            : 'openai',
        endpoint: json['endpoint'] as String? ?? '',
        apiKey: json['apiKey'] as String? ?? '',
        model: json['model'] as String? ?? '',
        enabled: json['enabled'] == true,
        lastStatus: json['lastStatus'] as String?,
        lastCheckedAt: json['lastCheckedAt'] as String?,
      );

  AiProviderConfig copy() => AiProviderConfig.fromJson(toJson());
}

class ProviderProbeResult {
  const ProviderProbeResult({required this.ok, required this.models, required this.message});

  final bool ok;
  final List<String> models;
  final String message;
}

class AiChatResult {
  const AiChatResult({required this.ok, required this.text, this.error});

  final bool ok;
  final String text;
  final String? error;
}

const List<AiProviderPreset> aiProviderCatalog = [
  AiProviderPreset(
    id: 'ollama',
    name: 'Ollama',
    group: 'local',
    format: 'ollama',
    defaultEndpoint: 'http://127.0.0.1:11434',
    defaultModel: 'llama3.1',
    requiresKey: false,
    notes: 'Native Ollama API on this device. No key needed.',
  ),
  AiProviderPreset(
    id: 'lmstudio',
    name: 'LM Studio',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:1234/v1',
    defaultModel: 'local-model',
    requiresKey: false,
    notes: 'Start the LM Studio local server with the OpenAI-compatible endpoint.',
  ),
  AiProviderPreset(
    id: 'vllm',
    name: 'vLLM',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:8000/v1',
    defaultModel: 'default',
    requiresKey: false,
    notes: 'OpenAI-compatible server started with vllm serve.',
  ),
  AiProviderPreset(
    id: 'atomic-chat',
    name: 'Atomic Chat',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:1337/v1',
    defaultModel: 'local-model',
    requiresKey: false,
    notes: 'Local OpenAI-compatible server from Atomic Chat. Set the port in its settings if it differs.',
  ),
  AiProviderPreset(
    id: 'llama-cpp',
    name: 'llama.cpp server',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:8080/v1',
    defaultModel: 'default',
    requiresKey: false,
    notes: 'llama-server exposes an OpenAI-compatible endpoint.',
  ),
  AiProviderPreset(
    id: 'localai',
    name: 'LocalAI',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:8080/v1',
    defaultModel: 'default',
    requiresKey: false,
    notes: 'Self-hosted LocalAI OpenAI-compatible endpoint.',
  ),
  AiProviderPreset(
    id: 'jan',
    name: 'Jan',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:1337/v1',
    defaultModel: 'local-model',
    requiresKey: false,
    notes: 'Enable the Jan local API server.',
  ),
  AiProviderPreset(
    id: 'textgen-webui',
    name: 'Text Generation WebUI',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:5000/v1',
    defaultModel: 'default',
    requiresKey: false,
    notes: 'Start Oobabooga with the --api flag.',
  ),
  AiProviderPreset(
    id: 'custom-local',
    name: 'Custom local endpoint',
    group: 'local',
    format: 'openai',
    defaultEndpoint: 'http://127.0.0.1:11434/v1',
    defaultModel: 'default',
    requiresKey: false,
    notes: 'Any OpenAI-compatible server on your machine or local network.',
  ),
  AiProviderPreset(
    id: 'openrouter',
    name: 'OpenRouter',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://openrouter.ai/api/v1',
    defaultModel: 'openai/gpt-4o-mini',
    requiresKey: true,
    notes: 'One key for many models from many vendors.',
  ),
  AiProviderPreset(
    id: 'openai',
    name: 'OpenAI',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.openai.com/v1',
    defaultModel: 'gpt-4o-mini',
    requiresKey: true,
    notes: 'Official OpenAI API.',
  ),
  AiProviderPreset(
    id: 'anthropic',
    name: 'Anthropic Claude',
    group: 'online',
    format: 'anthropic',
    defaultEndpoint: 'https://api.anthropic.com/v1',
    defaultModel: 'claude-3-5-sonnet-latest',
    requiresKey: true,
    notes: 'Anthropic Messages API.',
  ),
  AiProviderPreset(
    id: 'gemini',
    name: 'Google Gemini',
    group: 'online',
    format: 'gemini',
    defaultEndpoint: 'https://generativelanguage.googleapis.com/v1beta',
    defaultModel: 'gemini-2.0-flash',
    requiresKey: true,
    notes: 'Google Generative Language API.',
  ),
  AiProviderPreset(
    id: 'groq',
    name: 'Groq',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.groq.com/openai/v1',
    defaultModel: 'llama-3.3-70b-versatile',
    requiresKey: true,
    notes: 'Fast inference API with an OpenAI-compatible endpoint.',
  ),
  AiProviderPreset(
    id: 'mistral',
    name: 'Mistral AI',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.mistral.ai/v1',
    defaultModel: 'mistral-large-latest',
    requiresKey: true,
    notes: 'Mistral platform API.',
  ),
  AiProviderPreset(
    id: 'deepseek',
    name: 'DeepSeek',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.deepseek.com/v1',
    defaultModel: 'deepseek-chat',
    requiresKey: true,
    notes: 'DeepSeek API.',
  ),
  AiProviderPreset(
    id: 'together',
    name: 'Together AI',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.together.xyz/v1',
    defaultModel: 'meta-llama/Llama-3.3-70B-Instruct-Turbo',
    requiresKey: true,
    notes: 'Together hosted open models.',
  ),
  AiProviderPreset(
    id: 'xai',
    name: 'xAI Grok',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.x.ai/v1',
    defaultModel: 'grok-2-latest',
    requiresKey: true,
    notes: 'xAI API.',
  ),
  AiProviderPreset(
    id: 'perplexity',
    name: 'Perplexity',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.perplexity.ai',
    defaultModel: 'sonar',
    requiresKey: true,
    notes: 'Perplexity chat completions API.',
  ),
  AiProviderPreset(
    id: 'fireworks',
    name: 'Fireworks AI',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.fireworks.ai/inference/v1',
    defaultModel: 'accounts/fireworks/models/llama-v3p1-8b-instruct',
    requiresKey: true,
    notes: 'Fireworks inference API.',
  ),
  AiProviderPreset(
    id: 'cohere',
    name: 'Cohere',
    group: 'online',
    format: 'cohere',
    defaultEndpoint: 'https://api.cohere.com/v2',
    defaultModel: 'command-r-plus',
    requiresKey: true,
    notes: 'Cohere Chat v2 API.',
  ),
  AiProviderPreset(
    id: 'huggingface',
    name: 'Hugging Face Router',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://router.huggingface.co/v1',
    defaultModel: 'meta-llama/Llama-3.1-8B-Instruct',
    requiresKey: true,
    notes: 'Hugging Face inference router, OpenAI-compatible.',
  ),
  AiProviderPreset(
    id: 'azure-openai',
    name: 'Azure OpenAI',
    group: 'online',
    format: 'openai',
    defaultEndpoint:
        'https://YOUR-RESOURCE.openai.azure.com/openai/deployments/YOUR-DEPLOYMENT',
    defaultModel: 'YOUR-DEPLOYMENT',
    requiresKey: true,
    notes: 'Set endpoint to the deployment URL. SOLEXA adds api-version when missing.',
  ),
  AiProviderPreset(
    id: 'custom-online',
    name: 'Custom OpenAI-compatible API',
    group: 'online',
    format: 'openai',
    defaultEndpoint: 'https://api.example.com/v1',
    defaultModel: 'default',
    requiresKey: true,
    notes: 'Any online API with an OpenAI-compatible chat endpoint.',
  ),
];

AiProviderPreset? findAiPreset(String id) {
  for (final p in aiProviderCatalog) {
    if (p.id == id) return p;
  }
  return null;
}

AiProviderConfig createAiProviderConfig(String presetId) {
  final preset = findAiPreset(presetId);
  if (preset == null) {
    return AiProviderConfig(
      presetId: presetId,
      name: presetId,
      group: 'online',
      format: 'openai',
      endpoint: '',
      apiKey: '',
      model: '',
      enabled: true,
    );
  }
  return AiProviderConfig(
    presetId: preset.id,
    name: preset.name,
    group: preset.group,
    format: preset.format,
    endpoint: preset.defaultEndpoint,
    apiKey: '',
    model: preset.defaultModel,
    enabled: true,
  );
}

String _trimSlash(String url) => url.trim().replaceAll(RegExp(r'/+$'), '');
bool _isAzure(String endpoint) => endpoint.toLowerCase().contains('.openai.azure.com');

Map<String, String> _headers(AiProviderConfig config) {
  final headers = <String, String>{};
  final key = config.apiKey.trim();
  if (config.format == 'anthropic') {
    if (key.isNotEmpty) headers['x-api-key'] = key;
    headers['anthropic-version'] = '2023-06-01';
  } else if (config.format == 'gemini') {
    // Key is passed as query parameter.
  } else if (config.format == 'openai' && _isAzure(config.endpoint)) {
    if (key.isNotEmpty) headers['api-key'] = key;
  } else if (key.isNotEmpty) {
    headers['Authorization'] = 'Bearer $key';
  }
  return headers;
}

Future<(int, String)> _httpJson(String method, String url, Map<String, String> headers, [String? body]) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.openUrl(method, Uri.parse(url));
    headers.forEach((k, v) => request.headers.set(k, v));
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(body);
    }
    final response = await request.close().timeout(const Duration(seconds: 120));
    final text = await utf8.decoder.bind(response).join();
    return (response.statusCode, text);
  } finally {
    client.close(force: true);
  }
}

String _errorFromBody(int status, String body) {
  try {
    final parsed = jsonDecode(body);
    if (parsed is Map) {
      final err = parsed['error'];
      if (err is String) return 'HTTP $status: $err';
      if (err is Map && err['message'] is String) return 'HTTP $status: ${err['message']}';
      if (parsed['message'] is String) return 'HTTP $status: ${parsed['message']}';
    }
  } catch (_) {}
  return body.isEmpty ? 'HTTP $status' : 'HTTP $status: ${body.substring(0, body.length > 200 ? 200 : body.length)}';
}

Future<ProviderProbeResult> probeProviderEndpoint(AiProviderConfig config) async {
  final base = _trimSlash(config.endpoint);
  if (base.isEmpty) {
    return const ProviderProbeResult(ok: false, models: [], message: 'Endpoint is empty.');
  }
  try {
    String url;
    if (config.format == 'ollama') {
      url = '$base/api/tags';
    } else if (config.format == 'gemini') {
      url = '$base/models?key=${Uri.encodeQueryComponent(config.apiKey.trim())}';
    } else if (config.format == 'openai' && _isAzure(base) && !base.contains('api-version=')) {
      url = '$base?api-version=2024-06-01';
    } else {
      url = '$base/models';
    }
    final (status, body) = await _httpJson('GET', url, _headers(config));
    if (status < 200 || status >= 300) {
      return ProviderProbeResult(ok: false, models: const [], message: _errorFromBody(status, body));
    }
    final models = <String>[];
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final data = decoded['data'];
      if (data is List) {
        for (final item in data) {
          if (item is Map && item['id'] is String) models.add(item['id'] as String);
        }
      }
      final list = decoded['models'];
      if (list is List) {
        for (final item in list) {
          if (item is Map && item['name'] is String) {
            models.add((item['name'] as String).replaceFirst(RegExp(r'^models/'), ''));
          }
        }
      }
    }
    return ProviderProbeResult(ok: true, models: models, message: 'Endpoint answered.');
  } catch (err) {
    return ProviderProbeResult(ok: false, models: const [], message: err.toString());
  }
}

Future<AiChatResult> runProviderChatRequest(
  AiProviderConfig config,
  String prompt, {
  String system = 'You are a careful research assistant. Be concise and do not invent facts.',
}) async {
  final base = _trimSlash(config.endpoint);
  final model = config.model.trim();
  if (base.isEmpty) return const AiChatResult(ok: false, text: '', error: 'Endpoint is empty.');
  if (model.isEmpty) return const AiChatResult(ok: false, text: '', error: 'Model is empty.');
  if (prompt.trim().isEmpty) return const AiChatResult(ok: false, text: '', error: 'Prompt is empty.');
  try {
    late String url;
    late Map<String, dynamic> payload;
    if (config.format == 'ollama') {
      url = '$base/api/chat';
      payload = {
        'model': model,
        'stream': false,
        'messages': [
          {'role': 'system', 'content': system},
          {'role': 'user', 'content': prompt},
        ],
      };
    } else if (config.format == 'anthropic') {
      url = '$base/messages';
      payload = {
        'model': model,
        'max_tokens': 1024,
        'system': system,
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
      };
    } else if (config.format == 'gemini') {
      url =
          '$base/models/${Uri.encodeComponent(model)}:generateContent?key=${Uri.encodeQueryComponent(config.apiKey.trim())}';
      payload = {
        'systemInstruction': {
          'parts': [
            {'text': system},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt},
            ],
          },
        ],
      };
    } else if (config.format == 'cohere') {
      url = '$base/chat';
      payload = {
        'model': model,
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
      };
    } else {
      if (_isAzure(base)) {
        url = base.contains('api-version=')
            ? '$base/chat/completions'
            : '$base/chat/completions?api-version=2024-06-01';
      } else {
        url = '$base/chat/completions';
      }
      payload = {
        'model': model,
        'temperature': 0.2,
        'stream': false,
        'messages': [
          {'role': 'system', 'content': system},
          {'role': 'user', 'content': prompt},
        ],
      };
    }
    final headers = _headers(config)..['Content-Type'] = 'application/json';
    final (status, body) = await _httpJson('POST', url, headers, jsonEncode(payload));
    if (status < 200 || status >= 300) {
      return AiChatResult(ok: false, text: '', error: _errorFromBody(status, body));
    }
    final decoded = jsonDecode(body);
    String text = '';
    if (decoded is Map) {
      if (config.format == 'ollama') {
        text = (decoded['message'] is Map ? decoded['message']['content'] : '')?.toString() ?? '';
      } else if (config.format == 'anthropic') {
        final content = decoded['content'];
        if (content is List) {
          text = content
              .whereType<Map>()
              .where((c) => c['type'] == 'text' && c['text'] != null)
              .map((c) => c['text'].toString())
              .join('\n');
        }
      } else if (config.format == 'gemini') {
        final candidates = decoded['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final parts = candidates.first['content']?['parts'];
          if (parts is List) {
            text = parts.whereType<Map>().map((p) => p['text']?.toString() ?? '').join();
          }
        }
      } else if (config.format == 'cohere') {
        final message = decoded['message'];
        if (message is Map && message['content'] is List) {
          text = (message['content'] as List)
              .whereType<Map>()
              .map((c) => c['text']?.toString() ?? '')
              .join();
        } else if (decoded['text'] != null) {
          text = decoded['text'].toString();
        }
      } else {
        final choices = decoded['choices'];
        if (choices is List && choices.isNotEmpty) {
          final content = choices.first['message']?['content'];
          if (content is String) {
            text = content;
          } else if (content is List) {
            text = content.whereType<Map>().map((p) => p['text']?.toString() ?? '').join();
          }
        }
      }
    }
    return AiChatResult(ok: true, text: text);
  } catch (err) {
    return AiChatResult(ok: false, text: '', error: err.toString());
  }
}

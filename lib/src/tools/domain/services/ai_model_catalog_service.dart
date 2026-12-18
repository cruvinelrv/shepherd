import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ollama_url_helper.dart';
import '../../../i18n/i18n.dart';

class AiModelCatalogService {
  /// The Gemini model used when nothing was chosen. Google stops serving
  /// older ones to new accounts, so this is the one place to bump.
  static const String defaultGeminiModel = 'gemini-3.8-flash';

  /// Default advanced Gemini model for the `advanced` profile fallback.
  static const String defaultGeminiProModel = 'gemini-4-carbon';

  /// Default Anthropic model when nothing was chosen.
  static const String defaultAnthropicModel = 'claude-sonnet-5-5';

  /// A tip for the user when a provider says the chosen model is gone, or null
  /// when the error is about something else.
  static String? unavailableModelHint(Object error) {
    final m = error.toString().toLowerCase();
    final gone = m.contains('no longer available') ||
        m.contains('is not found') ||
        m.contains('model_not_found') ||
        m.contains('deprecated');
    if (!gone) return null;
    return t('model.gone');
  }

  static const Map<String, List<String>> defaultModels = {
    'gemini': [
      'gemini-3.8-flash',
      'gemini-4-hydrogen',
      'gemini-4-carbon',
      'gemini-3.5-flash-lite',
      'gemini-2.5-flash',
    ],
    'openai': [
      'gpt-6.2-sol',
      'gpt-6.3-astra',
      'gpt-6-luna',
      'gpt-4o',
      'gpt-4o-mini',
      'o3-mini',
    ],
    'anthropic': [
      'claude-sonnet-5-5',
      'claude-opus-5-5',
      'claude-haiku-5-5',
      'claude-sonnet-5',
      'claude-sonnet-4-6',
      'claude-opus-4-6',
    ],
    'ollama': [
      'qwen2.5-coder:14b',
      'qwen2.5-coder:7b',
      'deepseek-r1:14b',
      'gemma3:12b',
      'llama3.1',
      'deepseek-r1',
      'mistral',
      'codellama',
    ],
    'opencode': [
      'qwen3.8-max',
      'deepseek-v4.1-flash',
      'deepseek-v4-pro',
      'gpt-5',
      'gpt-5.1',
      'claude-sonnet-5',
      'claude-opus-5',
      'gemini-3.8-flash',
      'minimax-m3',
      'glm-5.3',
      'kimi-k3',
    ],
    'local_ai': [
      'llama-3.2-3b',
      'deepseek-r1-distill-qwen-7b',
      'qwen2.5-coder-7b',
      'mistral-7b-instruct',
      'local-model',
    ],
  };

  /// Returns known models for a provider by combining default models
  /// and any user-added or saved models.
  static List<String> getKnownModels(String providerId,
      {List<String>? userModels}) {
    final defaults = defaultModels[providerId.toLowerCase()] ?? [];
    final set = <String>{...defaults};
    if (userModels != null) {
      set.addAll(userModels);
    }
    return set.toList();
  }

  /// Fetches the updated model list directly from the provider's API in real time.
  Future<List<String>> fetchOnlineModels({
    required String providerId,
    String? apiKey,
    String? baseUrl,
  }) async {
    final normProvider = providerId.toLowerCase();

    try {
      if (normProvider == 'gemini') {
        if (apiKey == null || apiKey.isEmpty) return [];
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
        );
        final resp = await http.get(uri).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = data['models'] as List<dynamic>? ?? [];
          final models = <String>[];
          for (final item in list) {
            final name = item['name']?.toString() ?? '';
            final cleanName = name.replaceFirst('models/', '');
            final methods =
                item['supportedGenerationMethods'] as List<dynamic>? ?? [];
            if (methods.contains('generateContent') &&
                !cleanName.contains('embedding')) {
              models.add(cleanName);
            }
          }
          models.sort();
          return models;
        }
      } else if (normProvider == 'openai' &&
          (baseUrl == null || baseUrl.isEmpty)) {
        if (apiKey == null || apiKey.isEmpty) return [];
        final uri = Uri.parse('https://api.openai.com/v1/models');
        final resp = await http.get(uri, headers: {
          'Authorization': 'Bearer $apiKey',
        }).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = data['data'] as List<dynamic>? ?? [];
          final models = <String>[];
          for (final item in list) {
            final id = item['id']?.toString() ?? '';
            if (id.startsWith('gpt-') ||
                id.startsWith('o1') ||
                id.startsWith('o3') ||
                id.startsWith('o4') ||
                id.startsWith('chatgpt-')) {
              models.add(id);
            }
          }
          models.sort();
          return models;
        }
      } else if (normProvider == 'anthropic') {
        if (apiKey == null || apiKey.isEmpty) return [];
        final uri = Uri.parse('https://api.anthropic.com/v1/models');
        final resp = await http.get(uri, headers: {
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
        }).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = data['data'] as List<dynamic>? ?? [];
          final models = <String>[];
          for (final item in list) {
            final id = item['id']?.toString() ?? '';
            models.add(id);
          }
          models.sort();
          return models;
        }
      } else if (normProvider == 'ollama') {
        final host = OllamaUrlHelper.normalize(baseUrl);
        final uri = Uri.parse('$host/api/tags');
        final resp = await http.get(uri).timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = data['models'] as List<dynamic>? ?? [];
          final models = <String>[];
          for (final item in list) {
            final name = item['name']?.toString() ?? '';
            if (name.isNotEmpty) {
              models.add(name);
            }
          }
          models.sort();
          return models;
        }
      } else if (normProvider == 'opencode' ||
          normProvider == 'local_ai' ||
          normProvider == 'lan_ai' ||
          (normProvider == 'openai' && baseUrl != null && baseUrl.isNotEmpty)) {
        final defaultBase = normProvider == 'opencode'
            ? 'https://opencode.ai/zen/v1'
            : 'http://localhost:1234/v1';
        final hostUrl = LanAiHelper.normalize(baseUrl, defaultUrl: defaultBase);
        final uri = Uri.parse(LanAiHelper.buildModelsUrl(hostUrl));
        final headers = <String, String>{};
        if (apiKey != null && apiKey.isNotEmpty) {
          headers['Authorization'] = 'Bearer $apiKey';
        }
        final resp = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = (data['data'] ?? data['models']) as List<dynamic>? ?? [];
          final models = <String>[];
          for (final item in list) {
            final id = item['id']?.toString() ?? item['name']?.toString() ?? '';
            if (id.isNotEmpty) models.add(id);
          }
          models.sort();
          return models;
        }
      }
    } catch (_) {
      // Ignore network failures or timeouts and return empty for local fallback
    }

    return [];
  }
}

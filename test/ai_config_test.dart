import 'dart:io';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_writer/yaml_writer.dart';
import 'package:shepherd/src/tools/domain/services/ai_config_service.dart';
import 'package:shepherd/src/tools/domain/services/ai_model_catalog_service.dart';
import 'package:shepherd/src/tools/domain/services/ollama_url_helper.dart';

void main() {
  group('AiConfigModel', () {
    test('carrega formato legado com retrocompatibilidade total', () {
      const yamlStr = '''
provider: gemini
model: gemini-3.8-flash
apiKey: AIzaSyTestKey123
''';
      final loaded = loadYaml(yamlStr);
      final config = AiConfigModel.fromYaml(loaded);

      expect(config.activeProvider, equals('gemini'));
      expect(config.activeModel, equals('gemini-3.8-flash'));
      expect(config.provider, equals('gemini'));
      expect(config.model, equals('gemini-3.8-flash'));
      expect(config.apiKey, equals('AIzaSyTestKey123'));
      expect(config.providers.containsKey('gemini'), isTrue);
    });

    test('carrega e serializa formato multi-provedor novo', () {
      const yamlStr = '''
active_provider: openai
active_model: gpt-4o
providers:
  gemini:
    apiKey: AIzaSy111
    default_model: gemini-2.5-flash
    known_models:
      - gemini-2.5-flash
      - gemini-2.5-pro
  openai:
    apiKey: sk-proj-222
    default_model: gpt-4o
    known_models:
      - gpt-4o
      - o3-mini
  ollama:
    baseUrl: http://localhost:11434
    default_model: llama3.1
''';
      final loaded = loadYaml(yamlStr);
      final config = AiConfigModel.fromYaml(loaded);

      expect(config.activeProvider, equals('openai'));
      expect(config.activeModel, equals('gpt-4o'));
      expect(config.apiKey, equals('sk-proj-222'));
      expect(config.providers.length, equals(3));

      final gemini = config.providers['gemini']!;
      expect(gemini.apiKey, equals('AIzaSy111'));
      expect(gemini.defaultModel, equals('gemini-2.5-flash'));
      expect(gemini.knownModels, contains('gemini-2.5-pro'));

      final ollama = config.providers['ollama']!;
      expect(ollama.baseUrl, equals('http://localhost:11434'));
      expect(ollama.defaultModel, equals('llama3.1'));

      final map = config.toMap();
      expect(map['active_provider'], equals('openai'));
      expect(map['active_model'], equals('gpt-4o'));
      expect(
          (map['providers'] as Map)['gemini']['apiKey'], equals('AIzaSy111'));
    });

    test('carrega e resolve perfis de slots multilíngues (EN / PT / ES)', () {
      const yamlStr = '''
active_profile: medium
slots:
  advanced:
    provider: anthropic
    model: claude-3-7-sonnet
  medium:
    provider: gemini
    model: gemini-2.5-flash
  local:
    provider: local_ai
    model: deepseek-r1
providers:
  gemini:
    apiKey: key1
    default_model: gemini-2.5-flash
  anthropic:
    apiKey: key2
    default_model: claude-3-7-sonnet
  local_ai:
    baseUrl: http://192.168.1.100:1234/v1
    default_model: deepseek-r1
''';
      final loaded = loadYaml(yamlStr);
      final config = AiConfigModel.fromYaml(loaded);

      expect(config.activeProfile, equals('medium'));
      expect(config.advanced?.model, equals('claude-3-7-sonnet'));
      expect(config.medium?.model, equals('gemini-2.5-flash'));
      expect(config.local?.model, equals('deepseek-r1'));

      // Resolução multilíngue para Advanced
      expect(config.resolveProfileSlot('advanced').model,
          equals('claude-3-7-sonnet'));
      expect(config.resolveProfileSlot('avancado').model,
          equals('claude-3-7-sonnet'));
      expect(config.resolveProfileSlot('avanzado').model,
          equals('claude-3-7-sonnet'));
      expect(
          config.resolveProfileSlot('deep').model, equals('claude-3-7-sonnet'));

      // Resolução multilíngue para Medium
      expect(config.resolveProfileSlot('medium').model,
          equals('gemini-2.5-flash'));
      expect(
          config.resolveProfileSlot('medio').model, equals('gemini-2.5-flash'));
      expect(
          config.resolveProfileSlot('fast').model, equals('gemini-2.5-flash'));

      // Resolução multilíngue para Local
      expect(config.resolveProfileSlot('local').model, equals('deepseek-r1'));
    });

    test(
        'copyWith atualiza activeProvider e activeModel preservando configurações existentes',
        () {
      final config = AiConfigModel(
        activeProvider: 'gemini',
        activeModel: 'gemini-2.5-flash',
        providers: {
          'openai': const AiProviderConfigModel(
            id: 'openai',
            apiKey: 'sk-test-123',
            defaultModel: 'gpt-4o',
          ),
        },
      );

      final updated = config.copyWith(
        activeProvider: 'openai',
        activeModel: 'gpt-4o',
      );

      expect(updated.activeProvider, equals('openai'));
      expect(updated.activeModel, equals('gpt-4o'));
      expect(updated.providers['openai']?.apiKey, equals('sk-test-123'));
    });
  });

  group('AiModelCatalogService', () {
    test('retorna modelos padrão e adiciona modelos customizados do usuário',
        () {
      final models = AiModelCatalogService.getKnownModels(
        'gemini',
        userModels: ['gemini-custom-experiment'],
      );

      expect(models, contains('gemini-2.5-flash'));
      expect(models, contains('gemini-custom-experiment'));
    });
  });

  group('OllamaUrlHelper', () {
    test('normaliza URLs locais e em máquinas na rede local (LAN)', () {
      expect(OllamaUrlHelper.normalize(null), equals('http://localhost:11434'));
      expect(OllamaUrlHelper.normalize(''), equals('http://localhost:11434'));
      expect(OllamaUrlHelper.normalize('192.168.1.50:11434'),
          equals('http://192.168.1.50:11434'));
      expect(OllamaUrlHelper.normalize('http://192.168.1.50:11434/'),
          equals('http://192.168.1.50:11434'));
      expect(OllamaUrlHelper.normalize('my-gpu.local:11434'),
          equals('http://my-gpu.local:11434'));
      expect(
          OllamaUrlHelper.normalize('https://custom-ollama.internal:11434///'),
          equals('https://custom-ollama.internal:11434'));
    });
  });

  group('OpenCode Zen Integration', () {
    test('retorna catálogo padrão para opencode contendo modelos modernos', () {
      final models = AiModelCatalogService.getKnownModels('opencode');
      expect(models, contains('qwen3.8-max'));
      expect(models, contains('deepseek-v4-pro'));
      expect(models, contains('claude-sonnet-5'));
    });

    test('serializa e deserializa provedor opencode no AiConfigModel', () {
      final config = AiConfigModel(
        activeProvider: 'opencode',
        activeModel: 'qwen3.8-max',
        providers: {
          'opencode': const AiProviderConfigModel(
            id: 'opencode',
            apiKey: 'opencode-key-test',
            baseUrl: 'https://opencode.ai/zen/v1',
            defaultModel: 'qwen3.8-max',
            knownModels: ['qwen3.8-max', 'deepseek-v4-pro'],
          ),
        },
      );

      final yaml = YamlWriter().write(config.toMap());
      expect(yaml, contains('opencode'));
      expect(yaml, contains('https://opencode.ai/zen/v1'));
      expect(yaml, contains('qwen3.8-max'));

      final loaded = AiConfigModel.fromYaml(loadYaml(yaml));
      expect(loaded.activeProvider, equals('opencode'));
      expect(loaded.activeModel, equals('qwen3.8-max'));
      expect(loaded.providers['opencode']?.apiKey, equals('opencode-key-test'));
      expect(loaded.providers['opencode']?.baseUrl,
          equals('https://opencode.ai/zen/v1'));
    });
  });

  group('AiConfig persistence, privacy & security', () {
    test('preserves telemetry: false, rag_max_file_kb, and slots across saves',
        () {
      final tmpWs = Directory.systemTemp.createTempSync('shepherd_ai_ws_');
      final tmpHome = Directory.systemTemp.createTempSync('shepherd_ai_home_');
      addTearDown(() {
        tmpWs.deleteSync(recursive: true);
        tmpHome.deleteSync(recursive: true);
      });

      const yamlStr = '''
active_provider: gemini
active_model: gemini-3.8-flash
active_profile: advanced
rag_max_file_kb: 512
telemetry: false
slots:
  advanced:
    provider: anthropic
    model: claude-sonnet-5-5
  medium:
    provider: gemini
    model: gemini-3.8-flash
providers:
  gemini:
    apiKey: test-key
    default_model: gemini-3.8-flash
''';
      final parsed = AiConfigModel.fromYaml(loadYaml(yamlStr));
      expect(parsed.telemetry, isFalse);
      expect(parsed.ragMaxFileKb, equals(512));
      expect(parsed.activeProfile, equals('advanced'));

      // Copy and save via plain AiConfigEntity to ensure no fields are dropped.
      final service = AiConfigService(baseDir: tmpWs, homeDir: tmpHome);
      final entity = AiConfigEntity(
        activeProvider: parsed.activeProvider,
        activeModel: parsed.activeModel,
        activeProfile: parsed.activeProfile,
        advanced: parsed.advanced,
        medium: parsed.medium,
        local: parsed.local,
        providers: parsed.providers,
        ragMaxFileKb: parsed.ragMaxFileKb,
        telemetry: parsed.telemetry,
      );
      service.save(entity);

      final reloaded = service.load(checkGlobal: false);
      expect(reloaded, isNotNull);
      expect(reloaded!.telemetry, isFalse);
      expect(reloaded.ragMaxFileKb, equals(512));
      expect(reloaded.activeProfile, equals('advanced'));
      expect(reloaded.advanced?.model, equals('claude-sonnet-5-5'));
      expect(reloaded.medium?.model, equals('gemini-3.8-flash'));

      if (!Platform.isWindows) {
        final mode =
            File('${tmpWs.path}/.shepherd/ai_config.yaml').statSync().mode &
                0x1FF;
        expect(mode, equals(0x180), reason: 'must be chmod 600');
      }
    });

    test('saves globally with chmod 600 and falls back to global on load', () {
      final tmpWs = Directory.systemTemp.createTempSync('shepherd_ai_ws2_');
      final tmpHome = Directory.systemTemp.createTempSync('shepherd_ai_home2_');
      addTearDown(() {
        tmpWs.deleteSync(recursive: true);
        tmpHome.deleteSync(recursive: true);
      });

      final service = AiConfigService(baseDir: tmpWs, homeDir: tmpHome);
      service.save(
        const AiConfigModel(
          activeProvider: 'gemini',
          activeModel: 'gemini-3.8-flash',
          telemetry: false,
        ),
        global: true,
      );

      final globalFile = File('${tmpHome.path}/.shepherd/ai_config.yaml');
      expect(globalFile.existsSync(), isTrue);
      expect(File('${tmpWs.path}/.shepherd/ai_config.yaml').existsSync(),
          isFalse);

      final loaded = service.load();
      expect(loaded?.activeModel, equals('gemini-3.8-flash'));
      expect(loaded?.telemetry, isFalse);

      if (!Platform.isWindows) {
        final mode = globalFile.statSync().mode & 0x1FF;
        expect(mode, equals(0x180));
      }
    });

    test('advanced profile fallback uses modern models', () {
      const geminiOnly = AiConfigModel(
        activeProvider: 'gemini',
        activeModel: 'gemini-3.8-flash',
      );
      expect(
        geminiOnly.resolveProfileSlot('advanced').model,
        equals(AiModelCatalogService.defaultGeminiProModel),
      );

      const withAnthropic = AiConfigModel(
        activeProvider: 'gemini',
        activeModel: 'gemini-3.8-flash',
        providers: {
          'anthropic': AiProviderConfigModel(
            id: 'anthropic',
            defaultModel: 'claude-sonnet-5-5',
          ),
        },
      );
      expect(
        withAnthropic.resolveProfileSlot('advanced').model,
        equals(AiModelCatalogService.defaultAnthropicModel),
      );
    });
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influencor/features/assistant/application/assistant_providers.dart';
import 'package:influencor/features/assistant/data/assistant_config_store.dart';
import 'package:influencor/features/assistant/data/degany_env.dart';
import 'package:influencor/features/assistant/data/degany_remote.dart';
import 'package:influencor/features/assistant/domain/llm_provider.dart';
import 'package:path/path.dart' as p;

const _build = DeganyEnv(
  userModels: false,
  provider: LlmProviderKind.deepseek,
  apiKey: 'app-token',
  baseUrl: 'https://site.example/api/degany/v1',
);

String _json({
  bool ready = true,
  bool userModels = false,
  String provider = 'deepseek',
  String model = '',
}) =>
    jsonEncode({
      'ready': ready,
      'userModels': userModels,
      'provider': provider,
      'model': model,
    });

void main() {
  const none = AssistantConfig();
  const own = AssistantConfig(
    providers: {LlmProviderKind.openai: ProviderSettings(apiKey: 'sk-user')},
  );
  DeganyRemote remote(String json) => DeganyRemote.parse(jsonDecode(json))!;

  group('withRemote', () {
    test('the website sets the provider and the model, not the address', () {
      final c = _build
          .withRemote(remote(_json(provider: 'openai', model: 'gpt-5-mini')))
          .apply(none);
      expect(c.provider, LlmProviderKind.openai);
      expect(c.model, 'gpt-5-mini');
      expect(c.baseUrl, _build.baseUrl);
      expect(c.current.apiKey, 'app-token');
      expect(c.isReady, isTrue);
    });

    test('opens or closes the user settings', () {
      final open = _build.withRemote(remote(_json(userModels: true)));
      expect(open.userModels, isTrue);
      expect(open.apply(own).current.apiKey, 'sk-user');
      expect(open.apply(none).current.apiKey, 'app-token');
      final closed = _build.withRemote(remote(_json()));
      expect(closed.apply(own).current.apiKey, 'app-token');
    });

    test('a relay that is not ready counts as not connected', () {
      expect(
          _build.withRemote(remote(_json(ready: false))).apply(none).isReady,
          isFalse);
    });

    test('a provider the relay cannot speak to keeps the build model', () {
      for (final name in ['anthropic', 'gemini', 'ollama', 'nope', '']) {
        final env =
            _build.withRemote(remote(_json(provider: name, model: 'x')));
        expect(env.provider, LlmProviderKind.deepseek, reason: name);
        expect(env.model, '', reason: name);
      }
    });

    test('ignored by a build that does not use the relay', () {
      const direct =
          DeganyEnv(provider: LlmProviderKind.openai, apiKey: 'sk-build');
      expect(direct.remoteConfigUri, isNull);
      expect(identical(direct.withRemote(remote(_json())), direct), isTrue);
      expect(
          const DeganyEnv(baseUrl: 'http://site.example/api/degany/v1')
              .remoteConfigUri,
          isNull);
      expect(_build.remoteConfigUri.toString(),
          'https://site.example/api/degany/config');
    });

    test('unusable answers are refused', () {
      expect(DeganyRemote.parse(null), isNull);
      expect(DeganyRemote.parse(const {}), isNull);
      expect(DeganyRemote.parse(const {'ready': 1, 'userModels': true}),
          isNull);
    });
  });

  group('controller', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('degany_remote'));
    tearDown(() => dir.deleteSync(recursive: true));

    ProviderContainer container(Future<http.Response> Function() answer) {
      final c = ProviderContainer(overrides: [
        deganyBuildEnvProvider.overrideWithValue(_build),
        deganyRemoteServiceProvider.overrideWithValue(DeganyRemoteService(
          client: MockClient((_) => answer()),
          file: () async => File(p.join(dir.path, 'degany_remote.json')),
        )),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    /// Waits for the settings to reach [model], however slow the machine.
    Future<void> untilModel(ProviderContainer c, String model) async {
      for (var i = 0; i < 500 && c.read(deganyEnvProvider).model != model; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(c.read(deganyEnvProvider).model, model);
    }

    test('follows the website, again when the app comes back to the front',
        () async {
      var body = _json(model: 'deepseek-chat');
      final c = container(() async => http.Response(body, 200));
      c.listen(deganyEnvProvider, (_, __) {});
      await untilModel(c, 'deepseek-chat');

      body = _json(model: 'deepseek-reasoner', userModels: true);
      final binding = WidgetsBinding.instance;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await untilModel(c, 'deepseek-reasoner');
      expect(c.read(deganyEnvProvider).userModels, isTrue);
    });

    test('offline, the last settings received still apply', () async {
      final online =
          container(() async => http.Response(_json(model: 'm-1'), 200));
      online.listen(deganyEnvProvider, (_, __) {});
      await untilModel(online, 'm-1');

      final offline = container(() async => throw const SocketException('off'));
      offline.listen(deganyEnvProvider, (_, __) {});
      await untilModel(offline, 'm-1');
    });

    test('an error page changes nothing', () async {
      final c = container(() async => http.Response('<html>', 200));
      c.listen(deganyEnvProvider, (_, __) {});
      await c.read(deganyRemoteProvider.notifier).refresh();
      expect(identical(c.read(deganyEnvProvider), _build), isTrue);
    });
  });
}

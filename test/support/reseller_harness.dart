import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influencor/app/app.dart';
import 'package:influencor/app/router.dart';
import 'package:influencor/core/providers/settings_providers.dart';
import 'package:influencor/core/providers/workspace_providers.dart';
import 'package:influencor/core/services/settings_service.dart';
import 'package:influencor/features/reseller/application/session.dart';
import 'package:influencor/features/reseller/data/api/json.dart';
import 'package:influencor/features/reseller/data/api/reseller_api.dart';
import 'package:influencor/features/reseller/data/session_store.dart';
import 'package:influencor/features/reseller/l10n/space_text.dart';
import 'package:influencor/shared/enums/enums.dart';

/// Answers recorded from a real poma-original server filled with demo data, for
/// a validated reseller (`full`) and a « Revendeur simple » (`lite`).
final Map<String, dynamic> recorded =
    (jsonDecode(File('test/fixtures/reseller_api.json').readAsStringSync())
            as Map)
        .cast<String, dynamic>();

Json recordedJson(String tier, String key) =>
    (((recorded[tier] as Map)[key] as Map)['json'] as Map)
        .cast<String, dynamic>();

/// In-memory settings (the real service reads a file through path_provider).
class FakeSettings extends SettingsService {
  FakeSettings(this.value);
  AppSettings value;

  @override
  Future<AppSettings> load() async => value;

  @override
  Future<void> save(AppSettings settings) async => value = settings;
}

class FakeWorkspace extends WorkspaceController {
  @override
  Future<String?> build() async => '/tmp/ws';
}

class FakeStore implements SessionStore {
  FakeStore([this.session]);
  SpaceSession? session;

  @override
  Future<SpaceSession?> read() async => session;

  @override
  Future<void> write(SpaceSession session) async => this.session = session;

  @override
  Future<void> clear() async => session = null;
}

/// The server: recorded answers, unless a test sets its own.
class FakeServer {
  FakeServer({this.tier = 'full'});

  String tier;
  final requests = <http.Request>[];

  /// `'POST /api/reseller/withdrawals'` → (status, body).
  final answers = <String, (int, Json)>{};
  var offline = false;

  /// Keeps every answer waiting until completed.
  Completer<void>? gate;

  Iterable<http.Request> sent(String method, String path) =>
      requests.where((r) => r.method == method && r.url.path == path);

  /// The stream of changes, once a test sets it; a 404 otherwise, as with a
  /// server that does not have it yet.
  StreamController<List<int>>? live;

  /// Announces a change, as the server does.
  void announce(List<String> topics, {String id = 'c-1'}) => live!
      .add(utf8.encode('id: $id\ndata: ${jsonEncode({'topics': topics})}\n\n'));

  late final http.Client client = _LiveClient(this);

  late final _answers = MockClient((request) async {
    requests.add(request);
    await gate?.future;
    if (offline) throw http.ClientException('no network');
    final path = request.url.path;
    http.Response json(int status, Object? body) =>
        http.Response.bytes(utf8.encode(jsonEncode(body)), status,
            headers: {'content-type': 'application/json; charset=utf-8'});

    final own = answers['${request.method} $path'];
    if (own != null) return json(own.$1, own.$2);
    if (request.method != 'GET') return json(200, {'success': true});
    if (path.startsWith('/_next/image')) return http.Response('', 404);

    final all = (recorded[tier] as Map).cast<String, dynamic>();
    final key = all.keys
            .where((k) => Uri.parse(k).path == path && k.startsWith('/'))
            .firstOrNull ??
        (path.startsWith('/api/reseller/orders/') ? 'order' : null) ??
        (path.startsWith('/api/reseller/customers/') ? 'customer' : null);
    final answer = key == null ? null : all[key] as Map?;
    if (answer == null) return json(404, {'error': 'Introuvable.'});
    return json(answer['status'] as int, answer['json']);
  });
}

class _LiveClient extends http.BaseClient {
  _LiveClient(this.server);
  final FakeServer server;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final live = server.live;
    if (live == null || server.offline || request.url.path != '/api/realtime') {
      return server._answers.send(request);
    }
    server.requests.add(request as http.Request);
    return http.StreamedResponse(live.stream, 200);
  }
}

/// Every page of the space, by kind of account.
const fullPages = [
  '/space',
  '/space/orders',
  '/space/orders/D2363HKU',
  '/space/customers',
  '/space/customers/u%3Ademo',
  '/space/storefront',
  '/space/products',
  '/space/earnings',
  '/space/stats',
  '/space/notifications',
  '/space/withdrawals/wd-paid-demo',
];
const litePages = [
  '/space',
  '/space/share-products',
  '/space/shares',
  '/space/wallet',
];
const publicPages = [
  '/pro',
  '/pro/login',
  '/pro/forgot',
  '/pro/reset?token=abc',
  '/pro/help',
  '/pro/terms',
];

const demoSession = SpaceSession(
    token: 'pma_test', user: SpaceUser(id: 'u1', name: 'Hasina Demo'));

class Space {
  Space(this.server, this.settings, this.store);
  final FakeServer server;
  final FakeSettings settings;
  final FakeStore store;
  late ProviderContainer container;

  void go(String path) => container.read(routerProvider).go(path);

  String get location => container.read(routerProvider).state.uri.toString();
}

/// Starts the whole app in the reseller space.
Future<Space> pumpSpace(
  WidgetTester tester, {
  FakeServer? server,
  SpaceSession? session = demoSession,
  AppMode mode = AppMode.reseller,
  Size size = const Size(390, 844),
  ThemeMode theme = ThemeMode.light,
  double textScale = 1,
  String language = 'fr',
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final space = Space(
    server ?? FakeServer(),
    FakeSettings(AppSettings(
        languageCode: language,
        reseller: session != null,
        appMode: mode,
        themeMode: theme)),
    FakeStore(session),
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsServiceProvider.overrideWithValue(space.settings),
      workspaceControllerProvider.overrideWith(FakeWorkspace.new),
      sessionStoreProvider.overrideWithValue(space.store),
      resellerApiProvider.overrideWith((ref) => ResellerApi(
            client: space.server.client,
            base: Uri.https('poma-original.com'),
            readToken: () => ref.read(sessionProvider).value?.token,
            onSessionEnded: (token) => unawaited(
                ref.read(sessionProvider.notifier).endedByServer(token)),
          )),
    ],
    child: const ClipboardApp(),
  ));
  space.container =
      ProviderScope.containerOf(tester.element(find.byType(ClipboardApp)));
  await settle(tester);
  return space;
}

/// Pumps a fixed time: skeletons and spinners would keep `pumpAndSettle` going.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Unmounts the app and lets its timers end.
Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 40));
}

Future<void> tapText(WidgetTester tester, String text) async {
  // A field that was just filled may still be scrolling into view.
  await settle(tester);
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await settle(tester);
  await tester.tap(target);
  await settle(tester);
}

Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

/// Opens [page] and scrolls down to its last block, calling [onView] at each
/// step: nothing overflows, nothing fails to load.
Future<void> walk(WidgetTester tester, Space space, String page,
    [VoidCallback? onView]) async {
  space.go(page);
  await settle(tester);
  expect(tester.takeException(), isNull, reason: page);
  expect(find.text(tr('Chargement impossible')), findsNothing, reason: page);
  onView?.call();
  final view = find.byType(CustomScrollView).last;
  for (var i = 0; i < 14; i++) {
    await tester.drag(view, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.takeException(), isNull, reason: '$page, down $i');
    onView?.call();
  }
}

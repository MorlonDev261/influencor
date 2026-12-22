import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influencor/app/constants/app_constants.dart';
import 'package:influencor/features/reseller/application/session.dart';

import 'support/reseller_harness.dart';

void main() {
  if (!AppConstants.resellerEnabled) return;

  FakeServer liveServer() =>
      FakeServer()..live = StreamController<List<int>>.broadcast();

  /// Longer than the wait before reading again.
  Future<void> wait(WidgetTester tester,
      [Duration time = const Duration(seconds: 3)]) async {
    await tester.pump(time);
    await settle(tester);
  }

  int readings(FakeServer server) =>
      server.sent('GET', '/api/reseller/orders').length;

  testWidgets('a change on the server is read at once, and only then',
      (tester) async {
    final server = liveServer();
    final space = await pumpSpace(tester, server: server);
    space.go('/space/orders');
    await wait(tester);
    final stream = server.sent('GET', '/api/realtime').single;
    expect(stream.headers['Authorization'], 'Bearer pma_test');
    expect(stream.url.query, isEmpty, reason: 'nothing secret in the address');

    final before = readings(server);
    server.announce(['reviews', 'videos']);
    await wait(tester);
    expect(readings(server), before, reason: 'nothing shown here has changed');

    server.announce(['orders']);
    server.announce(['reseller', 'notifications']);
    await wait(tester);
    final once = readings(server) - before;
    expect(once, greaterThan(0));

    server.announce(['orders']);
    await wait(tester);
    expect(readings(server) - before, once * 2,
        reason: 'two changes of one action are read once');
    await close(tester);
  });

  testWidgets('after a cut, the server is asked what was missed',
      (tester) async {
    final server = liveServer();
    await pumpSpace(tester, server: server);
    server.announce(['orders'], id: 'c-42');
    await wait(tester);

    final cut = server.live!;
    server.live = StreamController<List<int>>.broadcast();
    unawaited(cut.close());
    await wait(tester, const Duration(seconds: 4));
    final again = server.sent('GET', '/api/realtime').toList();
    expect(again, hasLength(2));
    expect(again.last.headers['Last-Event-ID'], 'c-42');
    await close(tester);
  });

  testWidgets('closed while the app is hidden, open again on return',
      (tester) async {
    final server = liveServer();
    await pumpSpace(tester, server: server);
    final live = server.live!;
    expect(live.hasListener, isTrue);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(live.hasListener, isFalse);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(live.hasListener, isTrue);
    await close(tester);
    expect(live.hasListener, isFalse, reason: 'nothing left once closed');
  });

  testWidgets('without the stream, everything is read again every minute',
      (tester) async {
    final server = FakeServer();
    final space = await pumpSpace(tester, server: server);
    space.go('/space/orders');
    await settle(tester);
    final before = readings(server);
    await wait(tester, const Duration(seconds: 62));
    expect(readings(server), greaterThan(before));
    await close(tester);
  });

  testWidgets('a refused session ends the stream and asks to sign in',
      (tester) async {
    final server = FakeServer();
    final space = await pumpSpace(tester, server: server);
    server.answers['GET /api/realtime'] = (401, {'error': 'Non connecté.'});
    await wait(tester, const Duration(seconds: 20));
    expect(space.container.read(sessionProvider).value, isNull);
    await close(tester);
  });

  testWidgets('the list keeps its place when its orders are read again',
      (tester) async {
    final server = liveServer();
    final space = await pumpSpace(tester, server: server);
    space.go('/space/orders');
    await wait(tester);
    final view = find.byType(CustomScrollView).last;
    await tester.drag(view, const Offset(0, -260));
    await settle(tester);
    final position = tester
        .state<ScrollableState>(
            find.descendant(of: view, matching: find.byType(Scrollable)).first)
        .position;
    final before = position.pixels;
    expect(before, greaterThan(0));
    server.announce(['orders']);
    await wait(tester);
    expect(position.pixels, before);
    await close(tester);
  });
}

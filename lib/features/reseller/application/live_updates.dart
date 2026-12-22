import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/reseller_api.dart';
import 'session.dart';
import 'space_data.dart';

/// What a change on the server makes the space read again. Reviews, videos and
/// the like are not shown here.
const _shown = {
  'orders',
  'reseller',
  'notifications',
  'catalog',
  'settings',
  'account',
  // The server lost track of what this phone missed.
  'all',
};

/// Known by everyone at the same time: the phones spread their readings.
const _public = {'catalog', 'settings', 'all'};

/// Keeps the space in step with the server while a page is on screen: every
/// change (order, earning, withdrawal, price, stock, notification…) makes the
/// visible data be read again.
///
/// The stream only says what changed, never the content. Without it (no
/// network, server full or older), everything is read again every minute.
class LiveUpdates {
  LiveUpdates({
    required this.api,
    required this.onChange,
    required this.position,
  });

  final ResellerApi Function() api;
  final void Function() onChange;
  final LivePosition position;
  final _random = Random();

  static const fallback = Duration(minutes: 1);

  /// Between two readings, even when the changes follow one another.
  static const minGap = Duration(seconds: 2);

  /// Waits between attempts, in seconds.
  static const _retries = [2, 5, 15, 30, 60];

  StreamSubscription<ServerSignal>? _stream;
  Timer? _retry;
  Timer? _apply;
  Timer? _poll;
  AppLifecycleListener? _lifecycle;

  int _failures = 0;

  /// Only the latest connection counts.
  int _attempt = 0;
  final _sinceApply = Stopwatch();

  void start() {
    // Desktop: a window without focus is « inactive » but still visible.
    _lifecycle = AppLifecycleListener(
      onShow: _open,
      onHide: _close,
    );
    _open();
  }

  void dispose() {
    _lifecycle?.dispose();
    _close();
    _apply?.cancel();
  }

  void _open() {
    _close();
    _poll = Timer.periodic(fallback, (_) {
      if (_failures > 0) onChange();
    });
    unawaited(_connect());
  }

  void _close() {
    _attempt++;
    _retry?.cancel();
    _poll?.cancel();
    unawaited(_stream?.cancel());
    _stream = null;
  }

  Future<void> _connect() async {
    final attempt = ++_attempt;
    final Stream<ServerSignal> signals;
    try {
      signals = await api().signals(after: position.cursor);
    } catch (error) {
      if (attempt != _attempt) return;
      // Refused session: the sign-in page is already on its way.
      if (error is ApiException && error.status == 401) return _close();
      return _reconnect();
    }
    final stream = signals.listen(_heard,
        onError: (_) => _reconnect(), onDone: _reconnect, cancelOnError: true);
    // Closed while the connection was being made.
    if (attempt != _attempt) return unawaited(stream.cancel());
    _stream = stream;
  }

  void _heard(ServerSignal signal) {
    _failures = 0;
    position.cursor = signal.cursor ?? position.cursor;
    final topics = signal.topics.where(_shown.contains);
    if (topics.isEmpty || _apply != null) return;
    // One action often changes several things: read once.
    var wait = const Duration(milliseconds: 150);
    if (topics.any(_public.contains)) {
      wait += Duration(milliseconds: _random.nextInt(1200));
    }
    if (_sinceApply.isRunning && _sinceApply.elapsed < minGap) {
      final left = minGap - _sinceApply.elapsed;
      if (left > wait) wait = left;
    }
    _apply = Timer(wait, () {
      _apply = null;
      _sinceApply
        ..reset()
        ..start();
      onChange();
    });
  }

  void _reconnect() {
    _stream = null;
    final seconds = _retries[min(_failures, _retries.length - 1)];
    _failures++;
    _retry?.cancel();
    _retry = Timer(
        Duration(milliseconds: seconds * (750 + _random.nextInt(500))),
        () => unawaited(_connect()));
  }
}

/// Where the stream stopped: the server then gives what was missed, even after
/// a visit to the library.
class LivePosition {
  String? cursor;
}

final _positionProvider = Provider<LivePosition>((_) => LivePosition());

/// Alive while a page of the space is on screen, for the signed-in account.
final liveUpdatesProvider = Provider.autoDispose<void>((ref) {
  if (ref.watch(sessionProvider.select((s) => s.value?.token)) == null) return;
  final live = LiveUpdates(
    api: () => ref.read(resellerApiProvider),
    position: ref.read(_positionProvider),
    onChange: () => ref.read(spaceRevisionProvider.notifier).refresh(),
  )..start();
  ref.onDispose(live.dispose);
});

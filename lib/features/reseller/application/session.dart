import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/settings_providers.dart';
import '../../../shared/enums/enums.dart';
import '../data/api/endpoints.dart';
import '../data/api/reseller_api.dart';
import '../data/session_store.dart';
import 'reseller_providers.dart';

final sessionStoreProvider =
    Provider<SessionStore>((ref) => const SessionStore());

/// The only HTTP client of the space. It always sends the current token.
final resellerApiProvider = Provider<ResellerApi>((ref) {
  final api = ResellerApi(
    readToken: () => ref.read(sessionProvider).value?.token,
    onSessionEnded: (token) =>
        unawaited(ref.read(sessionProvider.notifier).endedByServer(token)),
  );
  ref.onDispose(api.close);
  return api;
});

/// The signed-in reseller, or `null`.
class SessionController extends AsyncNotifier<SpaceSession?> {
  bool _expired = false;

  /// The server closed the last session (expired, password changed): the
  /// sign-in page says so.
  bool get expired => _expired;

  ResellerApi get _api => ref.read(resellerApiProvider);

  @override
  Future<SpaceSession?> build() => ref.read(sessionStoreProvider).read();

  Future<void> signIn({
    required String identifier,
    required String password,
    String? twoFactorCode,
  }) async {
    final session = await _api.login(
      identifier: identifier,
      password: password,
      twoFactorCode: twoFactorCode,
      platform: defaultTargetPlatform.name.toLowerCase(),
    );
    await ref.read(sessionStoreProvider).write(session);
    _expired = false;
    state = AsyncData(session);
    final settings = ref.read(settingsControllerProvider.notifier);
    await settings.setReseller(true);
    await settings.setAppMode(AppMode.reseller);
  }

  /// Registers or removes this phone for push notifications.
  Future<bool> pushRequest(String method, String token, String platform) async {
    try {
      return await _api.pushToken(method, token, platform);
    } on ApiException {
      return false;
    }
  }

  /// Closes the session here and on the server, then returns to the clipboard.
  /// Without network the local session is wiped all the same.
  Future<void> signOut() async {
    if (state.value != null) {
      // Before the session goes: the server needs it to forget this device.
      await ref.read(resellerPushProvider).unregister(pushRequest);
      try {
        await _api.logout();
      } on ApiException {
        // An unreachable session expires by itself on the server.
      }
    }
    await _clear();
    await ref.read(settingsControllerProvider.notifier).signOutReseller();
  }

  /// The server has deleted the account: it has already closed the session and
  /// forgotten this phone, only what is stored here remains.
  Future<void> accountDeleted() async {
    await _clear();
    await ref.read(resellerPushProvider).unregister((_, __, ___) async => true);
    await ref.read(settingsControllerProvider.notifier).signOutReseller();
  }

  /// The token was refused. Ignored when another session has replaced it since.
  Future<void> endedByServer(String token) async {
    if (state.value?.token != token) return;
    _expired = true;
    await _clear();
    await ref.read(settingsControllerProvider.notifier).setReseller(false);
  }

  Future<void> _clear() async {
    state = const AsyncData(null);
    try {
      await ref.read(sessionStoreProvider).clear();
    } catch (e) {
      debugPrint('Reseller session not erased: ${e.runtimeType}');
    }
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, SpaceSession?>(
    SessionController.new,
    retry: (_, __) => null);

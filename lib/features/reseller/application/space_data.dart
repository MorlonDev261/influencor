import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;

import '../data/api/endpoints.dart';
import '../data/api/reseller_api.dart';
import '../data/models/account.dart';
import '../data/models/program.dart';
import '../data/models/sales.dart';
import 'reseller_providers.dart';
import 'session.dart';

/// Bumped after every change made by the user (withdrawal, price, code…) and by
/// pull-to-refresh: all the visible data is read again.
class SpaceRevision extends Notifier<int> {
  @override
  int build() => 0;

  void refresh() => state++;
}

final spaceRevisionProvider =
    NotifierProvider<SpaceRevision, int>(SpaceRevision.new);

/// Kept a short while after the page closes, so that moving between tabs does
/// not reload everything.
const _keep = Duration(seconds: 30);

Future<T> _read<T>(Ref ref, Future<T> Function(ResellerApi api) call) {
  ref.watch(spaceRevisionProvider);
  // Another account: nothing of the previous one may remain.
  ref.watch(sessionProvider.select((s) => s.value?.token));
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(_keep, link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  return call(ref.read(resellerApiProvider));
}

/// No silent retry: the page shows the error with a « Réessayer » button.
Duration? _noRetry(int count, Object error) => null;

FutureProvider<T> _resource<T>(Future<T> Function(ResellerApi api) call) =>
    FutureProvider.autoDispose<T>((ref) => _read(ref, call), retry: _noRetry);

FutureProviderFamily<T, A> _resourceBy<T, A>(
        Future<T> Function(ResellerApi api, A arg) call) =>
    FutureProvider.autoDispose.family<T, A>(
        (ref, arg) => _read(ref, (api) => call(api, arg)),
        retry: _noRetry);

final profileProvider = _resource((api) => api.profile());
final arcoinProvider = _resource((api) => api.arcoin());
final levelProvider = _resource((api) => api.level());
final dashboardProvider = _resource((api) => api.dashboard());
final recentOrdersProvider = _resource((api) => api.orders());
final earningsProvider = _resource((api) => api.earnings());
final storefrontProvider = _resource((api) => api.storefront());
final showcaseProvider = _resource((api) => api.products());
final payoutProvider = _resource((api) => api.payout());
final latestWithdrawalsProvider = _resource((api) => api.withdrawals());
final alertsProvider = _resource((api) => api.alerts());
final referralProvider = _resource((api) => api.referral());
final supportProvider = _resource<SupportContact>((api) => api.support());

/// Unread notifications, for the dot on the bell.
final unreadProvider =
    _resource((api) async => (await api.notifications()).unread);

final orderProvider = _resourceBy<ResellerOrder, String>(
    (api, reference) => api.order(reference));
final customerProvider =
    _resourceBy<ResellerCustomer, String>((api, id) => api.customer(id));
final receiptProvider =
    _resourceBy<WithdrawalReceipt, String>((api, id) => api.receipt(id));
final earningsTrendProvider =
    _resourceBy<Trend, int>((api, days) => api.earningsTrend(days));
final activityProvider =
    _resourceBy<Trend, int>((api, days) => api.activity(days));
final statsProvider =
    _resourceBy<SalesStats, String>((api, period) => api.stats(period));

/// `about`, or `terms/<language>`: the server translates the terms itself.
final programProvider =
    _resourceBy<ProgramDocument, String>((api, name) => api.program(name));

/// Registers this phone for the reseller's notifications while signed in.
final pushRegistrationProvider = Provider<void>((ref) {
  if (!ref.watch(sessionProvider.select((s) => s.value != null))) return;
  unawaited(ref
      .read(resellerPushProvider)
      .register(ref.read(sessionProvider.notifier).pushRequest));
});

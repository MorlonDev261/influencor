import '../../../core/services/settings_service.dart';
import '../data/reseller_config.dart';

/// Native page of a `https://reseller.poma-original.com/...` link (e-mail,
/// WhatsApp, notification). An unknown path opens the home of the space, so an
/// older app never shows a dead end. `null`: the link belongs to another host
/// and is left to the browser.
String? spaceRouteFor(Uri uri) {
  if (!ResellerConfig.isResellerLink(uri)) return null;
  final path = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final first = path.firstOrNull ?? '';
  final id = path.length == 2 ? Uri.encodeComponent(path[1]) : null;
  return switch (first) {
    'orders' => id == null ? '/space/orders' : '/space/orders/$id',
    'customers' => id == null ? '/space/customers' : '/space/customers/$id',
    'withdrawals' when id != null => '/space/withdrawals/$id',
    'storefront' => '/space/storefront',
    'products' => '/space/products',
    'earnings' => '/space/earnings',
    'stats' => '/space/stats',
    'notifications' => '/space/notifications',
    'referral' => switch (path.elementAtOrNull(1)) {
        'products' => '/space/share-products',
        'shares' => '/space/shares',
        _ => '/space',
      },
    'about' => '/pro/help',
    'terms' => switch (path.lastOrNull) {
        final language? when supportedLanguageCodes.contains(language) =>
          '/pro/terms?lang=$language',
        _ => '/pro/terms',
      },
    // No sign-up in the app: accounts are created on the website.
    'register' => '/pro/login',
    'forgot-password' => '/pro/forgot',
    'reset-password' => Uri(
        path: '/pro/reset',
        queryParameters: {'token': uri.queryParameters['token'] ?? ''},
      ).toString(),
    _ => '/space',
  };
}

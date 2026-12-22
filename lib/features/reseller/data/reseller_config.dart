/// Where the reseller space lives, and which addresses the app accepts.
abstract final class ResellerConfig {
  static const host = 'reseller.poma-original.com';
  static const mainHost = 'poma-original.com';

  static final homeUri = Uri.https(host, '/');

  /// The app only signs resellers in: applications are sent on the website.
  static final becomeResellerUri = Uri.https(mainHost, '/devenir-revendeur');

  /// Public page: what is erased and what is kept.
  static final accountDeletionUri =
      Uri.https(mainHost, '/privacy/suppression-compte');

  /// Hosts a notification may lead to: the main site, the reseller space and
  /// reseller shops (`name.poma-original.com`).
  static bool isTrusted(Uri uri) =>
      uri.scheme == 'https' &&
      (uri.host == mainHost || uri.host.endsWith('.$mainHost'));

  /// A link that belongs to the reseller space (deep links).
  static bool isResellerLink(Uri uri) =>
      uri.scheme == 'https' && uri.host == host;

  /// Schemes that may be handed to the system. Everything else (`intent:`,
  /// `file:`, `javascript:`, `data:`…) is dropped.
  static const externalSchemes = {
    'https',
    'http',
    'mailto',
    'tel',
    'sms',
    'whatsapp',
    'fb-messenger',
  };
}

import 'dart:typed_data';

import '../models/account.dart';
import '../models/program.dart';
import '../models/sales.dart';
import '../models/shop.dart';
import '../session_store.dart';
import 'json.dart';
import 'reseller_api.dart';

/// Every call of the reseller space, typed. Same API as the website.
extension ResellerEndpoints on ResellerApi {
  static const _r = '/api/reseller';

  // ── Session ───────────────────────────────────────────────────────────────

  Future<SpaceSession> login({
    required String identifier,
    required String password,
    required String platform,
    String? twoFactorCode,
  }) async {
    final j = await post('/api/mobile/auth/login', {
      'identifier': identifier,
      'password': password,
      'platform': platform,
      if (twoFactorCode != null) 'twoFactorCode': twoFactorCode,
    });
    final token = j.strOrNull('token');
    if (token == null) {
      throw const ApiException('Réponse inattendue du serveur. Réessayez.',
          code: 'BAD_RESPONSE');
    }
    return SpaceSession(token: token, user: SpaceUser.fromJson(j.obj('user')));
  }

  Future<void> logout() => post('/api/mobile/auth/logout');

  /// Always answers with the same neutral sentence, whether the account exists
  /// or not.
  Future<String> forgotPassword(String identifier) async =>
      (await post('/api/auth/forgot-password', {'identifier': identifier}))
          .str('message');

  Future<String> resetPassword(String token, String password) async =>
      (await post('/api/auth/reset-password',
              {'token': token, 'newPassword': password}))
          .str('message');

  Future<bool> pushToken(String method, String token, String platform) async {
    final body = {'token': token, 'platform': platform, 'app': 'influencor'};
    final answer = method == 'DELETE'
        ? await delete('/api/push/native', body: body)
        : await post('/api/push/native', body);
    return answer['registered'] != false;
  }

  /// Deletes the whole account. The server refuses (409, with the reason) while
  /// an order, an instalment, a balance or a withdrawal is still open.
  Future<void> deleteAccount() => delete('/api/profile');

  // ── Account ───────────────────────────────────────────────────────────────

  Future<ResellerProfile> profile() async =>
      ResellerProfile.fromJson(await get(_r));

  Future<ArCoinSettings> arcoin() async =>
      ArCoinSettings.fromJson((await get('/api/arcoin')).obj('settings'));

  Future<ResellerLevel> level() async =>
      ResellerLevel.fromJson(await get('$_r/level'));

  Future<void> activateSimpleReseller() => post('/api/referral/activate');

  Future<void> changePromoCode(String code) =>
      patch('$_r/referral-code', {'code': code});

  Future<SupportContact> support() async =>
      SupportContact.fromJson((await get('$_r/support')).obj('support'));

  /// [name] is `about` or `terms`.
  Future<ProgramDocument> program(String name) async =>
      ProgramDocument.fromJson(
          (await get('$_r/program/$name')).obj('document'));

  // ── Notifications ─────────────────────────────────────────────────────────

  Future<({List<SpaceNotification> items, int unread, String? next})>
      notifications({String cursor = ''}) async {
    // Not through [url]: an empty cursor asks for the paginated form.
    final j = await getUri(base.replace(
        path: '$_r/notifications', queryParameters: {'cursor': cursor}));
    return (
      items: j.list('notifications', SpaceNotification.fromJson),
      unread: j.integer('unreadCount'),
      next: j.strOrNull('nextCursor'),
    );
  }

  /// `null`: every notification.
  Future<void> markRead([String? id]) => patch(
      '$_r/notifications', id == null ? {'all': true} : {'notificationId': id});

  Future<AlertPreferences> alerts() async =>
      AlertPreferences.fromJson((await get('$_r/alerts')).obj('alerts'));

  Future<void> saveAlerts({bool? push, bool? email}) => patch('$_r/alerts', {
        if (push != null) 'push': push,
        if (email != null) 'email': email,
      });

  // ── Sales ─────────────────────────────────────────────────────────────────

  Future<Dashboard> dashboard() async =>
      Dashboard.fromJson(await get('$_r/dashboard'));

  Future<OrdersPage> orders({
    int page = 1,
    String? status,
    String? query,
    DateTime? from,
    DateTime? to,
  }) async =>
      OrdersPage.fromJson(await get('$_r/orders', {
        'page': '$page',
        'status': status,
        'query': query,
        'dateFrom': from?.toUtc().toIso8601String(),
        'dateTo': to?.toUtc().toIso8601String(),
      }));

  Future<ResellerOrder> order(String reference) async => ResellerOrder.fromJson(
      (await get('$_r/orders/${Uri.encodeComponent(reference)}')).obj('order'));

  Future<Paged<ResellerCustomer>> customers(
          {int page = 1, String? query}) async =>
      Paged.fromJson(
          await get('$_r/customers', {'page': '$page', 'query': query}),
          'customers',
          ResellerCustomer.fromJson);

  Future<ResellerCustomer> customer(String id) async =>
      ResellerCustomer.fromJson(
          (await get('$_r/customers/${Uri.encodeComponent(id)}'))
              .obj('customer'));

  Future<EarningsPage> earnings([int page = 1]) async =>
      EarningsPage.fromJson(await get('$_r/earnings', {'page': '$page'}));

  Future<Trend> earningsTrend(int days) async =>
      Trend.earnings(await get('$_r/earnings/trend', {'days': '$days'}));

  Future<Trend> activity(int days) async =>
      Trend.activity(await get('$_r/activity', {'days': '$days'}));

  Future<SalesStats> stats(String period) async =>
      SalesStats.fromJson(await get('$_r/stats', {'period': period}));

  Future<Uint8List> export(String kind) => download('$_r/exports/$kind');

  // ── Wallet ────────────────────────────────────────────────────────────────

  Future<Paged<Withdrawal>> withdrawals([int page = 1]) async => Paged.fromJson(
      await get('$_r/withdrawals', {'page': '$page'}),
      'withdrawals',
      Withdrawal.fromJson);

  Future<WithdrawalReceipt> receipt(String id) async =>
      WithdrawalReceipt.fromJson(
          (await get('$_r/withdrawals/${Uri.encodeComponent(id)}'))
              .obj('receipt'));

  Future<Withdrawal> withdraw({
    required double amount,
    MobileMoney? mobileMoney,
    ({String name, String rib})? bank,
    bool remember = false,
  }) async {
    final j = await post('$_r/withdrawals', {
      'amount': amount,
      'remember': mobileMoney != null && remember,
      if (mobileMoney != null) ...{
        'paymentMethod': 'MOBILE_MONEY',
        ...mobileMoney.toJson(),
      } else if (bank != null) ...{
        'paymentMethod': 'BANK',
        'bankAccountName': bank.name.trim(),
        'bankRib': bank.rib.trim(),
      },
    });
    return Withdrawal.fromJson(j.obj('withdrawal'));
  }

  Future<void> cancelWithdrawal(String id) =>
      post('$_r/withdrawals/${Uri.encodeComponent(id)}/cancel');

  Future<MobileMoney?> payout() async {
    final saved = (await get('$_r/payout')).objOrNull('payout');
    return saved == null ? null : MobileMoney.fromJson(saved);
  }

  Future<void> savePayout(MobileMoney account) =>
      put('$_r/payout', account.toJson());

  Future<Paged<Commission>> commissions([int page = 1]) async => Paged.fromJson(
      await get('$_r/commissions', {'page': '$page'}),
      'commissions',
      Commission.fromJson);

  // ── Shop ──────────────────────────────────────────────────────────────────

  Future<Storefront> storefront() async =>
      Storefront.fromJson((await get('$_r/storefront')).obj('storefront'));

  Future<void> saveStorefront(StoreDraft draft) =>
      patch('$_r/storefront', draft.toPatch());

  Future<ShopCatalog> products({
    int page = 1,
    String? query,
    bool customized = false,
    bool hidden = false,
  }) async =>
      ShopCatalog.fromJson(await get('$_r/products', {
        'page': '$page',
        'query': query,
        'customized': customized ? '1' : null,
        'hidden': hidden ? '1' : null,
      }));

  Future<void> setPrice(String productId, double price) =>
      patch('$_r/products', {'productId': productId, 'storePrice': price});

  Future<void> setVisible(String productId, bool visible) =>
      put('$_r/products', {'productId': productId, 'visible': visible});

  // ── Sharing (« Revendeur simple ») ────────────────────────────────────────

  Future<Referral?> referral() async =>
      Referral.fromJson(await get('/api/referral'));

  Future<Paged<ShareableProduct>> shareableProducts(
          {int page = 1, String? query}) async =>
      Paged.fromJson(
          await get(
              '/api/referral/products', {'page': '$page', 'query': query}),
          'products',
          ShareableProduct.fromJson);

  Future<Paged<ShareResultRow>> shares([int page = 1]) async => Paged.fromJson(
      await get('/api/referral/shares', {'page': '$page'}),
      'shares',
      ShareResultRow.fromJson);

  // ── Images ────────────────────────────────────────────────────────────────

  /// Sends a picture straight to the storage, then has the server check it
  /// (type, size, metadata removed). Returns its address. The server deletes by
  /// itself a picture that no shop ends up using.
  Future<String> uploadImage({
    required Uint8List bytes,
    required String filename,
    required String contentType,
    required String folder,
  }) async {
    const path = '/api/upload/direct';
    final ticket = await post(path, {
      'action': 'prepare',
      'kind': 'image',
      'folder': folder,
      'filename': filename,
      'contentType': contentType,
      'size': bytes.length,
    });
    final id = ticket.str('ticket');
    try {
      final parts = <Json>[];
      if (ticket.flag('multipart')) {
        final size = ticket.integer('partSize');
        final count = (bytes.length / size).ceil();
        final signed = await post(path, {
          'action': 'parts',
          'ticket': id,
          'partNumbers': [for (var i = 1; i <= count; i++) i],
        });
        for (final part in signed.list('parts', (p) => p)) {
          final number = part.integer('partNumber');
          final start = (number - 1) * size;
          final end = start + size > bytes.length ? bytes.length : start + size;
          final etag = await upload(Uri.parse(part.str('url')),
              Uint8List.sublistView(bytes, start, end), contentType);
          parts.add({'part': number, 'etag': etag});
        }
      } else {
        await upload(Uri.parse(ticket.str('url')), bytes, contentType);
      }
      final done = await post(path, {
        'action': 'complete',
        'ticket': id,
        if (parts.isNotEmpty) 'parts': parts,
      });
      return done.str('url');
    } on ApiException {
      await post(path, {'action': 'abort', 'ticket': id})
          .then((_) {}, onError: (_) {});
      rethrow;
    }
  }
}

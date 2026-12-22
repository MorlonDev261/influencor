import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influencor/features/reseller/data/api/endpoints.dart';
import 'package:influencor/features/reseller/data/api/json.dart';
import 'package:influencor/features/reseller/data/api/reseller_api.dart';
import 'package:influencor/features/reseller/data/models/account.dart';
import 'package:influencor/features/reseller/data/models/program.dart';
import 'package:influencor/features/reseller/data/models/sales.dart';
import 'package:influencor/features/reseller/data/models/shop.dart';
import 'package:influencor/features/reseller/domain/formats.dart';
import 'package:influencor/features/reseller/l10n/space_text.dart';
import 'package:influencor/features/reseller/domain/share_content.dart';
import 'package:influencor/features/reseller/domain/space_links.dart';
import 'package:influencor/features/reseller/presentation/space/trend_chart.dart';

import 'support/reseller_harness.dart';

void main() {
  group('client', () {
    ResellerApi api(MockClientHandler handler,
            {void Function(String)? ended, String? token = 'pma_secret'}) =>
        ResellerApi(
          client: MockClient(handler),
          base: Uri.https('poma-original.com'),
          readToken: () => token,
          onSessionEnded: ended,
        );

    test('the token travels in the header only, and is never in an error',
        () async {
      late http.Request seen;
      final client = api((r) async {
        seen = r;
        return http.Response('{"error":"Non","code":"X"}', 400);
      });
      final error = await client
          .orders(query: 'é &', status: 'PAID')
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(seen.headers['Authorization'], 'Bearer pma_secret');
      expect(seen.url.toString(), isNot(contains('pma_')));
      expect(seen.url.queryParameters,
          {'page': '1', 'status': 'PAID', 'query': 'é &'});
      expect(seen.followRedirects, isFalse);
      expect(error, isA<ApiException>().having((e) => e.code, 'code', 'X'));
      expect('$error', isNot(contains('pma_')));
    });

    test('only a refused token ends the session', () async {
      final ended = <String>[];
      var status = 403;
      final client =
          api((_) async => http.Response('{}', status), ended: ended.add);
      await expectLater(client.profile(), throwsA(isA<ApiException>()));
      status = 500;
      await expectLater(client.profile(), throwsA(isA<ApiException>()));
      expect(ended, isEmpty);
      status = 401;
      await expectLater(client.profile(), throwsA(isA<ApiException>()));
      expect(ended, ['pma_secret']);
    });

    test('no network and unreadable answers have their own message', () async {
      await expectLater(
          api((_) async => throw http.ClientException('x')).profile(),
          throwsA(isA<ApiException>()
              .having((e) => e.isOffline, 'offline', isTrue)));
      await expectLater(
          api((_) async => http.Response('<html>', 200)).profile(),
          throwsA(isA<ApiException>()
              .having((e) => e.code, 'code', 'BAD_RESPONSE')));
    });

    test('a released app ignores an http server', () {
      String base(String url, bool debug) =>
          ResellerApi.resolveBase(url, debug: debug).toString();
      expect(base('', true), 'https://poma-original.com');
      expect(base('http://localhost:4400', true), 'http://localhost:4400');
      expect(base('http://localhost:4400', false), 'https://poma-original.com');
      expect(base('nonsense', true), 'https://poma-original.com');
    });

    test('pictures go through the resizer of the site', () {
      final client = api((_) async => http.Response('', 200));
      final url = client.imageUrl('/iPhone/iP-11.jpg', 150);
      expect(url.path, '/_next/image');
      expect(url.queryParameters,
          {'url': '/iPhone/iP-11.jpg', 'w': '256', 'q': '75'});
      expect(client.imageUrl('/a/logo.svg', 40).path, '/a/logo.svg');
    });

    test('a large picture is sent in parts, without the token', () async {
      final calls = <String>[];
      final client = api((r) async {
        if (r.method == 'PUT') {
          expect(r.headers.containsKey('Authorization'), isFalse);
          calls.add('PUT ${r.url.path} ${r.bodyBytes.length}');
          return http.Response('', 200,
              headers: {'etag': '"e${r.url.path.substring(1)}"'});
        }
        final body = (jsonDecode(r.body) as Map).cast<String, dynamic>();
        calls.add('${body['action']}');
        return http.Response(
            jsonEncode(switch (body['action']) {
              'prepare' => {'ticket': 't', 'multipart': true, 'partSize': 4},
              'parts' => {
                  'parts': [
                    for (final n in body['partNumbers'] as List)
                      {'partNumber': n, 'url': 'https://s3.test/$n'}
                  ]
                },
              _ => {'url': '/done.png', 'echo': body['parts']},
            }),
            200);
      });
      final url = await client.uploadImage(
          bytes: utf8.encode('0123456789'),
          filename: 'a.png',
          contentType: 'image/png',
          folder: 'reseller-shop');
      expect(url, '/done.png');
      expect(calls,
          ['prepare', 'parts', 'PUT /1 4', 'PUT /2 4', 'PUT /3 2', 'complete']);
    });
  });

  group('models read the recorded answers', () {
    test('a validated reseller', () {
      final profile =
          ResellerProfile.fromJson(recordedJson('full', '/api/reseller'));
      expect(profile.access, SpaceAccess.full);
      expect(profile.account!.balance, 103668);

      final orders =
          OrdersPage.fromJson(recordedJson('full', '/api/reseller/orders'));
      expect(orders.orders.items, hasLength(5));
      expect(orders.month, isNotNull);

      final order =
          ResellerOrder.fromJson(recordedJson('full', 'order').obj('order'));
      expect(order.reference, 'D2363HKU');
      expect(order.earningsTotal, 188288);
      expect(order.items.first.quantity, 2);

      final receipt = WithdrawalReceipt.fromJson(
          recordedJson('full', '/api/reseller/withdrawals/wd-paid-demo')
              .obj('receipt'));
      expect(receipt.state, 'PAID');
      expect(receipt.rows.first, ('Moyen de paiement', 'Mvola'));

      final trend = Trend.earnings(
          recordedJson('full', '/api/reseller/earnings/trend?days=30'));
      expect(trend.dates, hasLength(30));
      expect(trend.series['cumulative'], hasLength(30));
    });

    test('a « Revendeur simple »', () {
      final profile =
          ResellerProfile.fromJson(recordedJson('lite', '/api/reseller'));
      expect(profile.access, SpaceAccess.lite);
      final referral =
          Referral.fromJson(recordedJson('lite', '/api/referral'))!;
      expect(referral.rewardRate, 0.2);
      expect(referral.available, 54691);
    });

    test('the programme has no block this version cannot draw', () {
      for (final name in ['about', 'terms/fr', 'terms/en', 'terms/mg']) {
        final json = recordedJson('full', '/api/reseller/program/$name');
        final document = ProgramDocument.fromJson(json.obj('document'));
        expect(document.sections, isNotEmpty);
        for (final block in document.sections.expand((s) => s.blocks)) {
          if (block is TextBlock) expect(block.text, isNotEmpty);
        }
      }
    });

    test('an empty or damaged answer gives empty data, not a crash', () {
      expect(OrdersPage.fromJson(const {}).orders.items, isEmpty);
      expect(
          OrdersPage.fromJson(const {'orders': 'x', 'stats': 3}).orders.items,
          isEmpty);
      expect(ResellerProfile.fromJson(const {}).access, SpaceAccess.none);
      expect(Referral.fromJson(const {}), isNull);
    });
  });

  group('formats', () {
    String plain(String s) => s.replaceAll('\u00A0', ' ');

    test('numbers and amounts', () {
      expect(plain(Fmt.number(1234567.5)), '1 234 567,5');
      expect(plain(Fmt.number(-1200)), '-1 200');
      expect(Fmt.number(-0.0001), '0');
      expect(plain(Fmt.ariary(950000)), '950 000 Ar');
      expect(plain(Fmt.coins(10.6)), '11 ArCoin');
      expect(trn(1, '{0} vente', '{0} ventes'), '1 vente');
      expect(trn(2, '{0} vente', '{0} ventes'), '2 ventes');
    });

    test('dates are in Madagascar time', () {
      final evening = DateTime.utc(2026, 12, 10, 22, 30);
      expect(Fmt.date(evening), '11/12/2026');
      expect(Fmt.longDate(evening, weekday: true), 'vendredi 11 décembre 2026');
      final month =
          Fmt.monthBounds('last_month', now: DateTime.utc(2026, 1, 15))!;
      expect(month.from, DateTime.utc(2025, 11, 30, 21));
      expect(month.to, DateTime.utc(2025, 12, 31, 20, 59, 59, 999));
      expect(Fmt.monthBounds('all'), isNull);
    });

    test('phone numbers', () {
      for (final raw in ['0341234567', '+261 34 12 345 67', '261341234567']) {
        expect(Fmt.phone(raw), '+261 34 12 345 67', reason: raw);
      }
      expect(Fmt.malagasyDigits('034 12 345 6'), isNull);
      expect(Fmt.malagasyDigits('abc0341234567'), isNull);
    });

    test('withdrawal amounts', () {
      expect(withdrawalError(null, 100, 1), isNotNull);
      expect(withdrawalError(0, 100, 1), isNotNull);
      expect(withdrawalError(double.nan, 100, 1), isNotNull);
      expect(withdrawalError(101, 100, 1), contains('dépasse'));
      expect(withdrawalError(5, 100, 10), contains('Minimum'));
      expect(withdrawalError(10.5, 100, 1), isNotNull);
      expect(withdrawalError(10, 100, 1), isNull);
      // The whole balance, decimals included.
      expect(withdrawalError(100.456, 100.456, 1), isNull);
      expect(parseAmount('12 500'), 12500);
      expect(parseAmount('12,5'), 12.5);
      expect(parseAmount('x'), isNull);
    });

    test('promo codes', () {
      expect(promoCodeError('HASINA26'), isNull);
      for (final bad in ['', 'ABC', '1234', 'AB-CD', 'A' * 21]) {
        expect(promoCodeError(bad), isNotNull, reason: bad);
      }
    });

    test('graduations', () {
      expect(niceTicks(0), [0, 1]);
      expect(niceTicks(3, integer: true), [0, 1, 2, 3]);
      expect(niceTicks(188288).last, greaterThanOrEqualTo(188288));
      expect(niceTicks(1, integer: true), [0, 1]);
    });
  });

  test('links of the site open the matching native page', () {
    String? route(String path) =>
        spaceRouteFor(Uri.parse('https://reseller.poma-original.com$path'));
    expect(route('/'), '/space');
    expect(route('/orders'), '/space/orders');
    expect(route('/orders/D2363HKU'), '/space/orders/D2363HKU');
    expect(route('/customers/u%3Aabc'), '/space/customers/u%3Aabc');
    expect(route('/withdrawals/wd-1'), '/space/withdrawals/wd-1');
    expect(route('/referral/products'), '/space/share-products');
    expect(route('/reset-password?token=a%26b'), '/pro/reset?token=a%26b');
    expect(route('/terms'), '/pro/terms');
    expect(route('/terms/en'), '/pro/terms?lang=en');
    expect(route('/terms/reseller/mg'), '/pro/terms?lang=mg');
    expect(route('/terms/de'), '/pro/terms');
    expect(route('/something-new'), '/space');
    expect(spaceRouteFor(Uri.parse('https://evil.test/orders')), isNull);
    expect(spaceRouteFor(Uri.parse('http://reseller.poma-original.com/orders')),
        isNull);
  });

  test('a notification leads to its order or receipt', () {
    String? path(String type, String key) =>
        SpaceNotification.fromJson({'id': '1', 'type': type, 'eventKey': key})
            .path;
    expect(path('ORDER_CREATED', 'order-created:cmxabcdefgh1234:r1'),
        '/space/orders/EFGH1234');
    expect(path('WITHDRAWAL_COMPLETED', 'withdrawal-completed:wd-1'),
        '/space/withdrawals/wd-1');
    expect(path('LEVEL_BONUS', 'level:r1'), isNull);
  });

  test('shared links carry the code of the reseller', () {
    const share =
        ShareContext(appUrl: 'https://poma-original.com', code: 'HASINA');
    expect(share.productUrl('id1', 'iphone-11'),
        'https://poma-original.com/details/iphone-11?ref=HASINA');
    const shop = ShareContext(
        appUrl: 'https://poma-original.com',
        storefrontUrl: 'https://hasina.poma-original.com/');
    expect(shop.productUrl('id1', ''),
        'https://hasina.poma-original.com/details/id1');
    expect(ShareContext.withCode('https://a.mg/?x=1', 'C'),
        'https://a.mg/?x=1&ref=C');

    final content = ShareContent.promoCode('HASINA', 'https://a.mg');
    for (final channel in ShareChannel.values) {
      expect(channel.uriFor(content).toString(), contains('HASINA'),
          reason: channel.label);
    }
  });

  test('the markup of the programme', () {
    final parts = parseInline('Un **gras**, `code`, [lien](/terms) et a_b_c.');
    expect(parts.map((p) => p.kind), [
      InlineKind.text,
      InlineKind.bold,
      InlineKind.text,
      InlineKind.code,
      InlineKind.text,
      InlineKind.link,
      InlineKind.text,
    ]);
    expect(parts[5].href, '/terms');
    expect(parts.last.text, ' et a_b_c.');
  });
}

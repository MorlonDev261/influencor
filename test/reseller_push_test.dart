import 'dart:io';

import 'package:influencor/features/reseller/data/reseller_push.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResellerPush.linkFromData (notification tap)', () {
    test('a relative path opens on the reseller host', () {
      final uri = ResellerPush.linkFromData({'actionUrl': '/orders/42?x=1'});
      expect(
          uri.toString(), 'https://reseller.poma-original.com/orders/42?x=1');
    });

    test('an absolute link on a trusted host is kept', () {
      final uri = ResellerPush.linkFromData(
          {'actionUrl': 'https://poma-original.com/details/iphone'});
      expect(uri?.host, 'poma-original.com');
    });

    test('foreign hosts, other schemes and junk are ignored', () {
      for (final bad in [
        'https://evil.example/orders',
        'http://reseller.poma-original.com/orders',
        'javascript:alert(1)',
        'https://poma-original.com.evil.example/',
        '',
        '   ',
      ]) {
        expect(ResellerPush.linkFromData({'actionUrl': bad}), isNull,
            reason: bad);
      }
      expect(ResellerPush.linkFromData({'actionUrl': 42}), isNull);
      expect(ResellerPush.linkFromData({}), isNull);
      expect(ResellerPush.linkFromData(null), isNull);
      expect(
          ResellerPush.linkFromData({'actionUrl': '/${'a' * 3000}'}), isNull);
    });
  });

  group('notification sounds', () {
    const channels = {
      'influencor_commande',
      'influencor_validee',
      'influencor_retrait',
      'influencor_attention',
      'influencor_info',
    };

    test('every channel has its sound file, and only those', () {
      final files = Directory('android/app/src/main/res/raw')
          .listSync()
          .map((f) => f.uri.pathSegments.last.replaceAll('.ogg', ''));
      expect(files.toSet(), channels);
      final kotlin = File('android/app/src/main/kotlin/com/influencor/app/'
              'NotificationChannels.kt')
          .readAsStringSync();
      for (final id in channels) {
        expect(kotlin, contains('Event("$id", R.string.'), reason: id);
        expect(kotlin, contains('R.raw.$id)'), reason: id);
      }
    });

    testWidgets('a push received while the app is open is shown with its sound',
        (tester) async {
      const channel = MethodChannel('com.influencor.app/notifications');
      final calls = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        calls.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));

      await ResellerPush.showNotification(
          title: 'Retrait validé',
          body: 'b',
          data: {
            'channel': 'influencor_retrait',
            'notificationId': 'withdrawal-approved:w1',
            'actionUrl': 'https://reseller.poma-original.com/withdrawals/w1',
          });
      await ResellerPush.showNotification(title: 't', body: null, data: {
        'actionUrl': 'https://evil.example/',
      });
      await ResellerPush.showNotification(title: null, body: 'b', data: {});

      expect(calls, hasLength(2));
      expect(calls.first, {
        'title': 'Retrait validé',
        'body': 'b',
        'channel': 'influencor_retrait',
        'tag': 'withdrawal-approved:w1',
        'link': 'https://reseller.poma-original.com/withdrawals/w1',
      });
      expect((calls.last! as Map)['link'], isNull);
    });
  });
}

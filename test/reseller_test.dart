import 'package:influencor/app/constants/app_constants.dart';
import 'package:influencor/core/providers/settings_providers.dart';
import 'package:influencor/core/providers/workspace_providers.dart';
import 'package:influencor/core/services/settings_service.dart';
import 'package:influencor/features/about/presentation/about_screen.dart';
import 'package:influencor/features/reseller/data/reseller_config.dart';
import 'package:influencor/features/reseller/presentation/mode_badge.dart';
import 'package:influencor/features/settings/presentation/settings_screen.dart';
import 'package:influencor/shared/enums/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/reseller_harness.dart';

/// In-memory settings (the real service reads a file through path_provider).
class _FakeSettings extends SettingsService {
  _FakeSettings(this.value);

  AppSettings value;

  @override
  Future<AppSettings> load() async => value;

  @override
  Future<void> save(AppSettings settings) async => value = settings;
}

class _FakeWorkspace extends WorkspaceController {
  @override
  Future<String?> build() async => '/tmp/ws';
}

Widget _app(_FakeSettings settings, Widget home,
    {List<GoRoute> extraRoutes = const []}) {
  final router = GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(path: '/start', builder: (_, __) => home),
      GoRoute(
          path: '/about',
          builder: (_, __) => const Scaffold(body: Text('ABOUT'))),
      GoRoute(
          path: '/pro', builder: (_, __) => const Scaffold(body: Text('PRO'))),
      ...extraRoutes,
    ],
  );
  return ProviderScope(
    overrides: [
      settingsServiceProvider.overrideWithValue(settings),
      workspaceControllerProvider.overrideWith(_FakeWorkspace.new),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  group('hidden reseller flag', () {
    test('is persisted in the settings JSON and defaults to off', () {
      expect(const AppSettings().reseller, isFalse);
      expect(const AppSettings().appMode, AppMode.clipboard);
      final json =
          const AppSettings(reseller: true, appMode: AppMode.reseller).toJson();
      final back = AppSettings.fromJson(json);
      expect(back.reseller, isTrue);
      expect(back.appMode, AppMode.reseller);
      // Old settings files (no such keys) still load.
      final old = AppSettings.fromJson({'themeMode': 'dark'});
      expect(old.reseller, isFalse);
      expect(old.appMode, AppMode.clipboard);
    });
  });

  group('ResellerConfig', () {
    test('only poma-original https hosts are trusted', () {
      bool t(String u) => ResellerConfig.isTrusted(Uri.parse(u));
      expect(t('https://reseller.poma-original.com/login'), isTrue);
      expect(t('https://poma-original.com/login?callbackUrl=x'), isTrue);
      expect(t('https://morlon.poma-original.com/'), isTrue);
      expect(t('http://reseller.poma-original.com/'), isFalse);
      expect(t('https://evil-poma-original.com/'), isFalse);
      expect(t('https://poma-original.com.evil.io/'), isFalse);
      expect(t('https://wa.me/261340000000'), isFalse);
    });

    test('deep links are recognised only for the reseller host', () {
      bool l(String u) => ResellerConfig.isResellerLink(Uri.parse(u));
      expect(l('https://reseller.poma-original.com/orders/1'), isTrue);
      expect(l('https://poma-original.com/'), isFalse);
      expect(l('http://reseller.poma-original.com/'), isFalse);
    });
  });

  group('mode badge', () {
    testWidgets('is absent until a reseller session exists', (tester) async {
      await tester.pumpWidget(_app(
        _FakeSettings(const AppSettings()),
        const Scaffold(body: ModeBadge()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('clipboard'), findsNothing);
      expect(find.text('reseller'), findsNothing);
    });

    testWidgets('collapses to the current space and expands to switch',
        (tester) async {
      final settings = _FakeSettings(const AppSettings(reseller: true));
      await tester.pumpWidget(_app(
        settings,
        const Scaffold(body: ModeBadge()),
      ));
      await tester.pumpAndSettle();
      // Collapsed: only the current space, untranslated.
      expect(find.text('clipboard'), findsOneWidget);
      expect(find.text('reseller'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('mode-expand')));
      await tester.pumpAndSettle();
      expect(find.text('clipboard'), findsOneWidget);
      expect(find.text('reseller'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mode-reseller')));
      await tester.pumpAndSettle();
      expect(settings.value.appMode, AppMode.reseller);
      // Collapsed again, now showing the new current space.
      expect(find.text('reseller'), findsOneWidget);
      expect(find.text('clipboard'), findsNothing);
    });

    testWidgets(
        'stays available inside the reseller space even without the flag',
        (tester) async {
      await tester.pumpWidget(_app(
        _FakeSettings(const AppSettings(appMode: AppMode.reseller)),
        const Scaffold(body: ModeBadge()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('reseller'), findsOneWidget);
    });
  }, skip: !AppConstants.resellerEnabled);

  group('about page', () {
    testWidgets('is complete and ends with the professional access button',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(
          _FakeSettings(const AppSettings(languageCode: 'en')),
          const AboutScreen()));
      await tester.pumpAndSettle();
      const pro = AppConstants.resellerEnabled;
      for (final t in [
        'What is Influencor?',
        'What you can do',
        'Deganeo: clean metadata',
        'Your data stays with you',
        'Formats cleaned by Deganeo',
        'The limits, honestly',
        'Languages',
        if (pro) 'Professional space',
        if (pro) 'Professional access',
        'Powered by Morlon Rnd',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      if (!pro) {
        expect(find.byKey(const ValueKey('access-pro')), findsNothing);
        return;
      }
      await tester.tap(find.byKey(const ValueKey('access-pro')));
      await tester.pumpAndSettle();
      expect(find.text('PRO'), findsOneWidget);
    });
  });

  integrationTests();
  signOutTests();

  group('settings', () {
    testWidgets('the ? icon next to Influencor opens /about', (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          _app(_FakeSettings(const AppSettings()), const SettingsScreen()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('about-help')));
      await tester.pumpAndSettle();
      expect(find.text('ABOUT'), findsOneWidget);
    });
  });
}

void integrationTests() {
  testWidgets('the reseller space is full screen and starts with the sign-in',
      (tester) async {
    final space = await pumpSpace(tester, session: null, language: 'en');
    expect(space.location, '/space');
    // No navigation of the clipboard: the space owns the whole screen.
    expect(find.byIcon(Icons.assistant_outlined), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);

    // There is always a way back.
    await tester.tap(find.byTooltip('Back to the clipboard'));
    await settle(tester);
    expect(space.settings.value.appMode, AppMode.clipboard);
    expect(space.location, '/');
    await close(tester);
  }, skip: !AppConstants.resellerEnabled);
}

void signOutTests() {
  testWidgets('signing out asks first, and cancelling changes nothing',
      (tester) async {
    final space = await pumpSpace(tester, language: 'en');
    Future<void> ask() async {
      await tester.tap(find.byKey(const ValueKey('space-menu')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reseller-sign-out')));
      await settle(tester);
    }

    await ask();
    expect(find.text('Leave the reseller space?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(space.settings.value.reseller, isTrue);
    expect(space.store.session, isNotNull);

    // Confirm: flag cleared AND mode back to clipboard, in one state.
    await ask();
    await tester.tap(find.byKey(const ValueKey('reseller-sign-out-confirm')));
    await settle(tester);
    expect(space.settings.value.reseller, isFalse);
    expect(space.settings.value.appMode, AppMode.clipboard);
    expect(space.store.session, isNull);
    await close(tester);
  }, skip: !AppConstants.resellerEnabled);
}

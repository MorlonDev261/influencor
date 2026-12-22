import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/space_text.dart';
import 'auth/account_screens.dart';
import 'auth/login_screen.dart';
import 'auth/program_screen.dart';
import 'space/customers_screens.dart';
import 'space/earnings_screens.dart';
import 'space/home_screens.dart';
import 'space/notifications_screen.dart';
import 'space/orders_screens.dart';
import 'space/products_screen.dart';
import 'space/receipt_screen.dart';
import 'space/referral_screens.dart';
import 'space/space_shell.dart';
import 'space/storefront_screen.dart';

/// Every page of the reseller space. They live outside the app shell: the space
/// has its own navigation.
///
/// `/pro/…` works without an account; `/space/…` asks to sign in, in place.
List<RouteBase> resellerRoutes() => [
      _public('/pro', (_) => const ProScreen()),
      _public(
          '/pro/login',
          (state) => LoginScreen(
              notice: state.extra is String ? state.extra! as String : null)),
      _public('/pro/forgot', (_) => const ForgotPasswordScreen()),
      _public(
          '/pro/reset',
          (state) => ResetPasswordScreen(
              token: state.uri.queryParameters['token'] ?? '')),
      _public('/pro/help',
          (_) => ProgramScreen(name: 'about', title: 'Comment ça marche')),
      _public(
          '/pro/terms',
          (state) => ProgramScreen(
              name: 'terms',
              title: 'Conditions',
              language: state.uri.queryParameters['lang'])),
      _tab('/space', const SpaceHomeScreen(), SpaceNeed.any),
      _tab('/space/orders', const OrdersScreen()),
      _tab('/space/customers', const CustomersScreen()),
      _tab('/space/storefront', const StorefrontScreen()),
      _tab('/space/products', const ProductsScreen()),
      _tab('/space/earnings', const EarningsScreen()),
      _tab('/space/stats', const StatsScreen()),
      _tab('/space/share-products', const ShareProductsScreen(),
          SpaceNeed.member),
      _tab('/space/shares', const SharesScreen(), SpaceNeed.member),
      _tab('/space/wallet', const WalletScreen(), SpaceNeed.member),
      _detail('/space/notifications', 'Notifications', '/space',
          (_) => const NotificationsScreen()),
      _detail('/space/orders/:id', 'Commande', '/space/orders',
          (id) => OrderScreen(id)),
      _detail('/space/customers/:id', 'Client', '/space/customers',
          (id) => CustomerScreen(id)),
      _detail('/space/withdrawals/:id', 'Reçu de retrait', '/space',
          (id) => ReceiptScreen(id), SpaceNeed.member),
    ];

/// The page itself, not only its frame, follows the language of the app.
GoRoute _public(String path, Widget Function(GoRouterState state) page) =>
    GoRoute(
        path: path,
        builder: (_, state) => SpaceLanguage(builder: (_) => page(state)));

/// A page of the navigation bar: replaces the previous one without animation.
GoRoute _tab(String path, Widget page, [SpaceNeed need = SpaceNeed.full]) =>
    GoRoute(
      path: path,
      pageBuilder: (_, state) => NoTransitionPage(
        key: state.pageKey,
        child: SpacePage(location: path, need: need, child: page),
      ),
    );

/// A page opened on top of another, with a back button.
GoRoute _detail(
        String path, String title, String parent, Widget Function(String) page,
        [SpaceNeed need = SpaceNeed.full]) =>
    GoRoute(
      path: path,
      builder: (_, state) => SpacePage(
        location: state.uri.path,
        title: title,
        parent: parent,
        need: need,
        child: page(state.pathParameters['id'] ?? ''),
      ),
    );

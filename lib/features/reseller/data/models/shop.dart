import '../api/json.dart';
import '../../domain/formats.dart';
import 'account.dart';
import 'sales.dart';
import '../../l10n/space_text.dart';

class Dashboard {
  const Dashboard({
    required this.available,
    required this.pending,
    required this.store,
    required this.onboarding,
  });

  factory Dashboard.fromJson(Json j) {
    final k = j.obj('kpis');
    final store = j.obj('store');
    return Dashboard(
      available: k.number('available'),
      pending: k.number('pending'),
      store: (
        name: store.strOrNull('storeName') ??
            store.strOrNull('appName') ??
            store.strOrNull('username') ??
            tr('Ma boutique'),
        url: store.strOrNull('storefrontUrl'),
        shareable: store.flag('shareable'),
        setupCompleted: store.flag('setupCompleted'),
      ),
      onboarding: store.list(
          'onboarding',
          (s) => (
                label: s.str('label'),
                description: s.str('description'),
                state: s.str('state'),
              )),
    );
  }

  final double available;
  final double pending;
  final ({String name, String? url, bool shareable, bool setupCompleted}) store;
  final List<({String label, String description, String state})> onboarding;
}

/// What the share links of an account carry, decided by the server.
class ShareContext {
  const ShareContext({required this.appUrl, this.storefrontUrl, this.code});

  factory ShareContext.fromJson(Json j) => ShareContext(
        appUrl: j.str('appUrl'),
        storefrontUrl: j.strOrNull('storefrontUrl'),
        code: j.strOrNull('referralCode'),
      );

  final String appUrl;
  final String? storefrontUrl;
  final String? code;

  /// The reseller's own shop first: the sale is then attributed by the address.
  String productUrl(String id, String slug) {
    final base = (storefrontUrl ?? appUrl).replaceFirst(RegExp(r'/$'), '');
    return withCode('$base/details/${slug.isEmpty ? id : slug}', code);
  }

  /// Adds `?ref=CODE`, keeping the parameters already there.
  static String withCode(String url, String? code) {
    if (code == null || code.isEmpty) return url;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return url;
    return uri.replace(
        queryParameters: {...uri.queryParameters, 'ref': code}).toString();
  }
}

class ShopProduct {
  const ShopProduct({
    required this.ref,
    required this.slug,
    required this.officialPrice,
    required this.storePrice,
    required this.markup,
    required this.baseReward,
    required this.markupReward,
    required this.totalEarnings,
    required this.hasVariants,
    required this.visible,
  });

  factory ShopProduct.fromJson(Json j) => ShopProduct(
        ref: ProductRef.fromJson(j),
        slug: j.str('slug'),
        officialPrice: j.number('officialPrice'),
        storePrice: j.number('storePrice'),
        markup: j.number('markup'),
        baseReward: j.number('baseReward'),
        markupReward: j.number('markupReward'),
        totalEarnings: j.number('totalEarnings'),
        hasVariants: j.flag('hasVariants'),
        visible: j.flag('visible'),
      );

  final ProductRef ref;
  final String slug;
  final double officialPrice;
  final double storePrice;
  final double markup;
  final double baseReward;
  final double markupReward;
  final double totalEarnings;
  final bool hasVariants;
  final bool visible;
}

class ShopCatalog {
  const ShopCatalog({
    required this.products,
    required this.canCustomizePrices,
    required this.share,
    required this.arcoin,
  });

  factory ShopCatalog.fromJson(Json j) => ShopCatalog(
        products: Paged.fromJson(j, 'products', ShopProduct.fromJson),
        canCustomizePrices: j.flag('canCustomizePrices'),
        share: ShareContext.fromJson(j.obj('share')),
        arcoin: ArCoinSettings.fromJson(j.obj('arcoin')),
      );

  final Paged<ShopProduct> products;
  final bool canCustomizePrices;
  final ShareContext share;
  final ArCoinSettings arcoin;
}

class ThemePreset {
  const ThemePreset(this.id, this.label, this.primary, this.accent);

  final String id;
  final String label;

  /// `#rrggbb`, as the API stores them.
  final String primary;
  final String accent;
}

class Storefront {
  const Storefront({
    required this.url,
    required this.presets,
    required this.canCustomizePrices,
    required this.setupCompleted,
    required this.hasCustomName,
    required this.draft,
    this.username,
  });

  factory Storefront.fromJson(Json j) {
    final presets = [
      for (final e in j.obj('presets').entries)
        if (e.value is Map)
          ThemePreset(
            e.key,
            (e.value as Map).cast<String, dynamic>().str('label', e.key),
            (e.value as Map).cast<String, dynamic>().str('primary', '#2356b8'),
            (e.value as Map).cast<String, dynamic>().str('accent', '#118bea'),
          ),
    ];
    final theme = j.obj('theme');
    final preset = theme.str('preset', 'ocean');
    final colors = presets.where((p) => p.id == preset).firstOrNull ??
        ThemePreset('ocean', tr('Océan'), '#2356b8', '#118bea');
    return Storefront(
      username: j.strOrNull('username'),
      url: j.str('storefrontUrl'),
      presets: presets,
      canCustomizePrices: j.flag('canCustomizePrices'),
      setupCompleted: j.flag('storeSetupCompleted'),
      hasCustomName: j.flag('hasCustomAppName'),
      draft: StoreDraft(
        appName: j.str('appName'),
        storeName: j.str('storeName'),
        tagline: j.str('tagline'),
        whatsapp: _international(j.str('whatsappNumber')),
        logoUrl: j.strOrNull('logoUrl'),
        bannerUrl: j.strOrNull('bannerUrl'),
        ogImageUrl: j.strOrNull('ogImageUrl'),
        seoTitle: j.str('seoTitle'),
        seoDescription: j.str('seoDescription'),
        socialHandle: j.str('socialHandle'),
        preset: preset,
        primary: theme.str('primary', colors.primary),
        accent: theme.str('accent', colors.accent),
        mode: theme.str('mode', 'system'),
      ),
    );
  }

  /// Stored as digits only: written back with its country code, the form the
  /// server expects when the shop is saved again.
  static String _international(String digits) {
    if (digits.isEmpty || digits.startsWith('+')) return digits;
    return Fmt.malagasyDigits(digits) == null ? '+$digits' : Fmt.phone(digits);
  }

  final String? username;
  final String url;
  final List<ThemePreset> presets;
  final bool canCustomizePrices;
  final bool setupCompleted;
  final bool hasCustomName;

  /// The saved shop, ready to be edited.
  final StoreDraft draft;

  String get name => [draft.storeName, draft.appName, username ?? '']
      .firstWhere((s) => s.isNotEmpty, orElse: () => tr('Ma boutique'));
}

/// Editable part of the shop. Compared field by field to know whether something
/// is left to save.
class StoreDraft {
  const StoreDraft({
    required this.appName,
    required this.storeName,
    required this.tagline,
    required this.whatsapp,
    required this.logoUrl,
    required this.bannerUrl,
    required this.ogImageUrl,
    required this.seoTitle,
    required this.seoDescription,
    required this.socialHandle,
    required this.preset,
    required this.primary,
    required this.accent,
    required this.mode,
  });

  final String appName;
  final String storeName;
  final String tagline;
  final String whatsapp;
  final String? logoUrl;
  final String? bannerUrl;
  final String? ogImageUrl;
  final String seoTitle;
  final String seoDescription;
  final String socialHandle;
  final String preset;
  final String primary;
  final String accent;

  /// `system`, `light` or `dark`.
  final String mode;

  StoreDraft copyWith({
    String? appName,
    String? storeName,
    String? tagline,
    String? whatsapp,
    String? Function()? logoUrl,
    String? Function()? bannerUrl,
    String? Function()? ogImageUrl,
    String? seoTitle,
    String? seoDescription,
    String? socialHandle,
    String? preset,
    String? primary,
    String? accent,
    String? mode,
  }) =>
      StoreDraft(
        appName: appName ?? this.appName,
        storeName: storeName ?? this.storeName,
        tagline: tagline ?? this.tagline,
        whatsapp: whatsapp ?? this.whatsapp,
        logoUrl: logoUrl == null ? this.logoUrl : logoUrl(),
        bannerUrl: bannerUrl == null ? this.bannerUrl : bannerUrl(),
        ogImageUrl: ogImageUrl == null ? this.ogImageUrl : ogImageUrl(),
        seoTitle: seoTitle ?? this.seoTitle,
        seoDescription: seoDescription ?? this.seoDescription,
        socialHandle: socialHandle ?? this.socialHandle,
        preset: preset ?? this.preset,
        primary: primary ?? this.primary,
        accent: accent ?? this.accent,
        mode: mode ?? this.mode,
      );

  /// Body of `PATCH /api/reseller/storefront`: an emptied field is sent as
  /// `null`, which removes it.
  Json toPatch() {
    String? text(String v) => v.trim().isEmpty ? null : v.trim();
    return {
      'appName': appName.trim(),
      'storeName': text(storeName),
      'tagline': text(tagline),
      'whatsappNumber': text(whatsapp),
      'logoUrl': logoUrl,
      'bannerUrl': bannerUrl,
      'ogImageUrl': ogImageUrl,
      'seoTitle': text(seoTitle),
      'seoDescription': text(seoDescription),
      'socialHandle': text(socialHandle),
      'theme': {
        'preset': preset,
        'primary': primary,
        'accent': accent,
        'mode': mode,
      },
    };
  }

  bool sameAs(StoreDraft other) =>
      toPatch().toString() == other.toPatch().toString();
}

class Referral {
  const Referral({
    required this.code,
    required this.isFull,
    required this.shareUrl,
    required this.rewardRate,
    required this.rewardLabel,
    required this.attributionDays,
    required this.pending,
    required this.available,
    required this.cancelled,
    required this.totalWithdrawn,
  });

  static Referral? fromJson(Json j) {
    final r = j.objOrNull('referral');
    if (r == null) return null;
    final rewards = r.obj('rewards');
    return Referral(
      code: r.str('code'),
      isFull: r.str('tier') == 'FULL',
      shareUrl: r.str('shareUrl'),
      rewardRate: r.number('rewardRate'),
      rewardLabel: r.str('rewardLabel'),
      attributionDays: r.integer('attributionDays', 30),
      pending: rewards.number('pending'),
      available: rewards.number('available'),
      cancelled: rewards.number('cancelled'),
      totalWithdrawn: rewards.number('totalWithdrawn'),
    );
  }

  final String code;
  final bool isFull;
  final String shareUrl;
  final double rewardRate;
  final String rewardLabel;
  final int attributionDays;
  final double pending;
  final double available;
  final double cancelled;
  final double totalWithdrawn;
}

class ShareableProduct {
  const ShareableProduct({
    required this.ref,
    required this.price,
    required this.baseReward,
    required this.yourReward,
    required this.shareUrl,
  });

  factory ShareableProduct.fromJson(Json j) => ShareableProduct(
        ref: ProductRef.fromJson(j),
        price: j.number('price'),
        baseReward: j.number('baseReward'),
        yourReward: j.number('yourReward'),
        shareUrl: j.str('shareUrl'),
      );

  final ProductRef ref;
  final double price;
  final double baseReward;
  final double yourReward;
  final String shareUrl;
}

class ShareResultRow {
  const ShareResultRow({
    required this.product,
    required this.orders,
    required this.pending,
    required this.validated,
    required this.paid,
    required this.cancelled,
    required this.total,
  });

  factory ShareResultRow.fromJson(Json j) => ShareResultRow(
        product: ProductRef.fromJson(j.obj('product')),
        orders: j.integer('orders'),
        pending: j.number('pending'),
        validated: j.number('validated'),
        paid: j.number('paid'),
        cancelled: j.number('cancelled'),
        total: j.number('total'),
      );

  final ProductRef product;
  final int orders;
  final double pending;
  final double validated;
  final double paid;
  final double cancelled;
  final double total;
}

class Commission {
  const Commission({
    required this.id,
    required this.amount,
    required this.status,
    required this.product,
    this.createdAt,
    this.orderId,
  });

  factory Commission.fromJson(Json j) => Commission(
        id: j.str('id'),
        amount: j.number('amount'),
        status: j.str('status'),
        createdAt: j.date('createdAt'),
        orderId: j.obj('order').strOrNull('id'),
        product: j.obj('product').str('name', 'Produit Pôma'),
      );

  final String id;
  final double amount;
  final String status;
  final DateTime? createdAt;
  final String? orderId;
  final String product;
}

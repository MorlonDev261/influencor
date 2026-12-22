import '../api/json.dart';

/// Parity and minimum withdrawal, decided by the server.
class ArCoinSettings {
  const ArCoinSettings({this.ariaryPerCoin = 1, this.minWithdrawal = 1});

  factory ArCoinSettings.fromJson(Json j) => ArCoinSettings(
        ariaryPerCoin: j.numberOrNull('ariaryPerCoin') ?? 1,
        minWithdrawal: j.numberOrNull('minWithdrawal') ?? 1,
      );

  final double ariaryPerCoin;
  final double minWithdrawal;

  double toAriary(double coins) => coins * ariaryPerCoin;

  double fromAriary(double ariary) =>
      (ariary < 0 ? 0 : ariary) / (ariaryPerCoin > 0 ? ariaryPerCoin : 1);
}

class ResellerAccount {
  const ResellerAccount({
    required this.isFull,
    required this.active,
    required this.balance,
    required this.pendingBalance,
    required this.totalWithdrawn,
    required this.referralCode,
    required this.referralActive,
    required this.referralUrl,
    required this.shareUrl,
    required this.liteRewardRate,
  });

  factory ResellerAccount.fromJson(Json j) => ResellerAccount(
        isFull: j.str('tier') == 'FULL',
        active: j.str('status') == 'ACTIVE',
        balance: j.number('balance'),
        pendingBalance: j.number('pendingBalance'),
        totalWithdrawn: j.number('totalWithdrawn'),
        referralCode: j.str('referralCode'),
        referralActive: j.flag('referralActive'),
        referralUrl: j.str('referralUrl'),
        shareUrl: j.str('shareUrl'),
        liteRewardRate: j.number('liteRewardRate'),
      );

  /// A validated reseller (with a shop); otherwise a « Revendeur simple ».
  final bool isFull;
  final bool active;
  final double balance;
  final double pendingBalance;
  final double totalWithdrawn;
  final String referralCode;
  final bool referralActive;
  final String referralUrl;
  final String shareUrl;
  final double liteRewardRate;
}

class ResellerApplication {
  const ResellerApplication({required this.status, this.rejectionReason});

  factory ResellerApplication.fromJson(Json j) => ResellerApplication(
        status: j.str('status'),
        rejectionReason: j.strOrNull('rejectionReason'),
      );

  final String status;
  final String? rejectionReason;

  bool get pending => status == 'PENDING';
  bool get rejected => status == 'REJECTED';
}

/// What the signed-in user may open.
enum SpaceAccess { full, lite, suspended, pending, refused, none }

class ResellerProfile {
  const ResellerProfile({
    this.account,
    this.application,
    this.canActivateSimple = false,
  });

  factory ResellerProfile.fromJson(Json j) {
    final reseller = j.objOrNull('reseller');
    final application = j.objOrNull('application');
    return ResellerProfile(
      account: reseller == null ? null : ResellerAccount.fromJson(reseller),
      application: application == null
          ? null
          : ResellerApplication.fromJson(application),
      canActivateSimple: j.flag('simpleResellerEligible'),
    );
  }

  final ResellerAccount? account;
  final ResellerApplication? application;
  final bool canActivateSimple;

  SpaceAccess get access {
    final a = account;
    if (a != null) {
      if (!a.active) return SpaceAccess.suspended;
      return a.isFull ? SpaceAccess.full : SpaceAccess.lite;
    }
    if (application?.pending ?? false) return SpaceAccess.pending;
    return canActivateSimple ? SpaceAccess.refused : SpaceAccess.none;
  }
}

class ResellerLevel {
  const ResellerLevel({
    required this.level,
    required this.label,
    required this.paidSales,
    required this.salesRevenue,
    required this.bonuses,
    this.next,
  });

  factory ResellerLevel.fromJson(Json j) {
    final next = j.objOrNull('next');
    return ResellerLevel(
      level: j.str('level', 'NEW'),
      label: j.str('label'),
      paidSales: j.integer('paidSales'),
      salesRevenue: j.number('salesRevenue'),
      next: next == null
          ? null
          : (
              label: next.str('label'),
              percent: next.integer('percent').clamp(0, 100),
              missingSales: next.integer('missingSales'),
              missingRevenue: next.numberOrNull('missingRevenue'),
            ),
      bonuses: j.list(
          'bonuses',
          (b) => (
                level: b.str('level'),
                label: b.str('label'),
                amount: b.number('amount'),
                received: b.flag('received'),
              )),
    );
  }

  static const order = ['NEW', 'BRONZE', 'SILVER', 'GOLD', 'VIP'];

  final String level;
  final String label;
  final int paidSales;
  final double salesRevenue;
  final ({
    String label,
    int percent,
    int missingSales,
    double? missingRevenue
  })? next;
  final List<({String level, String label, double amount, bool received})>
      bonuses;

  bool reached(String other) => order.indexOf(level) >= order.indexOf(other);
}

/// Mobile Money account of the reseller.
class MobileMoney {
  const MobileMoney({
    this.provider = 'MVOLA',
    this.number = '',
    this.name = '',
  });

  factory MobileMoney.fromJson(Json j) => MobileMoney(
        provider: j.str('paymentProvider', 'MVOLA'),
        number: j.str('recipientNumber'),
        name: j.str('recipientName'),
      );

  static const labels = {
    'MVOLA': 'Mvola',
    'ORANGE_MONEY': 'Orange Money',
    'AIRTEL_MONEY': 'Airtel Money',
  };

  final String provider;
  final String number;
  final String name;

  String get label => labels[provider] ?? provider;

  MobileMoney copyWith({String? provider, String? number, String? name}) =>
      MobileMoney(
        provider: provider ?? this.provider,
        number: number ?? this.number,
        name: name ?? this.name,
      );

  Json toJson() => {
        'paymentProvider': provider,
        'recipientNumber': number.trim(),
        'recipientName': name.trim(),
      };
}

class AlertPreferences {
  const AlertPreferences(
      {required this.push, required this.email, this.emailAddress});

  factory AlertPreferences.fromJson(Json j) => AlertPreferences(
        push: j.flag('push'),
        email: j.flag('email'),
        emailAddress: j.strOrNull('emailAddress'),
      );

  final bool push;
  final bool email;
  final String? emailAddress;
}

class SpaceNotification {
  const SpaceNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.read,
    this.eventKey,
  });

  factory SpaceNotification.fromJson(Json j) => SpaceNotification(
        id: j.str('id'),
        type: j.str('type'),
        title: j.str('title'),
        message: j.str('message'),
        createdAt: j.date('createdAt'),
        read: j.strOrNull('readAt') != null,
        eventKey: j.strOrNull('eventKey'),
      );

  final String id;
  final String type;
  final String title;
  final String message;
  final DateTime? createdAt;
  final bool read;
  final String? eventKey;

  SpaceNotification asRead() => SpaceNotification(
        id: id,
        type: type,
        title: title,
        message: message,
        createdAt: createdAt,
        read: true,
        eventKey: eventKey,
      );

  /// Page of the space this notification is about (same rule as the site).
  String? get path {
    final parts = eventKey?.split(':') ?? const [];
    if (parts.length < 2 || parts[1].isEmpty) return null;
    final id = parts[1];
    if (type == 'ORDER_CREATED' || type == 'ORDER_VALIDATED') {
      final reference = id.length > 8 ? id.substring(id.length - 8) : id;
      return '/space/orders/${reference.toUpperCase()}';
    }
    if (type.startsWith('WITHDRAWAL_')) {
      return '/space/withdrawals/${Uri.encodeComponent(id)}';
    }
    return null;
  }
}

class SupportContact {
  const SupportContact(
      {this.hours = '', this.phone, this.whatsapp, this.email});

  factory SupportContact.fromJson(Json j) => SupportContact(
        hours: j.str('hours'),
        phone: j.strOrNull('phoneUrl'),
        whatsapp: j.strOrNull('whatsappUrl'),
        email: j.strOrNull('email'),
      );

  final String hours;
  final String? phone;
  final String? whatsapp;
  final String? email;
}

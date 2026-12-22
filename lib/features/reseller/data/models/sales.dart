import '../api/json.dart';
import 'account.dart';
import '../../l10n/space_text.dart';

/// One page of a list, as the API cuts it.
class Paged<T> {
  const Paged(this.items, {this.page = 1, this.totalPages = 1, this.total = 0});

  factory Paged.fromJson(Json j, String key, T Function(Json) read) {
    final p = j.obj('pagination');
    return Paged(
      j.list(key, read),
      page: p.integer('page', 1),
      totalPages: p.integer('totalPages', 1),
      total: p.integer('total'),
    );
  }

  final List<T> items;
  final int page;
  final int totalPages;
  final int total;
}

class ProductRef {
  const ProductRef({required this.id, required this.name, this.image});

  factory ProductRef.fromJson(Json j) => ProductRef(
        id: j.str('id', j.str('productId')),
        name: j.str('name', 'Produit'),
        image: j.strOrNull('image'),
      );

  final String id;
  final String name;
  final String? image;
}

class OrderCustomer {
  const OrderCustomer(
      {this.id, this.name, this.avatar, this.phone, this.registered = false});

  factory OrderCustomer.fromJson(Json j) => OrderCustomer(
        id: j.strOrNull('id'),
        name: j.strOrNull('displayName'),
        avatar: j.strOrNull('avatarUrl'),
        phone: j.strOrNull('phone'),
        registered: j.flag('isRegistered'),
      );

  final String? id;
  final String? name;
  final String? avatar;
  final String? phone;
  final bool registered;

  String get label => name ?? tr('Client');
}

class OrderItem {
  const OrderItem({
    required this.product,
    required this.quantity,
    required this.storePrice,
    required this.markup,
    required this.baseReward,
    this.color,
    this.storage,
    this.officialPrice,
  });

  factory OrderItem.fromJson(Json j) => OrderItem(
        product: ProductRef.fromJson(j),
        color: j.strOrNull('color'),
        storage: j.strOrNull('storageSize'),
        quantity: j.integer('quantity', 1),
        officialPrice: j.numberOrNull('officialPrice'),
        storePrice: j.numberOrNull('storePrice') ?? j.number('price'),
        markup: j.number('resellerMarkup'),
        baseReward: j.number('baseReward'),
      );

  final ProductRef product;
  final String? color;
  final String? storage;
  final int quantity;
  final double? officialPrice;
  final double storePrice;
  final double markup;
  final double baseReward;

  String get label =>
      storage == null ? product.name : '${product.name} $storage';
}

class ResellerOrder {
  const ResellerOrder({
    required this.id,
    required this.reference,
    required this.createdAt,
    required this.status,
    required this.total,
    required this.customer,
    required this.items,
    required this.earningsReward,
    required this.earningsMarkup,
    required this.earningsTotal,
    required this.earningsStatuses,
    required this.subtotal,
    required this.discount,
    required this.commissions,
    this.attribution,
    this.promoCode,
    this.payment,
  });

  factory ResellerOrder.fromJson(Json j) {
    final earnings = j.obj('earnings');
    final payment = j.objOrNull('payment');
    return ResellerOrder(
      id: j.str('id'),
      reference: j.str('reference'),
      createdAt: j.date('createdAt'),
      status: j.str('status'),
      total: j.number('total'),
      subtotal: j.numberOrNull('subtotal') ?? j.number('total'),
      discount: j.number('discountTotal'),
      promoCode: j.strOrNull('promoCode'),
      attribution: j.strOrNull('attribution'),
      customer: OrderCustomer.fromJson(j.obj('customer')),
      items: j.list('items', OrderItem.fromJson),
      earningsReward: earnings.number('baseReward'),
      earningsMarkup: earnings.number('markup'),
      earningsTotal: earnings.number('total'),
      earningsStatuses: earnings.strings('statuses'),
      commissions: earnings.list(
          'commissions',
          (c) => (
                type: c.str('type'),
                status: c.str('status'),
                amount: c.number('amount'),
                createdAt: c.date('createdAt'),
              )),
      payment: payment == null
          ? null
          : (
              method: payment.str('method'),
              status: payment.str('status'),
              amount: payment.number('amount'),
              updatedAt: payment.date('confirmedAt'),
            ),
    );
  }

  final String id;
  final String reference;
  final DateTime? createdAt;
  final String status;
  final double total;
  final double subtotal;
  final double discount;
  final String? promoCode;

  /// `subdomain` (the shop), `referral` (a link or code) or `null`.
  final String? attribution;
  final OrderCustomer customer;
  final List<OrderItem> items;
  final double earningsReward;
  final double earningsMarkup;
  final double earningsTotal;
  final List<String> earningsStatuses;
  final List<({String type, String status, double amount, DateTime? createdAt})>
      commissions;
  final ({
    String method,
    String status,
    double amount,
    DateTime? updatedAt
  })? payment;
}

class OrdersPage {
  const OrdersPage({required this.orders, this.month});

  factory OrdersPage.fromJson(Json j) {
    final stats = j.objOrNull('stats');
    return OrdersPage(
      orders: Paged.fromJson(j, 'orders', ResellerOrder.fromJson),
      month: stats == null
          ? null
          : (
              label: stats.str('monthLabel'),
              count: stats.integer('orderCount'),
              revenue: stats.number('revenue'),
              earnings: stats.number('earnings'),
              average: stats.number('avgOrderValue'),
            ),
    );
  }

  final Paged<ResellerOrder> orders;
  final ({
    String label,
    int count,
    double revenue,
    double earnings,
    double average
  })? month;
}

class ResellerCustomer {
  const ResellerCustomer({
    required this.id,
    required this.status,
    required this.orderCount,
    required this.totalSpent,
    required this.products,
    required this.orders,
    this.name,
    this.avatar,
    this.phone,
    this.firstOrderAt,
    this.lastOrderAt,
    this.averageDays,
  });

  factory ResellerCustomer.fromJson(Json j) => ResellerCustomer(
        id: j.str('id'),
        name: j.strOrNull('displayName'),
        avatar: j.strOrNull('avatarUrl'),
        phone: j.strOrNull('phone'),
        status: j.str('status'),
        orderCount: j.integer('orderCount'),
        totalSpent: j.number('totalSpent'),
        firstOrderAt: j.date('firstOrderAt'),
        lastOrderAt: j.date('lastOrderAt'),
        averageDays: j.numberOrNull('averageDaysBetweenOrders')?.round(),
        products: j.list(
            'products',
            (p) => (
                  product: ProductRef.fromJson(p),
                  quantity: p.integer('quantity', 1),
                )),
        orders: j.list('orders', ResellerOrder.fromJson),
      );

  final String id;
  final String? name;
  final String? avatar;
  final String? phone;

  /// `nouveau`, `fidèle` or `inactif`.
  final String status;
  final int orderCount;
  final double totalSpent;
  final DateTime? firstOrderAt;
  final DateTime? lastOrderAt;
  final int? averageDays;
  final List<({ProductRef product, int quantity})> products;
  final List<ResellerOrder> orders;

  String get label => name ?? tr('Client');
}

class EarningEntry {
  const EarningEntry({
    required this.id,
    required this.reference,
    required this.createdAt,
    required this.product,
    required this.quantity,
    required this.baseReward,
    required this.markup,
    required this.total,
    required this.status,
    required this.source,
    this.officialPrice,
    this.storePrice,
  });

  factory EarningEntry.fromJson(Json j) => EarningEntry(
        id: j.str('id'),
        reference: j.str('orderReference'),
        createdAt: j.date('createdAt'),
        product: ProductRef.fromJson(j.obj('product')),
        quantity: j.integer('quantity', 1),
        officialPrice: j.numberOrNull('officialPrice'),
        storePrice: j.numberOrNull('storePrice'),
        baseReward: j.number('baseReward'),
        markup: j.number('markup'),
        total: j.number('total'),
        status: j.str('status'),
        source: j.str('source'),
      );

  final String id;
  final String reference;
  final DateTime? createdAt;
  final ProductRef product;
  final int quantity;
  final double? officialPrice;
  final double? storePrice;
  final double baseReward;
  final double markup;
  final double total;
  final String status;
  final String source;
}

class EarningsPage {
  const EarningsPage({
    required this.entries,
    required this.arcoin,
    required this.platformRewards,
    required this.productMargins,
    required this.levelBonuses,
    required this.adjustments,
    required this.pending,
    required this.available,
    required this.totalWithdrawn,
    required this.totalEarnings,
  });

  factory EarningsPage.fromJson(Json j) {
    final s = j.obj('summary');
    return EarningsPage(
      entries: Paged.fromJson(j, 'entries', EarningEntry.fromJson),
      arcoin: ArCoinSettings.fromJson(j.obj('arcoin')),
      platformRewards: s.number('platformRewards'),
      productMargins: s.number('productMargins'),
      levelBonuses: s.number('levelBonuses'),
      adjustments: s.number('adjustments'),
      pending: s.number('pending'),
      available: s.number('available'),
      totalWithdrawn: s.number('totalWithdrawn'),
      totalEarnings: s.number('totalEarnings'),
    );
  }

  final Paged<EarningEntry> entries;
  final ArCoinSettings arcoin;
  final double platformRewards;
  final double productMargins;
  final double levelBonuses;
  final double adjustments;
  final double pending;
  final double available;
  final double totalWithdrawn;
  final double totalEarnings;
}

class Withdrawal {
  const Withdrawal({
    required this.id,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.isBank,
    this.cancelledAt,
    this.reference,
    this.mobileMoney = const MobileMoney(),
    this.bankAccountName,
    this.bankRib,
  });

  factory Withdrawal.fromJson(Json j) => Withdrawal(
        id: j.str('id'),
        amount: j.number('amount'),
        status: j.str('status'),
        reference: j.strOrNull('reference'),
        createdAt: j.date('createdAt'),
        cancelledAt: j.date('cancelledAt'),
        isBank: j.str('paymentMethod') == 'BANK',
        mobileMoney: MobileMoney.fromJson(j),
        bankAccountName: j.strOrNull('bankAccountName'),
        bankRib: j.strOrNull('bankRib'),
      );

  final String id;
  final double amount;
  final String status;
  final String? reference;
  final DateTime? createdAt;
  final DateTime? cancelledAt;
  final bool isBank;
  final MobileMoney mobileMoney;
  final String? bankAccountName;
  final String? bankRib;

  /// Only one request at a time: a new one is refused while this one is open.
  bool get open => status == 'PENDING' || status == 'APPROVED';
}

class WithdrawalReceipt {
  const WithdrawalReceipt({
    required this.state,
    required this.title,
    required this.amount,
    required this.text,
    required this.rows,
    required this.fileName,
    this.local,
    this.methodLogo,
  });

  factory WithdrawalReceipt.fromJson(Json j) {
    final rows = j['rows'];
    return WithdrawalReceipt(
      state: j.str('state'),
      title: j.str('title'),
      amount: j.str('amount'),
      local: j.strOrNull('local'),
      text: j.str('text'),
      rows: [
        if (rows is List)
          for (final row in rows)
            if (row is List && row.length == 2) ('${row[0]}', '${row[1]}'),
      ],
      methodLogo: j.strOrNull('methodLogo'),
      fileName: j.str('fileName', 'recu-influencor.png'),
    );
  }

  /// `PAID`, `PENDING` or `REJECTED`.
  final String state;
  final String title;
  final String amount;
  final String? local;
  final String text;
  final List<(String, String)> rows;
  final String? methodLogo;
  final String fileName;
}

/// Daily values drawn by the trend chart.
class Trend {
  const Trend(
      {required this.dates, required this.series, this.totals = const {}});

  factory Trend.earnings(Json j) => Trend._(j, const ['cumulative', 'amount']);

  factory Trend.activity(Json j) => Trend._(j, const ['visits', 'codeUses']);

  factory Trend._(Json j, List<String> keys) {
    final points = j.list('points', (p) => p);
    final totals = j.obj('totals');
    return Trend(
      dates: [
        for (final p in points) DateTime.parse('${p.str('date')}T00:00:00Z')
      ],
      series: {
        for (final key in keys) key: [for (final p in points) p.number(key)],
      },
      totals: {for (final key in totals.keys) key: totals.integer(key)},
    );
  }

  final List<DateTime> dates;
  final Map<String, List<double>> series;
  final Map<String, int> totals;
}

class SalesStats {
  const SalesStats({
    required this.orderCount,
    required this.revenue,
    required this.averageOrder,
    required this.earnings,
    required this.conversionOrders,
    required this.conversionPeople,
    required this.topProducts,
    this.conversionRate,
    this.conversionSince,
  });

  factory SalesStats.fromJson(Json j) {
    final c = j.obj('conversion');
    final since = c.strOrNull('since');
    return SalesStats(
      orderCount: j.integer('orderCount'),
      revenue: j.number('revenue'),
      averageOrder: j.number('averageOrder'),
      earnings: j.number('earnings'),
      conversionRate: c.numberOrNull('rate'),
      conversionOrders: c.integer('orders'),
      conversionPeople: c.integer('people'),
      conversionSince:
          since == null ? null : DateTime.tryParse('${since}T00:00:00Z'),
      topProducts: j.list(
          'topProducts',
          (p) => (
                product: ProductRef.fromJson(p),
                quantity: p.integer('quantity'),
                revenue: p.number('revenue'),
                earnings: p.number('earnings'),
              )),
    );
  }

  /// Identifier sent to the API, label shown.
  static Map<String, String> get periods => {
        '7d': tr('7 jours'),
        '30d': tr('30 jours'),
        'month': tr('Ce mois'),
        'last_month': tr('Mois passé'),
        '12m': tr('12 mois'),
        'all': tr('Depuis le début'),
      };

  final int orderCount;
  final double revenue;
  final double averageOrder;
  final double earnings;
  final double? conversionRate;
  final int conversionOrders;
  final int conversionPeople;
  final DateTime? conversionSince;
  final List<
          ({ProductRef product, int quantity, double revenue, double earnings})>
      topProducts;
}

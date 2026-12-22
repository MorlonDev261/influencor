import '../data/models/account.dart';
import '../l10n/space_text.dart';

/// Amounts, dates and phone numbers written as on the site. Everything is in
/// Madagascar time: the server cuts its days and months there too.
abstract final class Fmt {
  static const _nbsp = '\u00A0';
  static const _frenchMonths = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', //
    'septembre', 'octobre', 'novembre', 'décembre',
  ];
  static const _frenchShortMonths = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', //
    'sept.', 'oct.', 'nov.', 'déc.',
  ];
  static const _monthNames = {
    'fr': _frenchMonths,
    'en': [
      'January', 'February', 'March', 'April', 'May', 'June', 'July', //
      'August', 'September', 'October', 'November', 'December',
    ],
    'mg': [
      'janoary', 'febroary', 'martsa', 'aprily', 'mey', 'jona', 'jolay', //
      'aogositra', 'septambra', 'oktobra', 'novambra', 'desambra',
    ],
  };
  static const _shortMonthNames = {
    'fr': _frenchShortMonths,
    'en': [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', //
      'Oct', 'Nov', 'Dec',
    ],
    'mg': [
      'jan.', 'feb.', 'mar.', 'apr.', 'mey', 'jona', 'jol.', 'aog.', //
      'sept.', 'okt.', 'nov.', 'des.',
    ],
  };
  static const _dayNames = {
    'fr': [
      'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', //
      'dimanche',
    ],
    'en': [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
      'Sunday',
    ],
    'mg': [
      'alatsinainy', 'talata', 'alarobia', 'alakamisy', 'zoma', 'sabotsy', //
      'alahady',
    ],
  };
  static List<String> _names(Map<String, List<String>> all) =>
      all[SpaceText.code] ?? all['fr']!;

  /// A date already written by the server (`décembre 2026`,
  /// `10 déc. 2026, 10:00`), with its month in the language of the app.
  static String serverDate(String text) {
    if (SpaceText.code == 'fr') return text;
    for (final (french, names) in [
      (_frenchMonths, _names(_monthNames)),
      (_frenchShortMonths, _names(_shortMonthNames)),
    ]) {
      for (final (i, month) in french.indexed) {
        final found = RegExp('^(\\d{1,2} )?${RegExp.escape(month)} (\\d{4})')
            .firstMatch(text);
        if (found != null) return text.replaceFirst(month, names[i]);
      }
    }
    return text;
  }

  /// `1 234,5`: at most three decimals, like the site.
  static String number(num value) {
    final negative = value < 0;
    final text = value.abs().toStringAsFixed(3);
    final dot = text.indexOf('.');
    final whole = text.substring(0, dot);
    final decimals = text.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '');
    final grouped =
        whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => _nbsp);
    final out = decimals.isEmpty ? grouped : '$grouped,$decimals';
    return negative && out != '0' ? '-$out' : out;
  }

  static String ariary(num value) => '${number(value.round())}${_nbsp}Ar';

  static String arCoin(num value) => '${number(value)}${_nbsp}ArCoin';

  /// Rounded, for summaries.
  static String coins(num value) => arCoin(value.round());

  static String parity(ArCoinSettings s) =>
      '1 ArCoin = ${number(s.ariaryPerCoin)} Ariary (MGA)';

  static String percent(num value) => '${number(value)}$_nbsp%';

  /// `3 ventes`, `1 vente`.

  static DateTime _local(DateTime d) => d.toUtc().add(const Duration(hours: 3));

  /// `11/12/2026`
  static String date(DateTime? d) {
    if (d == null) return '—';
    final l = _local(d);
    return '${_two(l.day)}/${_two(l.month)}/${l.year}';
  }

  /// `11 déc.`
  static String dayMonth(DateTime? d) {
    if (d == null) return '—';
    final l = _local(d);
    return '${l.day} ${_names(_shortMonthNames)[l.month - 1]}';
  }

  /// `11 déc. 2026`
  static String shortDate(DateTime? d) =>
      d == null ? '—' : '${dayMonth(d)} ${_local(d).year}';

  /// `11 décembre 2026`, or `vendredi 11 décembre 2026`.
  static String longDate(DateTime? d, {bool weekday = false}) {
    if (d == null) return '—';
    final l = _local(d);
    final text = '${l.day} ${_names(_monthNames)[l.month - 1]} ${l.year}';
    return weekday ? '${_names(_dayNames)[l.weekday - 1]} $text' : text;
  }

  static String relative(DateTime? d, {DateTime? now}) {
    if (d == null) return '';
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return tr("à l'instant");
    if (diff.inMinutes < 60) return tr('il y a {0} min', [diff.inMinutes]);
    if (diff.inHours < 24) return tr('il y a {0} h', [diff.inHours]);
    if (diff.inDays < 7) return tr('il y a {0} j', [diff.inDays]);
    return shortDate(d);
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `+261 34 12 345 67` for a Malagasy number, unchanged otherwise.
  static String phone(String raw) {
    final digits = malagasyDigits(raw);
    if (digits == null) return raw;
    return '+261 ${digits.substring(0, 2)} ${digits.substring(2, 4)} '
        '${digits.substring(4, 7)} ${digits.substring(7)}';
  }

  /// The nine digits after `+261` (or the leading `0`), or `null`.
  static String? malagasyDigits(String raw) {
    if (!RegExp(r'^[\d\s().+-]*$').hasMatch(raw)) return null;
    final compact = raw.replaceAll(RegExp(r'[^\d+]'), '');
    final m = RegExp(r'^(?:\+261|00261|261|0)0?(3\d{8})$').firstMatch(compact);
    return m?[1];
  }

  /// First and last instant of a period filter, in Madagascar time.
  static ({DateTime from, DateTime to})? monthBounds(String period,
      {DateTime? now}) {
    final offset =
        switch (period) { 'month' => 0, 'last_month' => -1, _ => null };
    if (offset == null) return null;
    final l = _local(now ?? DateTime.now());
    DateTime start(int month) =>
        DateTime.utc(l.year, month).subtract(const Duration(hours: 3));
    return (
      from: start(l.month + offset),
      to: start(l.month + offset + 1).subtract(const Duration(milliseconds: 1)),
    );
  }
}

/// Reads an amount typed by the user (`12 500`, `12,5`), or `null`.
double? parseAmount(String text) {
  final cleaned = text.replaceAll(RegExp(r'\s'), '').replaceFirst(',', '.');
  return cleaned.isEmpty ? null : double.tryParse(cleaned);
}

/// Why an amount cannot be withdrawn, or `null`. The server decides again: this
/// only avoids a useless round trip.
String? withdrawalError(double? amount, double balance, double minimum) {
  final invalid = tr('Saisissez un montant valide, en nombre entier.');
  final tooLow =
      tr('Montant trop bas. Minimum de retrait : {0}.', [Fmt.arCoin(minimum)]);
  if (amount == null || !amount.isFinite || amount <= 0) return invalid;
  // « Tout retirer » is the only request that may carry decimals.
  if (balance > 0 && (amount - balance).abs() < 1e-3) {
    return balance < minimum ? tooLow : null;
  }
  if (amount > balance) return tr('Ce montant dépasse votre solde disponible.');
  if (amount != amount.truncateToDouble()) return invalid;
  return amount < minimum ? tooLow : null;
}

/// Problem with a promo code chosen by the reseller, or `null`.
String? promoCodeError(String code) {
  if (code.isEmpty) return tr('Saisissez un code.');
  if (!RegExp(r'^[A-Z0-9]+$').hasMatch(code)) {
    return tr('Lettres et chiffres uniquement, sans espace, accent ni tiret.');
  }
  if (code.length < 4 || code.length > 20) {
    return tr('Le code doit faire entre 4 et 20 caractères.');
  }
  if (!code.contains(RegExp('[A-Z]'))) {
    return tr('Le code doit contenir au moins une lettre.');
  }
  return null;
}

/// Problem with a Mobile Money account, or `null`.
String? mobileMoneyError(MobileMoney m) {
  if (Fmt.malagasyDigits(m.number) == null) {
    return tr('Saisissez un numéro Mobile Money malgache valide.');
  }
  if (m.name.trim().length < 2) return tr('Saisissez le nom du titulaire.');
  return null;
}

/// Labels shared by every screen: one status, one name.
abstract final class Labels {
  static Map<String, String> get order => {
        'PENDING': tr('En attente'),
        'PROCESSING': tr('En traitement'),
        'PAID': tr('Payée'),
        'SHIPPED': tr('Expédiée'),
        'DELIVERED': tr('Livrée'),
        'CANCELLED': tr('Annulée'),
        'REFUNDED': tr('Remboursée'),
        'PARTIALLY_REFUNDED': tr('Remb. partiel'),
      };
  static Map<String, String> get commission => {
        'PENDING': tr('En attente'),
        'VALIDATED': tr('Disponible'),
        'PAID': tr('Payée'),
        'CANCELLED': tr('Annulée'),
      };
  static Map<String, String> get source => {
        'SUBDOMAIN': tr('Votre boutique'),
        'PROMO': tr('Votre code / lien'),
        'LITE': tr('Lien de partage'),
      };
  static Map<String, String> get withdrawal => {
        'PENDING': tr('En attente'),
        'APPROVED': tr('Approuvé'),
        'REJECTED': tr('Refusé'),
        'CANCELLED': tr('Annulé'),
        'COMPLETED': tr('Payé'),
      };
  static Map<String, String> get payment => {
        'PENDING': tr('En attente de paiement'),
        'COMPLETED': tr('Paiement confirmé'),
        'FAILED': tr('Paiement échoué'),
        'CANCELLED': tr('Paiement annulé'),
      };
}

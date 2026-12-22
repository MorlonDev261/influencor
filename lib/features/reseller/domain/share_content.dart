import '../data/models/shop.dart';
import '../l10n/space_text.dart';

/// What a share button sends: same links and same words as the website.
class ShareContent {
  ShareContent({
    required this.url,
    required this.text,
    required this.title,
    required this.note,
    String? linkLabel,
    String? socialHint,
    this.qrFileName,
  })  : linkLabel = linkLabel ?? tr('Votre lien personnel'),
        socialHint = socialHint ?? tr('votre photo ou votre vidéo');

  /// The shop: its address alone attributes the sale.
  factory ShareContent.store(String name, String url) => ShareContent(
        url: url,
        text: tr('Découvrez ma boutique {0}', [name]),
        title: name,
        note: tr('Une commande passée par votre boutique vous est attribuée.'),
        linkLabel: tr('Lien de votre boutique'),
        qrFileName: 'qr-boutique.png',
      );

  /// Promises no discount: it depends on each product.
  factory ShareContent.promoCode(String code, String baseUrl) => ShareContent(
        url: ShareContext.withCode(baseUrl, code),
        text: tr('Commandez avec mon code promo {0}', [code]),
        title: tr('Code promo {0}', [code]),
        note: tr(
            "Ce lien porte votre code : une commande passée après l'avoir suivi vous est attribuée."),
        qrFileName: 'qr-code-promo-${code.toLowerCase()}.png',
      );

  factory ShareContent.product(String name, String url) => ShareContent(
        url: url,
        text: tr('Découvrez {0}', [name]),
        title: name,
        note: tr(
            "Ce lien contient votre identifiant. Si une personne commande après l'avoir suivi, la vente vous est attribuée."),
        socialHint: tr('votre photo ou votre vidéo du produit'),
      );

  final String url;

  /// Ready-made message, without the link: each channel adds it its own way.
  final String text;
  final String title;
  final String note;
  final String linkLabel;
  final String socialHint;

  /// Set: the sheet also offers the QR code of the link.
  final String? qrFileName;
}

enum ShareChannel {
  whatsapp('WhatsApp', 0xFF25D366),
  facebook('Facebook', 0xFF1877F2),
  messenger('Messenger', 0xFF0084FF),
  telegram('Telegram', 0xFF229ED9),
  x('X', 0xFF0F172A),
  sms('SMS', 0xFF16A34A),
  email('E-mail', 0xFF64748B);

  const ShareChannel(this.label, this.color);

  final String label;

  /// Brands keep their name in every language.
  String get shown => this == email ? tr(label) : label;

  /// Official colour of the brand, recognised at a glance.
  final int color;

  Uri uriFor(ShareContent c) {
    final url = Uri.encodeComponent(c.url);
    final text = Uri.encodeComponent(c.text);
    final both = Uri.encodeComponent('${c.text} ${c.url}');
    return Uri.parse(switch (this) {
      whatsapp => 'https://wa.me/?text=$both',
      facebook => 'https://www.facebook.com/sharer/sharer.php?u=$url',
      messenger => 'fb-messenger://share?link=$url',
      telegram => 'https://t.me/share/url?url=$url&text=$text',
      x => 'https://twitter.com/intent/tweet?text=$text&url=$url',
      sms => 'sms:?&body=$both',
      email => 'mailto:?subject=${Uri.encodeComponent(c.title)}&body=$both',
    });
  }
}

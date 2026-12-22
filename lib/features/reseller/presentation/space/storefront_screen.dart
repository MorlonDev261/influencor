import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/picker/app_file_picker.dart';
import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/shop.dart';
import '../../domain/formats.dart';
import '../../domain/share_content.dart';
import 'cards.dart';
import 'products_screen.dart';
import 'share_sheet.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

enum _Picture { logo, banner, og }

/// A picture chosen on the device, sent only when the shop is saved.
typedef _Staged = ({Uint8List bytes, String name, String type});

class StorefrontScreen extends StatelessWidget {
  const StorefrontScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      SpaceBody(title: tr('Ma boutique'), blocks: [
        Loaded<Storefront>(
          storefrontProvider,
          builder: (_, store) => _Editor(store),
        ),
      ]);
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.store);
  final Storefront store;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> with Submitting {
  late StoreDraft _draft = widget.store.draft;
  final _staged = <_Picture, _Staged>{};

  /// Open until the shop is set up, folded afterwards.
  late var _open = !widget.store.setupCompleted;
  var _saved = false;

  late final _fields = {
    for (final name in const [
      'appName',
      'storeName',
      'tagline',
      'whatsapp',
      'seoTitle',
      'seoDescription',
      'socialHandle',
    ])
      name: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    _fill();
  }

  @override
  void didUpdateWidget(_Editor old) {
    super.didUpdateWidget(old);
    // Read again in the background: never over something being written.
    if (old.store != widget.store && !busy && !_dirtyAgainst(old.store)) {
      _draft = widget.store.draft;
      _fill();
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill() {
    final values = {
      'appName': _draft.appName,
      'storeName': _draft.storeName,
      'tagline': _draft.tagline,
      'whatsapp': _draft.whatsapp,
      'seoTitle': _draft.seoTitle,
      'seoDescription': _draft.seoDescription,
      'socialHandle': _draft.socialHandle,
    };
    for (final e in values.entries) {
      if (_fields[e.key]!.text != e.value) _fields[e.key]!.text = e.value;
    }
  }

  bool _dirtyAgainst(Storefront store) =>
      _staged.isNotEmpty || !_draft.sameAs(store.draft);

  bool get _dirty => _dirtyAgainst(widget.store);

  void _update(StoreDraft draft) => setState(() {
        _draft = draft;
        _saved = false;
        error = null;
      });

  void _typed() => _update(_draft.copyWith(
        appName: _fields['appName']!.text,
        storeName: _fields['storeName']!.text,
        tagline: _fields['tagline']!.text,
        whatsapp: _fields['whatsapp']!.text,
        seoTitle: _fields['seoTitle']!.text,
        seoDescription: _fields['seoDescription']!.text,
        socialHandle: _fields['socialHandle']!.text,
      ));

  String? get _nameError {
    final name = _draft.appName.trim();
    if (name.contains(RegExp('[<>]'))) {
      return tr('Les caractères < et > ne sont pas autorisés.');
    }
    return name.length == 1 ? tr('Minimum 2 caractères.') : null;
  }

  static final _international = RegExp(r'^\+[1-9]\d{7,14}$');

  String? get _whatsappError {
    final text = _draft.whatsapp.trim();
    if (text.isEmpty || Fmt.malagasyDigits(text) != null) return null;
    final compact = text
        .replaceAll(RegExp(r'[\s().-]'), '')
        .replaceFirst(RegExp('^00'), '+');
    return _international.hasMatch(compact)
        ? null
        : tr(
            'Numéro invalide. Écrivez-le au format international, par exemple +261 34 12 345 67.');
  }

  void _reset() => setState(() {
        _draft = widget.store.draft;
        _staged.clear();
        _saved = false;
        error = null;
        _fill();
      });

  Future<void> _save() async {
    if (_draft.appName.trim().length < 2) {
      return refuse(tr("Choisissez d'abord le nom que verront vos clients."));
    }
    final problem = _nameError ?? _whatsappError;
    if (problem != null) return refuse(problem);
    var draft = _draft;
    final ok = await submit((api) async {
      for (final MapEntry(key: picture, value: file) in _staged.entries) {
        final url = await api.uploadImage(
          bytes: file.bytes,
          filename: file.name,
          contentType: file.type,
          folder: picture == _Picture.og ? 'reseller-og' : 'reseller-shop',
        );
        draft = _withPicture(draft, picture, url);
      }
      await api.saveStorefront(draft);
    });
    if (!ok || !mounted) return;
    setState(() {
      _draft = draft;
      _staged.clear();
      _saved = true;
    });
    refreshSpace();
  }

  static StoreDraft _withPicture(
          StoreDraft draft, _Picture picture, String? url) =>
      switch (picture) {
        _Picture.logo => draft.copyWith(logoUrl: () => url),
        _Picture.banner => draft.copyWith(bannerUrl: () => url),
        _Picture.og => draft.copyWith(ogImageUrl: () => url),
      };

  String? _address(_Picture picture) => switch (picture) {
        _Picture.logo => _draft.logoUrl,
        _Picture.banner => _draft.bannerUrl,
        _Picture.og => _draft.ogImageUrl,
      };

  static const _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'avif': 'image/avif',
  };

  Future<void> _choose(_Picture picture) async {
    final limit = picture == _Picture.og ? 50 : 5;
    final ({String name, Uint8List bytes})? file;
    try {
      file = await AppFilePicker.pickPicture();
    } on PlatformException {
      return refuse(tr("L'image n'a pas pu être ouverte."));
    }
    if (file == null || !mounted) return;
    final type = _types[file.name.split('.').last.toLowerCase()];
    final (:name, :bytes) = file;
    if (type == null) {
      return refuse(tr('Choisissez une image JPEG, PNG, WebP ou AVIF.'));
    }
    if (bytes.length > limit * 1024 * 1024) {
      return refuse(tr("L'image dépasse {0} Mo.", [limit]));
    }
    setState(() {
      _staged[picture] = (bytes: bytes, name: name, type: type);
      _saved = false;
      error = null;
    });
  }

  void _remove(_Picture picture) {
    _staged.remove(picture);
    _update(_withPicture(_draft, picture, null));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SpaceColumns(
      left: [
        _Preview(draft: _draft, pictures: _staged),
        if (_dirty)
          BoldText(tr(
              "Aperçu en temps réel : rien n'est publié tant que vous n'avez pas touché **Enregistrer**.")),
        _ShopLink(store),
        PromoCodeCard(shareBase: store.url),
      ],
      right: [
        SpaceCard(
          child: SpaceStack([
            Semantics(
              button: true,
              expanded: _open,
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(children: [
                    Icon(Icons.palette_outlined, color: context.colors.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Heading(tr('Personnaliser'))),
                    if (_dirty)
                      Flexible(
                          child:
                              Pill(tr('Non enregistré'), tone: Tone.warning)),
                    Icon(_open ? Icons.expand_less : Icons.expand_more),
                  ]),
                ),
              ),
            ),
            if (_open) ..._form(context),
            if (error != null)
              Notice(error!)
            else if (_saved)
              Notice(tr('Boutique enregistrée.'), tone: Tone.success),
            if (_open || _dirty) ...[
              BusyButton(
                label: busy ? tr('Enregistrement…') : tr('Enregistrer'),
                busy: busy,
                onPressed: _dirty ? () => unawaited(_save()) : null,
              ),
              TextButton(
                onPressed: _dirty && !busy ? _reset : null,
                child: Text(tr('Réinitialiser')),
              ),
            ],
          ]),
        ),
        const _Showcase(),
      ],
    );
  }

  List<Widget> _form(BuildContext context) => [
        if (!widget.store.canCustomizePrices)
          Notice(
              widget.store.hasCustomName
                  ? tr(
                      'Enregistrez un nom et un thème pour pouvoir définir vos propres prix.')
                  : tr(
                      'Enregistrez un nom personnalisé et un thème pour pouvoir définir vos propres prix.'),
              tone: Tone.warning),
        Heading(tr('Identité')),
        _field('appName', tr('Nom de votre application'),
            hint: tr('Ex. Smartphone Mada'),
            helper: tr(
                'Remplace « Pôma Original » partout sur votre boutique. Obligatoire pour débloquer vos prix.'),
            problem: _nameError,
            max: 40),
        _field('storeName', tr('Nom commercial de la boutique'),
            hint: tr('Ex. Tech Store Antananarivo'),
            helper: tr(
                "Optionnel. Sans valeur, le nom de l'application est utilisé."),
            max: 60),
        _field('tagline', tr('Accroche'),
            hint: tr('Ex. Les meilleurs iPhone de Tana'),
            helper: tr('Une phrase courte affichée sous votre nom.'),
            max: 120),
        _field('whatsapp', tr('Numéro WhatsApp'),
            hint: '+261 34 12 345 67',
            helper: tr(
                "Optionnel. Vos clients vous écrivent directement ; sans numéro, aucun bouton ne s'affiche."),
            problem: _whatsappError,
            keyboard: TextInputType.phone,
            max: 30),
        const Divider(),
        Heading(tr('Logo et bannière')),
        _picture(_Picture.logo, tr('Logo'),
            tr('Image carrée, 512 × 512 px conseillé. 5 Mo maximum.'),
            empty: tr("Sans logo, celui de Pôma Original s'affiche.")),
        _picture(_Picture.banner, tr('Bannière'),
            tr('En haut de votre boutique. 1600 × 500 px conseillé, sujet au centre. 5 Mo maximum.'),
            empty: tr("Sans bannière, un visuel par défaut s'affiche.")),
        const Divider(),
        Heading(tr('Apparence')),
        _Presets(
          presets: widget.store.presets,
          selected: _draft.preset,
          onSelected: (p) => _update(_draft.copyWith(
              preset: p.id, primary: p.primary, accent: p.accent)),
        ),
        _ColorField(
          label: tr('Couleur principale'),
          value: _draft.primary,
          onChanged: (v) =>
              _update(_draft.copyWith(primary: v, preset: 'custom')),
        ),
        _ColorField(
          label: tr("Couleur d'accent"),
          value: _draft.accent,
          onChanged: (v) =>
              _update(_draft.copyWith(accent: v, preset: 'custom')),
        ),
        Muted(tr("Mode d'affichage")),
        ChoiceRow<String>(
          options: {
            'system': tr('Automatique'),
            'light': tr('Clair'),
            'dark': tr('Sombre'),
          },
          value: _draft.mode,
          onChanged: (v) => _update(_draft.copyWith(mode: v)),
        ),
        const Divider(),
        Heading(tr('Partage social')),
        Muted(tr(
            'Ce que voient vos clients quand votre boutique, ou un de ses produits, est partagé sur WhatsApp, Facebook ou Messenger. Laissez vide pour utiliser votre nom, votre accroche et votre bannière.')),
        _field('seoTitle', tr('Titre social'),
            helper: tr('{0}/70 caractères', [_draft.seoTitle.length]), max: 70),
        _field('seoDescription', tr('Description sociale'),
            helper: tr('{0}/160 caractères', [_draft.seoDescription.length]),
            max: 160,
            lines: 3),
        _field('socialHandle', tr('Identifiant X / Twitter'),
            hint: 'Ex. morlon_store',
            helper: tr('Optionnel. Sans le @, il est ajouté automatiquement.'),
            max: 30),
        _picture(_Picture.og, tr('Image de partage'),
            tr('1200 × 630 px conseillé. 50 Mo maximum.'),
            empty:
                tr('Sans image, votre bannière ou votre logo sont utilisés.')),
      ];

  Widget _field(String name, String label,
          {required int max,
          String? hint,
          String? helper,
          String? problem,
          int lines = 1,
          TextInputType? keyboard}) =>
      LabeledField(
        label: label,
        hint: hint,
        helper: helper,
        error: problem,
        controller: _fields[name]!,
        enabled: !busy,
        maxLength: max,
        maxLines: lines,
        keyboard: keyboard,
        capitalization: name == 'socialHandle'
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        onChanged: (_) => _typed(),
      );

  Widget _picture(_Picture picture, String title, String hint,
      {required String empty}) {
    final url = _address(picture);
    final file = _staged[picture];
    final has = url != null || file != null;
    return SpaceStack(gap: 8, [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      Muted(tr('{0} JPEG, PNG, WebP ou AVIF.', [hint])),
      if (has)
        Align(
          alignment: Alignment.centerLeft,
          child: StorePicture(
            url: url,
            bytes: file?.bytes,
            width: picture == _Picture.logo ? 96 : 260,
            height: picture == _Picture.logo ? 96 : 104,
          ),
        )
      else
        Muted(empty),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
          onPressed: busy ? null : () => unawaited(_choose(picture)),
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
          label: Text(has ? tr('Remplacer') : tr('Choisir une image')),
        ),
        if (has)
          TextButton(
            onPressed: busy ? null : () => _remove(picture),
            child: Text(tr('Supprimer')),
          ),
      ]),
    ]);
  }
}

/// A picture of the shop: the file just chosen, else the saved one.
class StorePicture extends StatelessWidget {
  const StorePicture(
      {required this.url,
      required this.bytes,
      required this.width,
      required this.height,
      this.radius = 12,
      super.key});
  final String? url;
  final Uint8List? bytes;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final data = bytes;
    if (data == null) {
      return SpaceImage(url, width: width, height: height, radius: radius);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.memory(
        data,
        width: width,
        height: height,
        fit: BoxFit.cover,
        // Decoded small: a 50 MB picture must not fill the memory.
        cacheWidth: 800,
        // AVIF is accepted by the shop but not drawn by every system.
        errorBuilder: (_, __, ___) =>
            SpaceImage(null, width: width, height: height, radius: radius),
      ),
    );
  }
}

Color _parse(String hex) => Color(
    0xFF000000 | (int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0));

class _Presets extends StatelessWidget {
  const _Presets(
      {required this.presets,
      required this.selected,
      required this.onSelected});
  final List<ThemePreset> presets;
  final String selected;
  final ValueChanged<ThemePreset> onSelected;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final p in presets)
          if (p.id != 'custom')
            ChoiceChip(
              avatar: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [_parse(p.primary), _parse(p.accent)]),
                ),
                child: const SizedBox.square(dimension: 20),
              ),
              label: Text(trServer(p.label)),
              selected: p.id == selected,
              showCheckmark: false,
              labelStyle: TextStyle(
                color: p.id == selected
                    ? context.colors.onPrimary
                    : context.colors.text,
              ),
              onSelected: (_) => onSelected(p),
            ),
      ]);
}

class _ColorField extends StatelessWidget {
  const _ColorField(
      {required this.label, required this.value, required this.onChanged});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label)),
        Muted(value),
        const SizedBox(width: 8),
        IconButton(
          tooltip: tr('Changer : {0}', [label]),
          onPressed: () async {
            final picked = await showSpaceSheet<String>(context,
                title: label, builder: (_) => _ColorPicker(value));
            if (picked != null) onChanged(picked);
          },
          icon: CircleAvatar(radius: 15, backgroundColor: _parse(value)),
        ),
      ]);
}

/// Hue, saturation and brightness, or the code itself.
class _ColorPicker extends StatefulWidget {
  const _ColorPicker(this.initial);
  final String initial;

  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  late var _color = HSVColor.fromColor(_parse(widget.initial));
  late final _code = TextEditingController(text: widget.initial);

  static final _valid = RegExp(r'^#[0-9a-fA-F]{6}$');

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _slide(HSVColor color) => setState(() {
        _color = color;
        final rgb = color.toColor().toARGB32() & 0xFFFFFF;
        _code.text = '#${rgb.toRadixString(16).padLeft(6, '0')}';
      });

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 4, [
        Container(
          height: 56,
          decoration: BoxDecoration(
              color: _color.toColor(), borderRadius: BorderRadius.circular(12)),
        ),
        for (final (label, value, max, apply) in [
          (tr('Teinte'), _color.hue, 360.0, _color.withHue),
          (tr('Saturation'), _color.saturation, 1.0, _color.withSaturation),
          (tr('Luminosité'), _color.value, 1.0, _color.withValue),
        ]) ...[
          Muted(label),
          Slider(
            value: value.clamp(0, max),
            max: max,
            label: label,
            semanticFormatterCallback: (v) =>
                '$label ${(v / max * 100).round()} %',
            onChanged: (v) => _slide(apply(v)),
          ),
        ],
        LabeledField(
          label: tr('Code couleur'),
          controller: _code,
          maxLength: 7,
          action: TextInputAction.done,
          error: _valid.hasMatch(_code.text)
              ? null
              : tr('Six chiffres ou lettres de A à F après le #.'),
          onChanged: (v) => setState(() {
            if (_valid.hasMatch(v)) _color = HSVColor.fromColor(_parse(v));
          }),
        ),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: _valid.hasMatch(_code.text)
              ? () => Navigator.pop(context, _code.text.toLowerCase())
              : null,
          child: Text(tr('Choisir cette couleur')),
        ),
      ]);
}

// ── Preview, link, showcase ──────────────────────────────────────────────────

class _Preview extends ConsumerWidget {
  const _Preview({required this.draft, required this.pictures});
  final StoreDraft draft;
  final Map<_Picture, _Staged> pictures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = (ref.watch(showcaseProvider).value?.products.items ?? [])
        .where((p) => p.visible)
        .take(3)
        .toList();
    final dark = draft.mode == 'dark';
    final text = dark ? Colors.white : const Color(0xFF1A1420);
    final edge = dark ? const Color(0xFF2B303B) : context.colors.border;
    final name = [draft.storeName.trim(), draft.appName.trim()]
        .firstWhere((s) => s.isNotEmpty, orElse: () => tr('Votre boutique'));
    return Semantics(
      label: tr('Aperçu de votre boutique'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF15181F) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: edge),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: text),
          child: SpaceStack(gap: 12, [
            Row(children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _parse(draft.primary), width: 2),
                ),
                child: StorePicture(
                    url: draft.logoUrl ?? '/logo.png',
                    bytes: pictures[_Picture.logo]?.bytes,
                    width: 44,
                    height: 44,
                    radius: 44),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SpaceStack(gap: 0, [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900)),
                  if (draft.tagline.trim().isNotEmpty)
                    Text(draft.tagline.trim(),
                        style: const TextStyle(fontSize: 12)),
                ]),
              ),
              Icon(Icons.shopping_bag_outlined, color: text),
            ]),
            LayoutBuilder(
              builder: (_, box) => StorePicture(
                url:
                    draft.bannerUrl ?? '/assets/storefront-banner-default.webp',
                bytes: pictures[_Picture.banner]?.bytes,
                width: box.maxWidth,
                height: box.maxWidth / 2.5,
              ),
            ),
            for (final p in products)
              Row(children: [
                SpaceImage(p.ref.image, size: 40, radius: 8),
                const SizedBox(width: 10),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Text(p.ref.name),
                      Text(Fmt.ariary(p.storePrice),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _parse(draft.accent))),
                    ],
                  ),
                ),
              ]),
          ]),
        ),
      ),
    );
  }
}

class _ShopLink extends ConsumerWidget {
  const _ShopLink(this.store);
  final Storefront store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Programme switched off: the address answers « boutique indisponible ».
    final shareable =
        ref.watch(profileProvider).value?.account?.referralActive ?? false;
    return SpaceCard(
      title: tr('Lien boutique'),
      icon: Icons.link,
      child: SpaceStack(gap: 10, [
        LinkBox(store.url),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (shareable)
            FilledButton.icon(
              onPressed: () => unawaited(showShareSheet(
                  context, ShareContent.store(store.name, store.url))),
              icon: const Icon(Icons.share_outlined, size: 18),
              label: Text(tr('Partager')),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              if (!await openOutside(Uri.parse(store.url)) && context.mounted) {
                context.toast(tr("La boutique n'a pas pu s'ouvrir."));
              }
            },
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(tr('Voir ma boutique')),
          ),
        ]),
      ]),
    );
  }
}

class _Showcase extends StatelessWidget {
  const _Showcase();

  @override
  Widget build(BuildContext context) => SpaceCard(
        title: tr('Produits en vitrine'),
        icon: Icons.inventory_2_outlined,
        child: SpaceStack(gap: 12, [
          Loaded<ShopCatalog>(
            showcaseProvider,
            builder: (context, catalog) => SpaceStack(gap: 14, [
              if (!catalog.canCustomizePrices)
                Muted(tr(
                    "Prix verrouillés : enregistrez d'abord un nom et un thème dans « Personnaliser ».")),
              if (catalog.products.items.isEmpty)
                Muted(tr('Aucun produit disponible pour le moment.')),
              for (final p in catalog.products.items.take(4))
                Row(children: [
                  SpaceImage(p.ref.image),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SpaceStack(gap: 2, [
                      Text(p.ref.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Muted(p.visible
                          ? Fmt.ariary(p.storePrice)
                          : tr('{0} · Masqué', [Fmt.ariary(p.storePrice)])),
                    ]),
                  ),
                  VisibilitySwitch(p),
                ]),
            ]),
          ),
          OutlinedButton(
            onPressed: () => context.go('/space/products'),
            child: Text(tr('Gérer les produits et les prix')),
          ),
        ]),
      );
}

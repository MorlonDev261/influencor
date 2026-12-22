import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/file_export.dart';
import '../../data/reseller_config.dart';
import '../../domain/share_content.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

/// Brand pictograms (24 × 24), the ones of the website.
const _brandPaths = {
  ShareChannel.whatsapp:
      'M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 01-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 01-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 012.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0012.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 005.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 00-3.48-8.413Z',
  ShareChannel.facebook:
      'M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z',
  ShareChannel.messenger:
      'M12 0C5.373 0 0 4.974 0 11.111c0 3.497 1.745 6.616 4.472 8.652V24l4.086-2.242c1.09.301 2.246.464 3.442.464 6.627 0 12-4.975 12-11.111C24 4.974 18.627 0 12 0zm1.191 14.963l-3.055-3.26-5.963 3.26L10.732 8l3.13 3.26L19.752 8l-6.561 6.963z',
  ShareChannel.telegram:
      'M11.944 0A12 12 0 0 0 0 12a12 12 0 0 0 12 12 12 12 0 0 0 12-12A12 12 0 0 0 12 0a12 12 0 0 0-.056 0zm4.962 7.224c.1-.002.321.023.465.14a.506.506 0 0 1 .171.325c.016.093.036.306.02.472-.18 1.898-.962 6.502-1.36 8.627-.168.9-.499 1.201-.82 1.23-.696.065-1.225-.46-1.9-.902-1.056-.693-1.653-1.124-2.678-1.8-1.185-.78-.417-1.21.258-1.91.177-.184 3.247-2.977 3.307-3.23.007-.032.014-.15-.056-.212s-.174-.041-.249-.024c-.106.024-1.793 1.14-5.061 3.345-.48.33-.913.49-1.302.48-.428-.008-1.252-.241-1.865-.44-.752-.245-1.349-.374-1.297-.789.027-.216.325-.437.893-.663 3.498-1.524 5.83-2.529 6.998-3.014 3.332-1.386 4.025-1.627 4.476-1.635z',
  ShareChannel.x:
      'M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z',
};

/// Opens [uri] in its application; `false` when nothing can.
Future<bool> openOutside(Uri uri) async {
  // Some of these links come from the server.
  if (!ResellerConfig.externalSchemes.contains(uri.scheme)) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<void> showShareSheet(BuildContext context, ShareContent content) =>
    showSpaceSheet<void>(
      context,
      title: tr('Partager'),
      builder: (_) => _ShareSheet(content),
    );

class _ShareSheet extends StatefulWidget {
  const _ShareSheet(this.content);
  final ShareContent content;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  String? _problem;

  ShareContent get _c => widget.content;

  Future<void> _open(ShareChannel channel) async {
    final ok = await openOutside(channel.uriFor(_c));
    if (mounted) {
      setState(() => _problem = ok
          ? null
          : tr("{0} ne s'ouvre pas sur cet appareil. Copiez le lien.",
              [channel.shown]));
    }
  }

  Future<void> _more() async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(ShareParams(
        text: '${_c.text}\n${_c.url}',
        title: _c.title,
        subject: _c.title,
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (_) {
      if (mounted) {
        setState(() => _problem = tr('Partage impossible. Copiez le lien.'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SpaceStack(gap: 14, [
      Muted(_c.title),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final channel in ShareChannel.values)
            _Tile(
              label: channel.shown,
              color: Color(channel.color),
              icon: _icon(channel),
              onTap: () => unawaited(_open(channel)),
            ),
          _Tile(
            label: tr('Plus…'),
            color: const Color(0xFF7C3AED),
            icon: const Icon(Icons.share, color: Colors.white),
            onTap: () => unawaited(_more()),
          ),
        ],
      ),
      if (_problem != null) Notice(_problem!),
      Text(_c.linkLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
      LinkBox(_c.url),
      Muted(_c.note),
      if (_c.qrFileName != null) _QrCode(url: _c.url, fileName: _c.qrFileName!),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: c.soft, borderRadius: BorderRadius.circular(12)),
        child: BoldText(tr(
            "**Instagram, TikTok :** ces applications n'acceptent pas de lien pré-rempli. Copiez le lien, publiez {0}, puis collez le lien dans la légende ou votre bio.",
            [_c.socialHint])),
      ),
    ]);
  }

  static Widget _icon(ShareChannel channel) {
    final path = _brandPaths[channel];
    if (path == null) {
      return Icon(
          channel == ShareChannel.sms ? Icons.sms_outlined : Icons.mail_outline,
          color: Colors.white);
    }
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24"><path fill="#ffffff" d="$path"/></svg>',
      width: 24,
      height: 24,
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.label,
      required this.color,
      required this.icon,
      required this.onTap});
  final String label;
  final Color color;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 76),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(radius: 24, backgroundColor: color, child: icon),
                  const SizedBox(height: 6),
                  Text(label, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A link, whole and selectable, with its copy button.
class LinkBox extends StatelessWidget {
  const LinkBox(this.url, {super.key});
  final String url;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SpaceStack(gap: 8, [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.soft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.border),
        ),
        child: SelectableText(url, style: const TextStyle(fontSize: 13)),
      ),
      CopyButton(
          text: url, label: tr('Copier le lien'), copied: tr('Lien copié')),
    ]);
  }
}

class _QrCode extends StatelessWidget {
  const _QrCode({required this.url, required this.fileName});
  final String url;
  final String fileName;

  Future<void> _save(BuildContext context) async {
    final recorder = ui.PictureRecorder();
    const size = Size.square(1024);
    _QrPainter(url).paint(Canvas(recorder), size);
    final image = await recorder.endRecording().toImage(1024, 1024);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final outcome = data == null
        ? ExportOutcome.failed
        : await const FileExport()
            .export(data.buffer.asUint8List(), fileName, mimeType: 'image/png');
    if (outcome == ExportOutcome.failed && context.mounted) {
      context.toast(tr(
          "Enregistrement impossible. Faites une capture d'écran du QR code."));
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 14,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            image: true,
            label: tr('QR code du lien'),
            child: CustomPaint(
                size: const Size.square(128), painter: _QrPainter(url)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Muted(tr('À imprimer ou à afficher : il ouvre ce lien.')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => unawaited(_save(context)),
                icon: const Icon(Icons.download, size: 18),
                label: Text(tr('Enregistrer le QR code')),
              ),
            ],
          ),
        ],
      );
}

/// White margin included: without it a code on a coloured page is unreadable.
class _QrPainter extends CustomPainter {
  _QrPainter(this.url)
      : _image = QrImage(QrCode(payload: QrPayload.fromString(url)));
  final String url;
  final QrImage _image;

  static const _margin = 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cell = size.width / (_image.moduleCount + _margin * 2);
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < _image.moduleCount; y++) {
      for (var x = 0; x < _image.moduleCount; x++) {
        if (!_image.isDark(y, x)) continue;
        canvas.drawRect(
            Rect.fromLTRB((x + _margin) * cell, (y + _margin) * cell,
                (x + _margin + 1) * cell, (y + _margin + 1) * cell),
            dark);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.url != url;
}

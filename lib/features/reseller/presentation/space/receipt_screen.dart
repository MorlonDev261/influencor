import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../application/space_data.dart';
import '../../data/file_export.dart';
import '../../data/models/sales.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../domain/formats.dart';
import '../../l10n/space_text.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => SpaceBody(maxWidth: 440, blocks: [
        Loaded<WithdrawalReceipt>(
          receiptProvider(id),
          notFound: tr('Ce reçu est introuvable.'),
          builder: (context, receipt) => _Receipt(receipt),
        ),
      ]);
}

class _Receipt extends StatefulWidget {
  const _Receipt(this.receipt);
  final WithdrawalReceipt receipt;

  @override
  State<_Receipt> createState() => _ReceiptState();
}

class _ReceiptState extends State<_Receipt> {
  final _ticket = GlobalKey();
  var _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    var outcome = ExportOutcome.failed;
    try {
      final box =
          _ticket.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      outcome = await const FileExport().export(
          data!.buffer.asUint8List(), widget.receipt.fileName,
          mimeType: 'image/png',
          origin: box.localToGlobal(Offset.zero) & box.size);
    } catch (e) {
      debugPrint('Receipt image failed: ${e.runtimeType}');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome == ExportOutcome.failed) {
      context.toast(tr(
          "Impossible de préparer l'image du reçu. Faites une capture d'écran."));
    } else if (outcome == ExportOutcome.done && FileExport.savesToDisk) {
      context.toast(tr('Reçu enregistré.'));
    }
  }

  @override
  Widget build(BuildContext context) => SpaceStack([
        RepaintBoundary(
          key: _ticket,
          // A receipt is paper: light in both themes, so the shared picture is
          // always the same.
          child: Theme(
            data: spaceTheme(ThemeData.light()),
            child: _Ticket(widget.receipt),
          ),
        ),
        BusyButton(
          label: FileExport.savesToDisk
              ? tr("Enregistrer l'image")
              : tr('Partager ou enregistrer'),
          icon: FileExport.savesToDisk ? Icons.download : Icons.share_outlined,
          busy: _busy,
          onPressed: () => unawaited(_export()),
        ),
      ]);
}

/// Receipt values come ready-made: only the method and the dates change.
String _value(String value) => Fmt.serverDate(trServer(value));

class _Ticket extends StatelessWidget {
  const _Ticket(this.receipt);
  final WithdrawalReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, tone) = switch (receipt.state) {
      'PAID' => (Icons.check, Tone.success),
      'REJECTED' => (Icons.close, Tone.danger),
      _ => (Icons.schedule, Tone.warning),
    };
    return DefaultTextStyle.merge(
      style: TextStyle(color: c.text),
      child: ColoredBox(
        color: c.background,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: c.surface,
            shape: const _TicketShape(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
              child: SpaceStack(gap: 8, [
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Image.asset('assets/icon/logo.png',
                          width: 60,
                          height: 60,
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => const IconTile(
                              Icons.account_balance_wallet_outlined,
                              size: 60)),
                      Positioned(
                        right: -6,
                        bottom: -6,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: c.surface,
                          child: CircleAvatar(
                            radius: 11,
                            backgroundColor: c.tone(tone),
                            child: Icon(icon, size: 15, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(trServer(receipt.title),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w900)),
                Text(receipt.amount,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: c.primary)),
                if (receipt.local != null)
                  Muted(receipt.local!, align: TextAlign.center),
                Muted(trServer(receipt.text), align: TextAlign.center),
                const Divider(height: 20),
                for (final (i, (label, value)) in receipt.rows.indexed)
                  if (i == 0 && receipt.methodLogo != null)
                    Row(children: [
                      Expanded(child: InfoRow(trServer(label), _value(value))),
                      const SizedBox(width: 8),
                      SpaceImage(receipt.methodLogo, size: 28, radius: 6),
                    ])
                  else
                    InfoRow(trServer(label), _value(value)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paper edge: half-circles cut out at the top and at the bottom.
class _TicketShape extends ShapeBorder {
  const _TicketShape();

  static const _radius = 7.0;
  static const _step = 20.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final notches = Path();
    final count = (rect.width / _step).floor();
    final start = rect.left + (rect.width - (count - 1) * _step) / 2;
    for (var i = 0; i < count; i++) {
      for (final y in [rect.top, rect.bottom]) {
        notches.addOval(Rect.fromCircle(
            center: Offset(start + i * _step, y), radius: _radius));
      }
    }
    return Path.combine(
        PathOperation.difference, Path()..addRect(rect), notches);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

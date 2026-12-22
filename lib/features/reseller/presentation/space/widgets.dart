import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/constants/app_constants.dart';
import '../../application/session.dart';
import '../../application/space_data.dart';
import '../../domain/formats.dart';
import 'space_theme.dart';
import '../../l10n/space_text.dart';

extension SpaceContext on BuildContext {
  SpaceColors get colors => SpaceColors.of(this);

  bool get isWide =>
      MediaQuery.sizeOf(this).width >= AppConstants.desktopBreakpoint;

  void toast(String message) => ScaffoldMessenger.of(this)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// ── Page ─────────────────────────────────────────────────────────────────────

/// Scrollable body shared by every page: title, pull-to-refresh, content
/// centred on large screens.
class SpaceBody extends ConsumerWidget {
  const SpaceBody({
    this.title,
    this.subtitle,
    this.actions = const [],
    this.blocks = const [],
    this.slivers = const [],
    this.maxWidth = 1100,
    this.refreshable = true,
    super.key,
  });

  final String? title;
  final String? subtitle;
  final List<Widget> actions;

  /// Blocks stacked with a regular gap.
  final List<Widget> blocks;

  /// Long lists, after [blocks].
  final List<Widget> slivers;
  final double maxWidth;
  final bool refreshable;

  static const gap = 16.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stacked = [
      if (title != null)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title!,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900)),
                ),
                if (subtitle != null) Muted(subtitle!),
              ],
            ),
            if (actions.isNotEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
      ...blocks,
    ];
    return LayoutBuilder(builder: (context, box) {
      final side = math.max(gap, (box.maxWidth - maxWidth) / 2);
      final view = CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, gap, side, 0),
            sliver: SliverList.separated(
              itemCount: stacked.length,
              itemBuilder: (_, i) => stacked[i],
              separatorBuilder: (_, __) => const SizedBox(height: gap),
            ),
          ),
          for (final sliver in slivers)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, gap, side, 0),
              sliver: sliver,
            ),
          const SliverToBoxAdapter(child: SizedBox(height: gap * 2)),
        ],
      );
      if (!refreshable) return view;
      return RefreshIndicator(
        onRefresh: () async {
          ref.read(spaceRevisionProvider.notifier).refresh();
          // The data reloads behind the page: nothing on screen disappears.
          await Future<void>.delayed(const Duration(milliseconds: 600));
        },
        child: view,
      );
    });
  }
}

/// Blocks stacked with the gap of the pages.
class SpaceStack extends StatelessWidget {
  const SpaceStack(this.children, {this.gap = SpaceBody.gap, super.key});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in children.indexed) ...[
            if (i > 0) SizedBox(height: gap),
            w,
          ],
        ],
      );
}

/// Two columns on a large screen, one below the other otherwise.
class SpaceColumns extends StatelessWidget {
  const SpaceColumns({required this.left, required this.right, super.key});

  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => box.maxWidth < 760
            ? SpaceStack([...left, ...right])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: SpaceStack(left)),
                  const SizedBox(width: SpaceBody.gap),
                  Expanded(flex: 6, child: SpaceStack(right)),
                ],
              ),
      );
}

class SpaceCard extends StatelessWidget {
  const SpaceCard({
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: title == null
              ? child
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 20, color: c.primary),
                          const SizedBox(width: 8),
                        ],
                        Expanded(child: Heading(title!)),
                        if (trailing != null) trailing!,
                      ],
                    ),
                    const SizedBox(height: 10),
                    child,
                  ],
                ),
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class Muted extends StatelessWidget {
  const Muted(this.text, {this.align, this.size = 13, super.key});
  final String text;
  final TextAlign? align;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: align,
      style:
          TextStyle(fontSize: size, height: 1.4, color: context.colors.muted));
}

/// Muted text with `**bold**` passages.
class BoldText extends StatelessWidget {
  const BoldText(this.text, {this.align, super.key});
  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text.rich(
      TextSpan(children: [
        for (final (i, part) in text.split('**').indexed)
          TextSpan(
            text: part,
            style: i.isOdd
                ? TextStyle(fontWeight: FontWeight.w800, color: c.text)
                : null,
          ),
      ]),
      textAlign: align,
      style: TextStyle(height: 1.45, color: c.muted),
    );
  }
}

// ── Small pieces ─────────────────────────────────────────────────────────────

class Pill extends StatelessWidget {
  const Pill(this.label, {this.tone = Tone.muted, this.icon, super.key});

  factory Pill.order(String status) => Pill(
        Labels.order[status] ?? status,
        tone: switch (status) {
          'PAID' || 'DELIVERED' => Tone.success,
          'PROCESSING' || 'SHIPPED' => Tone.accent,
          'PENDING' => Tone.warning,
          'CANCELLED' => Tone.danger,
          _ => Tone.muted,
        },
      );

  factory Pill.commission(String status) => Pill(
        Labels.commission[status] ?? status,
        tone: switch (status) {
          'VALIDATED' || 'PAID' => Tone.success,
          'CANCELLED' => Tone.danger,
          _ => Tone.warning,
        },
      );

  factory Pill.withdrawal(String status) => Pill(
        Labels.withdrawal[status] ?? status,
        tone: switch (status) {
          'COMPLETED' => Tone.success,
          'APPROVED' => Tone.accent,
          'REJECTED' => Tone.danger,
          'CANCELLED' => Tone.muted,
          _ => Tone.warning,
        },
      );

  factory Pill.payment(String status) => Pill(
        Labels.payment[status] ?? status,
        tone: switch (status) {
          'COMPLETED' => Tone.success,
          'FAILED' => Tone.danger,
          'PENDING' => Tone.warning,
          _ => Tone.muted,
        },
      );

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(label,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {this.tone = Tone.accent, this.size = 42, super.key});
  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.tone(tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Coloured box with a message (error, warning, success).
class Notice extends StatelessWidget {
  const Notice(this.text, {this.tone = Tone.danger, this.icon, super.key});
  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.tone(tone);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
                icon ??
                    switch (tone) {
                      Tone.success => Icons.check_circle_outline,
                      Tone.danger => Icons.error_outline,
                      _ => Icons.info_outline,
                    },
                size: 18,
                color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      color: color, height: 1.4, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class Kpi {
  const Kpi(this.label, this.value, {this.hint, this.highlight = false});
  final String label;
  final String value;
  final String? hint;
  final bool highlight;
}

/// Figures side by side; one per line when the text is enlarged.
class KpiGrid extends StatelessWidget {
  const KpiGrid(this.items, {super.key});
  final List<Kpi> items;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(builder: (context, box) {
      final columns = (box.maxWidth / (140 * scale)).floor().clamp(1, 4);
      final width = (box.maxWidth - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final k in items)
            Container(
              width: width.floorToDouble(),
              constraints: const BoxConstraints(minHeight: 84),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: k.highlight ? c.soft : c.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: k.highlight ? c.primary : c.border),
              ),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Muted(k.label, size: 12),
                    const SizedBox(height: 4),
                    Text(k.value,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: k.highlight ? c.primary : c.text)),
                    if (k.hint != null) ...[
                      const SizedBox(height: 4),
                      Muted(k.hint!, size: 11),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// `label … value`, the value going under the label when there is no room.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value,
      {this.strong = false, this.tone, super.key});
  final String label;
  final String value;
  final bool strong;
  final Tone? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(label,
                style: TextStyle(
                    color: strong ? c.text : c.muted,
                    fontWeight: strong ? FontWeight.w800 : null)),
            Text(value,
                style: TextStyle(
                    fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
                    color: tone != null
                        ? c.tone(tone!)
                        : strong
                            ? c.primary
                            : c.text)),
          ],
        ),
      ),
    );
  }
}

/// Picture served by the site, resized. A missing one shows a neutral tile.
class SpaceImage extends ConsumerWidget {
  const SpaceImage(this.source,
      {this.size = 52,
      this.width,
      this.height,
      this.radius = 12,
      this.fit = BoxFit.cover,
      super.key});

  final String? source;
  final double size;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  /// What the site answers for a product without a picture.
  static const _noPicture = '/default-product.svg';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final w = width ?? size;
    final h = height ?? size;
    final empty = ColoredBox(
      color: c.soft,
      child: Center(
        child: Icon(Icons.image_outlined,
            color: c.muted, size: math.min(28, math.min(w, h) * 0.5)),
      ),
    );
    final src = source;
    Widget image = empty;
    if (src != null && src.isNotEmpty && src != _noPicture) {
      final shown = w.isFinite ? w : MediaQuery.sizeOf(context).width;
      final pixels = shown * MediaQuery.devicePixelRatioOf(context);
      final url = ref.read(resellerApiProvider).imageUrl(src, pixels.ceil());
      image = url.path.toLowerCase().endsWith('.svg')
          ? SvgPicture.network('$url',
              fit: fit,
              placeholderBuilder: (_) => empty,
              errorBuilder: (_, __, ___) => empty)
          : Image.network('$url',
              fit: fit,
              frameBuilder: (_, child, frame, sync) =>
                  sync || frame != null ? child : empty,
              errorBuilder: (_, __, ___) => empty);
    }
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(width: w, height: h, child: image),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({this.name, this.image, this.size = 44, super.key});
  final String? name;
  final String? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (image != null) return SpaceImage(image, size: size, radius: size);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: c.soft,
        child: name == null
            ? Icon(Icons.person_outline, color: c.primary)
            : Text(name!.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    color: c.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: size * 0.4)),
      ),
    );
  }
}

// ── Buttons ──────────────────────────────────────────────────────────────────

/// Filled button that shows a spinner and refuses a second tap while busy.
class BusyButton extends StatelessWidget {
  const BusyButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.danger = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton.icon(
      style: danger
          ? FilledButton.styleFrom(
              backgroundColor: c.danger, foregroundColor: c.surface)
          : null,
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
          : icon == null
              ? null
              : Icon(icon, size: 18),
      label: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// Copies [text] and says so on the button itself.
class CopyButton extends StatefulWidget {
  const CopyButton({required this.text, this.label, this.copied, super.key});
  final String text;
  final String? label;
  final String? copied;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _timer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _timer = null);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _timer != null;
    return Semantics(
      liveRegion: done,
      child: OutlinedButton.icon(
        onPressed: _copy,
        icon: Icon(done ? Icons.check : Icons.copy, size: 18),
        label: Text(
            done ? widget.copied ?? tr('Copié') : widget.label ?? tr('Copier')),
      ),
    );
  }
}

/// Filters, one selected.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [
          for (final e in options.entries)
            ChoiceChip(
              label: Text(e.value),
              selected: e.key == value,
              showCheckmark: false,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: e.key == value
                    ? context.colors.onPrimary
                    : context.colors.text,
              ),
              onSelected: (_) => onChanged(e.key),
            ),
        ],
      );
}

/// Search box that waits for a pause in the typing before asking the server.
class SearchField extends StatefulWidget {
  const SearchField({required this.hint, required this.onChanged, super.key});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _text = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 350),
        () => widget.onChanged(value.trim()));
  }

  void _now(String value) {
    _timer?.cancel();
    widget.onChanged(value.trim());
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _text,
        maxLength: 60,
        textInputAction: TextInputAction.search,
        onChanged: _changed,
        onSubmitted: _now,
        decoration: InputDecoration(
          hintText: widget.hint,
          counterText: '',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _text.text.isEmpty
              ? null
              : IconButton(
                  tooltip: tr('Effacer la recherche'),
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _text.clear();
                    setState(() {});
                    _now('');
                  },
                ),
        ),
      );
}

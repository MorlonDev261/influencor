import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/formats.dart';
import 'space_theme.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

/// Round graduations from zero to at least [max] (same rule as the website).
List<double> niceTicks(double max, {bool integer = false}) {
  if (max <= 0) return const [0, 1];
  final rough = max / 4;
  final power = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final step = [1.0, 2.0, 2.5, 5.0, 10.0].map((n) => n * power).firstWhere(
      (n) => n >= rough && (!integer || n == n.truncateToDouble()),
      orElse: () => 10 * power);
  final count = (max / step).ceil();
  return [for (var i = 0; i <= count; i++) i * step];
}

class TrendSeries {
  const TrendSeries(this.label, this.color, this.values);
  final String label;
  final Color color;
  final List<double> values;
}

/// « 7 / 30 / 90 derniers jours ».
class TrendPeriod extends StatelessWidget {
  const TrendPeriod({required this.value, required this.onChanged, super.key});
  final int value;
  final ValueChanged<int> onChanged;

  static const periods = [7, 30, 90];

  @override
  Widget build(BuildContext context) => DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          borderRadius: BorderRadius.circular(12),
          style: TextStyle(
              color: context.colors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700),
          dropdownColor: context.colors.surface,
          items: [
            for (final days in periods)
              DropdownMenuItem(
                  value: days, child: Text(tr('{0} jours', [days]))),
          ],
          onChanged: (days) => onChanged(days ?? value),
        ),
      );
}

/// Curve of daily values. Touch or drag to read a day.
class TrendChart extends StatefulWidget {
  const TrendChart({
    required this.dates,
    required this.series,
    required this.summary,
    required this.emptyText,
    required this.details,
    this.integer = false,
    super.key,
  });

  final List<DateTime> dates;
  final List<TrendSeries> series;

  /// Said by screen readers instead of the drawing.
  final String summary;
  final String emptyText;

  /// Lines shown for the chosen day.
  final List<(String, String)> Function(int index) details;
  final bool integer;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  static const _height = 220.0;
  int? _picked;

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (old.dates.length != widget.dates.length) _picked = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final peak = widget.series
        .expand((s) => s.values)
        .fold<double>(0, (a, b) => math.max(a, b));
    if (peak <= 0 || widget.dates.length < 2) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Muted(widget.emptyText, align: TextAlign.center),
      );
    }
    final last = widget.dates.length - 1;
    final picked = _picked?.clamp(0, last);
    final ticks = niceTicks(peak, integer: widget.integer);

    void step(int by) =>
        setState(() => _picked = ((picked ?? last) + by).clamp(0, last));

    String read(int i) => [
          Fmt.dayMonth(widget.dates[i]),
          for (final (label, value) in widget.details(i)) '$label $value',
        ].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, box) {
          final painter = _TrendPainter(
            dates: widget.dates,
            series: widget.series,
            ticks: ticks,
            picked: picked,
            colors: c,
          );
          void pick(Offset at) =>
              setState(() => _picked = painter.indexAt(at.dx, box.maxWidth));
          return Semantics(
            label: tr('{0}, du {1} au {2}', [
              widget.summary,
              Fmt.dayMonth(widget.dates.first),
              Fmt.dayMonth(widget.dates.last)
            ]),
            value: read(picked ?? last),
            increasedValue: read(math.min(last, (picked ?? last) + 1)),
            decreasedValue: read(math.max(0, (picked ?? last) - 1)),
            onIncrease: () => step(1),
            onDecrease: () => step(-1),
            child: MouseRegion(
              onHover: (e) => pick(e.localPosition),
              onExit: (_) => setState(() => _picked = null),
              child: GestureDetector(
                onTapDown: (d) => pick(d.localPosition),
                onHorizontalDragUpdate: (d) => pick(d.localPosition),
                child: CustomPaint(
                    size: Size(box.maxWidth, _height), painter: painter),
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: ConstrainedBox(
            // Its height is always kept: the page does not jump while reading.
            constraints: const BoxConstraints(minHeight: 22),
            child: picked == null
                ? Muted(tr('Touchez la courbe pour lire un jour.'), size: 12)
                : Wrap(
                    spacing: 12,
                    children: [
                      Text(Fmt.dayMonth(widget.dates[picked]),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w800)),
                      for (final (label, value) in widget.details(picked))
                        Text('$label : $value',
                            style: const TextStyle(fontSize: 13)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.dates,
    required this.series,
    required this.ticks,
    required this.picked,
    required this.colors,
  });

  final List<DateTime> dates;
  final List<TrendSeries> series;
  final List<double> ticks;
  final int? picked;
  final SpaceColors colors;

  static const _top = 10.0;
  static const _bottom = 26.0;
  static const _right = 12.0;

  /// Space for the longest graduation.
  double get _left => math.max(28, Fmt.number(ticks.last).length * 6.2 + 12);

  int indexAt(double dx, double width) {
    final ratio = (dx - _left) / math.max(1, width - _left - _right);
    return (ratio * (dates.length - 1)).round().clamp(0, dates.length - 1);
  }

  void _text(Canvas canvas, String text, Offset at, {TextAlign? align}) {
    final painter = TextPainter(
      text: TextSpan(
          text: text, style: TextStyle(fontSize: 11, color: colors.muted)),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.right => at.dx - painter.width,
      TextAlign.center => at.dx - painter.width / 2,
      _ => at.dx,
    };
    painter.paint(canvas, Offset(dx, at.dy - painter.height / 2));
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final left = _left;
    final last = dates.length - 1;
    final width = size.width - left - _right;
    final height = size.height - _top - _bottom;
    double x(int i) => left + i / last * width;
    double y(double v) => _top + height - v / ticks.last * height;

    final grid = Paint()..color = colors.border;
    for (final tick in ticks) {
      canvas.drawLine(
          Offset(left, y(tick)), Offset(size.width - _right, y(tick)), grid);
      _text(canvas, Fmt.number(tick), Offset(left - 8, y(tick)),
          align: TextAlign.right);
    }
    final count = math.min(dates.length, width < 340 ? 4 : 6);
    for (final i in {
      for (var n = 0; n < count; n++) (n / (count - 1) * last).round(),
    }) {
      _text(canvas, Fmt.dayMonth(dates[i]),
          Offset(i == last ? size.width : x(i), size.height - 8),
          align: i == last
              ? TextAlign.right
              : i == 0
                  ? TextAlign.left
                  : TextAlign.center);
    }

    for (final (n, s) in series.indexed) {
      final line = Path()..moveTo(x(0), y(s.values[0]));
      for (var i = 1; i <= last; i++) {
        line.lineTo(x(i), y(s.values[i]));
      }
      if (n == 0) {
        final area = Path.from(line)
          ..lineTo(x(last), y(0))
          ..lineTo(x(0), y(0))
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                s.color.withValues(alpha: series.length > 1 ? 0.22 : 0.4),
                s.color.withValues(alpha: 0.04),
              ],
            ).createShader(Rect.fromLTWH(left, _top, width, height)),
        );
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    final i = picked;
    if (i == null) return;
    canvas.drawLine(
        Offset(x(i), _top), Offset(x(i), y(0)), Paint()..color = colors.muted);
    for (final s in series) {
      final at = Offset(x(i), y(s.values[i]));
      canvas
        ..drawCircle(at, 6, Paint()..color = colors.surface)
        ..drawCircle(at, 4.5, Paint()..color = s.color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.picked != picked || old.series != series || old.colors != colors;
}

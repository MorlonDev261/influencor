import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/settings_service.dart';
import '../../application/space_data.dart';
import '../../data/models/program.dart';
import '../../data/reseller_config.dart';
import '../../domain/space_links.dart';
import '../space/share_sheet.dart';
import '../space/space_theme.dart';
import '../space/states.dart';
import '../space/widgets.dart';
import 'auth_frame.dart';
import '../../l10n/space_text.dart';

/// « Aide et règles » and « Conditions », readable without an account.
class ProgramScreen extends StatefulWidget {
  const ProgramScreen(
      {required this.name, required this.title, this.language, super.key});

  /// `about` or `terms`.
  final String name;
  final String title;

  /// Language of the terms asked for by a link, until the reader picks another.
  final String? language;

  @override
  State<ProgramScreen> createState() => _ProgramScreenState();
}

class _ProgramScreenState extends State<ProgramScreen> {
  final _openedIn = SpaceText.code;

  String get _document {
    if (widget.name != 'terms') return widget.name;
    final asked = widget.language;
    final followLink =
        supportedLanguageCodes.contains(asked) && SpaceText.code == _openedIn;
    return 'terms/${followLink ? asked : SpaceText.code}';
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        title: tr(widget.title),
        maxWidth: 760,
        children: [
          Loaded<ProgramDocument>(
            programProvider(_document),
            skeleton: const Skeleton(rows: 4, height: 120),
            builder: (context, document) => SelectionArea(
              child: SpaceStack([
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '${trServer(document.title)} '),
                    TextSpan(
                        text: trServer(document.accent),
                        style: TextStyle(color: context.colors.primary)),
                  ]),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w900),
                ),
                Muted(trServer(document.intro), size: 15),
                if (document.notice case final notice?) Notice(notice),
                for (final s in document.sections)
                  SpaceCard(
                    title: trServer(s.title),
                    icon: _icon(s.icon),
                    child: SpaceStack(
                        gap: 12, [for (final b in s.blocks) _Block(b)]),
                  ),
              ]),
            ),
          ),
          if (widget.name == 'about') const SupportLink(),
        ],
      );
}

/// Help page: the other document is one tap away.
class SupportLink extends StatelessWidget {
  const SupportLink({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: () => unawaited(context.push('/pro/terms')),
        child: Text(tr('Conditions du programme')),
      );
}

IconData _icon(String name) => switch (name) {
      'arrow' => Icons.arrow_forward,
      'badge' => Icons.verified_outlined,
      'ban' => Icons.block,
      'check' => Icons.check_circle_outline,
      'clipboard' => Icons.assignment_outlined,
      'coins' => Icons.monetization_on_outlined,
      'cross' => Icons.cancel_outlined,
      'lock' => Icons.lock_outline,
      'share' => Icons.share_outlined,
      'shield' => Icons.shield_outlined,
      'store' => Icons.storefront_outlined,
      'user' => Icons.how_to_reg_outlined,
      _ => Icons.info_outline,
    };

class _Block extends StatelessWidget {
  const _Block(this.block);
  final ProgramBlock block;

  @override
  Widget build(BuildContext context) => switch (block) {
        TextBlock(:final text, :final tone) => _text(context, text, tone),
        ListBlock(:final items) => _list(items),
        CardsBlock(:final cards) => SpaceStack(gap: 10, [
            for (final card in cards)
              _Box(
                tone: card.accent ? Tone.accent : Tone.muted,
                child: SpaceStack(gap: 8, [
                  Row(children: [
                    Icon(_icon(card.icon),
                        size: 20, color: context.colors.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Heading(trServer(card.title))),
                  ]),
                  _list(card.items),
                ]),
              ),
          ]),
        StepsBlock(:final steps) => SpaceStack(gap: 8, [
            for (final step in steps)
              Row(children: [
                Icon(
                    switch (step.state) {
                      'done' => Icons.check_circle,
                      'locked' => Icons.lock_outline,
                      _ => Icons.radio_button_unchecked,
                    },
                    size: 20,
                    color: context.colors.tone(switch (step.state) {
                      'done' => Tone.success,
                      'locked' => Tone.warning,
                      _ => Tone.accent,
                    })),
                const SizedBox(width: 10),
                Expanded(child: Text(trServer(step.label))),
              ]),
          ]),
        RowsBlock(:final title, :final rows, :final note) => _Box(
            tone: Tone.accent,
            child: SpaceStack(gap: 2, [
              if (title != null) Heading(trServer(title)),
              for (final r in rows)
                InfoRow(trServer(r.label), r.value, strong: r.strong),
              if (note != null) Muted(trServer(note)),
            ]),
          ),
        // A table does not fit a phone: one card per line, the column names
        // repeated next to each value.
        TableBlock(:final head, :final rows) => SpaceStack(gap: 10, [
            for (final row in rows)
              if (row.isNotEmpty)
                _Box(
                  tone: Tone.muted,
                  child: SpaceStack(gap: 0, [
                    Text(trServer(row.first),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    for (var i = 1; i < row.length; i++)
                      InfoRow(i < head.length ? trServer(head[i]) : '',
                          trServer(row[i])),
                  ]),
                ),
          ]),
      };

  static Widget _text(BuildContext context, String text, String? tone) =>
      switch (tone) {
        'warning' =>
          _Box(tone: Tone.warning, child: ProgramText(trServer(text))),
        'box' => _Box(tone: Tone.accent, child: ProgramText(trServer(text))),
        'note' || 'flow' => ProgramText(trServer(text), small: true),
        _ => ProgramText(trServer(text)),
      };

  static Widget _list(List<String> items) => SpaceStack(gap: 6, [
        for (final item in items)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('•  '),
            Expanded(child: ProgramText(trServer(item))),
          ]),
      ]);
}

class _Box extends StatelessWidget {
  const _Box({required this.tone, required this.child});
  final Tone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.tone(tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }
}

/// Text with the light markup of the programme; its links open in the app when
/// the page exists here.
class ProgramText extends StatefulWidget {
  const ProgramText(this.source, {this.small = false, super.key});
  final String source;
  final bool small;

  @override
  State<ProgramText> createState() => _ProgramTextState();
}

class _ProgramTextState extends State<ProgramText> {
  late List<InlinePart> _parts;
  final _taps = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(ProgramText old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) _parse();
  }

  void _parse() {
    _clear();
    _parts = parseInline(widget.source);
    for (final part in _parts) {
      if (part.kind == InlineKind.link) {
        _taps.add(TapGestureRecognizer()..onTap = () => _open(part.href!));
      }
    }
  }

  void _clear() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  void _open(String href) {
    final uri = ResellerConfig.homeUri.resolve(href);
    final route = spaceRouteFor(uri);
    if (route == null) {
      unawaited(openOutside(uri));
    } else if (route.startsWith('/pro')) {
      unawaited(context.push(route));
    } else {
      context.go(route);
    }
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    var link = 0;
    return Text.rich(
      TextSpan(children: [
        for (final part in _parts)
          TextSpan(
            text: part.text,
            recognizer: part.kind == InlineKind.link ? _taps[link++] : null,
            style: switch (part.kind) {
              InlineKind.text => null,
              InlineKind.bold => const TextStyle(fontWeight: FontWeight.w800),
              InlineKind.italic => const TextStyle(fontStyle: FontStyle.italic),
              InlineKind.code =>
                TextStyle(fontWeight: FontWeight.w700, backgroundColor: c.soft),
              InlineKind.link => TextStyle(
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline),
            },
          ),
      ]),
      style: TextStyle(
          height: 1.5,
          fontSize: widget.small ? 12.5 : null,
          color: widget.small ? c.muted : null),
    );
  }
}

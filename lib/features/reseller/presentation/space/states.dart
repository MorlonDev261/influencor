import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/session.dart';
import '../../application/space_data.dart';
import '../../data/api/reseller_api.dart';
import '../../data/models/sales.dart';
import 'space_theme.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

// ── Loading, empty, error ────────────────────────────────────────────────────

class StatePanel extends StatelessWidget {
  const StatePanel({
    required this.icon,
    required this.title,
    this.message,
    this.tone = Tone.accent,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Tone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SpaceCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            IconTile(icon, tone: tone, size: 52),
            const SizedBox(height: 14, width: double.infinity),
            Semantics(
              header: true,
              child: Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              BoldText(message!, align: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      );
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel(this.error, {this.onRetry, this.notFound, super.key});
  final Object error;
  final VoidCallback? onRetry;

  /// Said instead of the server's words when the page does not exist.
  final String? notFound;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final api = e is ApiException ? e : null;
    if (api == null) debugPrint('Reseller space: $e');
    return StatePanel(
      icon: api?.isOffline ?? false ? Icons.wifi_off : Icons.error_outline,
      tone: Tone.danger,
      title: tr('Chargement impossible'),
      message: (api?.isNotFound ?? false ? notFound : null) ??
          (api == null ? null : trServer(api.message)) ??
          tr('Une erreur est survenue lors du chargement.'),
      action: onRetry == null
          ? null
          : FilledButton(onPressed: onRetry, child: Text(tr('Réessayer'))),
    );
  }
}

class Skeleton extends StatelessWidget {
  const Skeleton({this.height = 84, this.rows = 1, super.key});
  final double height;
  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
        label: tr('Chargement'),
        child: SpaceStack(gap: 12, [
          for (var i = 0; i < rows; i++)
            Container(
              height: height,
              decoration: BoxDecoration(
                color: context.colors.soft,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
        ]),
      );
}

/// Shows a resource: skeleton, error with « Réessayer », or its content. While
/// it is read again, the last known content stays on screen.
class Loaded<T> extends ConsumerWidget {
  const Loaded(this.provider,
      {required this.builder,
      this.skeleton = const Skeleton(rows: 3),
      this.notFound,
      super.key});

  final FutureProvider<T> provider;
  final Widget Function(BuildContext context, T data) builder;
  final Widget skeleton;
  final String? notFound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(provider);
    if (value.hasValue) return builder(context, value.requireValue);
    if (value.hasError && !value.isLoading) {
      return ErrorPanel(value.error!,
          notFound: notFound, onRetry: () => ref.invalidate(provider));
    }
    return skeleton;
  }
}

/// List read page by page: the next page loads when the end comes near.
class PagedSliver<T> extends ConsumerStatefulWidget {
  const PagedSliver({
    required this.load,
    required this.itemBuilder,
    required this.empty,
    super.key,
  });

  /// A change of filter must come with a new [key].
  final Future<Paged<T>> Function(ResellerApi api, int page) load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget empty;

  @override
  ConsumerState<PagedSliver<T>> createState() => _PagedSliverState<T>();
}

class _PagedSliverState<T> extends ConsumerState<PagedSliver<T>> {
  final _items = <T>[];
  int _page = 0;
  int _totalPages = 1;
  Object? _error;
  bool _busy = false;

  /// Only the latest request counts: an older one that comes back late would
  /// otherwise bring back outdated rows.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load(1));
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    _busy = true;
    _error = null;
    try {
      final result = await widget.load(ref.read(resellerApiProvider), page);
      if (!mounted || request != _request) return;
      setState(() {
        if (page == 1) _items.clear();
        _items.addAll(result.items);
        _page = page;
        _totalPages = result.totalPages;
        _busy = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e;
        _busy = false;
      });
    }
  }

  /// The data changed on the server: the pages already shown are read again and
  /// replaced together, so the list keeps its position. Without network, what
  /// is on screen stays.
  Future<void> _refresh() async {
    if (_page == 0) return _load(1);
    final request = ++_request;
    _busy = true;
    try {
      final api = ref.read(resellerApiProvider);
      final pages = await Future.wait(
          [for (var p = 1; p <= _page; p++) widget.load(api, p)]);
      if (!mounted || request != _request) return;
      setState(() {
        _items
          ..clear()
          ..addAll(pages.expand((p) => p.items));
        _totalPages = pages.last.totalPages;
        _page = min(_page, max(1, _totalPages));
        _error = null;
        _busy = false;
      });
    } catch (_) {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  void _retry(int page) => setState(() => unawaited(_load(page)));

  @override
  Widget build(BuildContext context) {
    ref.listen(spaceRevisionProvider, (_, __) => unawaited(_refresh()));
    if (_page == 0) {
      return SliverToBoxAdapter(
        child: _error == null
            ? const Skeleton(rows: 4)
            : ErrorPanel(_error!, onRetry: () => _retry(1)),
      );
    }
    if (_items.isEmpty) return SliverToBoxAdapter(child: widget.empty);
    final more = _page < _totalPages;
    return SliverList.builder(
      itemCount: _items.length + (more ? 1 : 0),
      itemBuilder: (context, i) => i < _items.length
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: widget.itemBuilder(context, _items[i]),
            )
          : _footer(),
    );
  }

  Widget _footer() {
    if (_error != null) {
      return Center(
        child: OutlinedButton(
          onPressed: () => _retry(_page + 1),
          child: Text(tr('Suite non chargée. Réessayer')),
        ),
      );
    }
    // Built only when the end of the list comes into view.
    if (!_busy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_busy && _error == null) unawaited(_load(_page + 1));
      });
    }
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

// ── Sheets and forms ─────────────────────────────────────────────────────────

/// Bottom sheet on a phone, dialog on a large screen.
Future<T?> showSpaceSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  final wide = context.isWide;
  // The button that opens the sheet may carry its own colours (white on the
  // balance card): they must not leak into the sheet.
  final theme = spaceTheme(Theme.of(context));
  Widget content(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, wide ? 20 : 0, 20, 20),
        child: SpaceStack(gap: 8, [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ),
              IconButton(
                tooltip: tr('Fermer'),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          builder(context),
        ]),
      );
  if (wide) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: context.colors.surface,
        constraints: const BoxConstraints(maxWidth: 520),
        child: Theme(data: theme, child: Builder(builder: content)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
          top: false,
          child: Theme(data: theme, child: Builder(builder: content))),
    ),
  );
}

/// One action at a time, with its error ready to show.
mixin Submitting<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  bool busy = false;
  String? error;

  /// Last refusal of the server, to react to its code.
  ApiException? refusal;

  Future<bool> submit(Future<void> Function(ResellerApi api) action) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
      refusal = null;
    });
    try {
      await action(ref.read(resellerApiProvider));
      return true;
    } on ApiException catch (e) {
      refusal = e;
      error = trServer(e.message);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void refuse(String message) => setState(() => error = message);

  /// After a change: every page reads its data again.
  void refreshSpace() => ref.read(spaceRevisionProvider.notifier).refresh();
}

class LabeledField extends StatelessWidget {
  const LabeledField({
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.error,
    this.keyboard,
    this.autofill,
    this.maxLength,
    this.maxLines = 1,
    this.obscure = false,
    this.suffix,
    this.action = TextInputAction.next,
    this.capitalization = TextCapitalization.none,
    this.formatters,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? error;
  final TextInputType? keyboard;
  final List<String>? autofill;
  final int? maxLength;
  final int maxLines;
  final bool obscure;
  final Widget? suffix;
  final TextInputAction action;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? formatters;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Padding(
        // Room for the floating label of the outlined field.
        padding: const EdgeInsets.only(top: 6),
        child: TextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
          autofillHints: enabled ? autofill : null,
          autocorrect: !obscure && maxLines > 1,
          enableSuggestions: !obscure,
          obscureText: obscure,
          maxLength: maxLength,
          maxLines: maxLines,
          textInputAction: maxLines > 1 ? TextInputAction.newline : action,
          textCapitalization: capitalization,
          inputFormatters: formatters,
          onChanged: onChanged,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            helperText: helper,
            errorText: error,
            counterText: '',
            suffixIcon: suffix,
            alignLabelWithHint: maxLines > 1,
          ),
        ),
      );
}

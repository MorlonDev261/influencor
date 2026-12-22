import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/api/reseller_api.dart';
import '../../data/models/account.dart';
import '../../domain/formats.dart';
import 'cards.dart';
import 'space_theme.dart';
import 'states.dart';
import 'wallet.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<SpaceNotification>? _items;
  int _unread = 0;
  String? _next;
  Object? _error;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool more = false}) async {
    if (_busy) return;
    _busy = true;
    _error = null;
    try {
      final page = await ref.api.notifications(cursor: more ? _next ?? '' : '');
      if (!mounted) return;
      setState(() {
        _items = [if (more) ...?_items, ...page.items];
        _unread = page.unread;
        _next = page.next;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _busy = false;
    }
  }

  /// New ones come on top; the older ones already loaded stay below.
  Future<void> _refresh() async {
    final known = _items;
    if (known == null) return _load();
    try {
      final page = await ref.api.notifications();
      if (!mounted || _busy || !identical(_items, known)) return;
      final fresh = {for (final n in page.items) n.id};
      setState(() {
        _items = [
          ...page.items,
          for (final n in known)
            if (!fresh.contains(n.id)) page.unread == 0 ? n.asRead() : n,
        ];
        _unread = page.unread;
        if (known.isEmpty) _next = page.next;
      });
    } on ApiException catch (e) {
      debugPrint('Notifications not refreshed: ${e.status}');
    }
  }

  /// Shown as read at once. A failure is harmless: it comes back unread.
  Future<void> _read([SpaceNotification? one]) async {
    setState(() {
      _items = [
        for (final n in _items!)
          if (one == null || n.id == one.id) n.asRead() else n,
      ];
      _unread = one == null || _unread == 0 ? 0 : _unread - 1;
    });
    try {
      await ref.api.markRead(one?.id);
    } catch (e) {
      debugPrint('Notification not marked as read: ${e.runtimeType}');
    }
    if (mounted) ref.invalidate(unreadProvider);
  }

  void _open(SpaceNotification n) {
    if (!n.read) unawaited(_read(n));
    final path = n.path;
    if (path != null) unawaited(context.push(path));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(spaceRevisionProvider, (_, __) => unawaited(_refresh()));
    final items = _items;
    return SpaceBody(
      maxWidth: 760,
      blocks: [
        Muted(
            tr('Vos alertes, vos commandes, vos retraits et vos commissions.')),
        const AlertSettingsCard(),
        if (_unread > 0)
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => unawaited(_read()),
              icon: const Icon(Icons.done_all, size: 18),
              label: Text(tr('Tout lire')),
            ),
          ),
        if (items == null)
          _error == null
              ? const Skeleton(rows: 4)
              : ErrorPanel(_error!,
                  onRetry: () => setState(() => unawaited(_load())))
        else if (items.isEmpty)
          StatePanel(
            icon: Icons.notifications_none,
            title: tr('Aucune notification'),
            message:
                tr('Vos commandes, retraits et commissions apparaîtront ici.'),
          ),
      ],
      slivers: [
        if (items != null && items.isNotEmpty)
          SliverList.builder(
            itemCount: items.length + (_next == null ? 0 : 1),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: i < items.length ? _tile(items[i]) : _more(),
            ),
          ),
      ],
    );
  }

  Widget _more() => Center(
        child: OutlinedButton(
          onPressed: () => unawaited(_load(more: true)),
          child: Text(_error == null
              ? tr('Afficher la suite')
              : tr('Suite non chargée. Réessayer')),
        ),
      );

  static (IconData, Tone) _look(String type) => switch (type) {
        'ORDER_CREATED' => (Icons.shopping_bag_outlined, Tone.accent),
        'ORDER_VALIDATED' || 'WITHDRAWAL_APPROVED' => (
            Icons.check_circle_outline,
            Tone.success
          ),
        'ORDER_CANCELLED' ||
        'COMMISSION_CANCELLED' ||
        'WITHDRAWAL_REJECTED' =>
          (Icons.cancel_outlined, Tone.danger),
        'WITHDRAWAL_COMPLETED' || 'BALANCE_ADJUSTED' => (
            Icons.monetization_on_outlined,
            Tone.success
          ),
        'LEVEL_BONUS' => (Icons.military_tech_outlined, Tone.warning),
        _ => (Icons.notifications_none, Tone.accent),
      };

  Widget _tile(SpaceNotification n) {
    final (icon, tone) = _look(n.type);
    return MergeSemantics(
      child: SpaceCard(
        padding: const EdgeInsets.all(14),
        onTap: () => _open(n),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon, tone: tone, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: SpaceStack(gap: 3, [
              Row(children: [
                Expanded(
                  child: Text(trServer(n.title),
                      style: TextStyle(
                          fontWeight:
                              n.read ? FontWeight.w600 : FontWeight.w900)),
                ),
                if (!n.read)
                  Icon(Icons.circle,
                      size: 10,
                      semanticLabel: tr('Non lue'),
                      color: context.colors.primary),
              ]),
              Text(trServer(n.message), style: const TextStyle(height: 1.35)),
              Muted(Fmt.relative(n.createdAt), size: 12),
            ]),
          ),
        ]),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../../../app/constants/app_constants.dart';
import '../../../app/nav.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/browse_filtering.dart';
import '../application/library_providers.dart';
import '../domain/library_entry.dart';

/// What an `index.note` / `index.img` / `index.video` folder opens: every
/// `.md` note (or image, or video) of [dir] and of all its sub-folders,
/// however deep, in one flat list.
class IndexScreen extends ConsumerStatefulWidget {
  const IndexScreen({required this.dir, required this.kind, super.key});

  /// The folder the index folder sits in (the scope of the listing).
  final String dir;

  /// What is gathered: [EntryKind.note] (`index.note`, note list),
  /// [EntryKind.image] (`index.img`, image grid) or [EntryKind.video]
  /// (`index.video`, video grid).
  final EntryKind kind;

  @override
  ConsumerState<IndexScreen> createState() => _IndexScreenState();
}

class _IndexScreenState extends ConsumerState<IndexScreen> {
  String get dir => widget.dir;
  EntryKind get kind => widget.kind;

  @override
  void initState() {
    super.initState();
    // The recursive listing is cached and, on Android / iOS, does not watch
    // the disk: re-read it so files added from outside the app show up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(dirRecursiveProvider(dir));
    });
  }

  Future<void> _refresh() => ref.refresh(dirRecursiveProvider(dir).future);

  /// Where [e] lives, relative to [dir] ("" when right here). A note's
  /// hidden `.attachments` folder reads as "Attachments".
  String _location(LibraryEntry e) {
    final rel = p.relative(p.dirname(e.path), from: dir);
    if (rel == '.') return '';
    final attachments = ref.read(appStringsProvider).attachments;
    return [
      for (final part in p.split(rel))
        part == '.attachments' ? attachments : part,
    ].join(' / ');
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final sort = ref.watch(browseSortProvider);
    final listing = ref.watch(dirRecursiveProvider(dir));
    final title = switch (kind) {
      EntryKind.image => strings.indexAllImages,
      EntryKind.video => strings.indexAllVideos,
      _ => strings.indexAllNotes,
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title),
            Text(
              p.basename(dir),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: strings.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: listing.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(strings.genericError)),
        data: (all) {
          final items = indexedEntries(all, kind, sort);
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: EmptyState(
                      icon: switch (kind) {
                        EntryKind.image => Icons.image_outlined,
                        EntryKind.video => Icons.videocam_outlined,
                        _ => Icons.description_outlined,
                      },
                      title: title,
                      message: strings.indexEmpty,
                    ),
                  ),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: kind == EntryKind.note
                ? _NoteList(items: items, location: _location, strings: strings)
                : _MediaGrid(
                    items: items,
                    location: _location,
                    videos: kind == EntryKind.video,
                  ),
          );
        },
      ),
    );
  }
}

class _NoteList extends StatelessWidget {
  const _NoteList({
    required this.items,
    required this.location,
    required this.strings,
  });

  final List<LibraryEntry> items;
  final String Function(LibraryEntry) location;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final e = items[i];
        final where = location(e);
        return Card(
          child: ListTile(
            leading: Icon(
              Icons.description_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(e.displayName),
            subtitle: Text(
              where.isEmpty ? strings.library : '${strings.inFolder} $where',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => context.push(noteRoute(e.path)),
          ),
        );
      },
    );
  }
}

/// The grid of `index.img` (thumbnails) and `index.video` (a play tile with
/// the file name: the app has no video thumbnails).
class _MediaGrid extends StatelessWidget {
  const _MediaGrid({
    required this.items,
    required this.location,
    required this.videos,
  });

  final List<LibraryEntry> items;
  final String Function(LibraryEntry) location;
  final bool videos;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact =
        MediaQuery.sizeOf(context).width < AppConstants.desktopBreakpoint;
    final paths = [for (final e in items) e.path];
    return GridView.builder(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: compact ? 3 : 6,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final e = items[i];
        final where = location(e);
        return Tooltip(
          message: where.isEmpty ? e.name : '$where / ${e.name}',
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            // Swipe through every item of the index, not just the folder's.
            onTap: () => context.push(previewRoute(e.path), extra: paths),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: videos
                  ? _VideoTile(entry: e)
                  : canRenderThumbnail(e.name)
                      ? Image.file(
                          File(e.path),
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          cacheWidth: 300,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: scheme.surfaceContainerHighest,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        )
                      : ColoredBox(
                          color: scheme.surfaceContainerHighest,
                          child:
                              Icon(Icons.image_outlined, color: scheme.primary),
                        ),
            ),
          ),
        );
      },
    );
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Icon(Icons.play_circle_outline,
                    color: scheme.primary, size: 36),
              ),
            ),
            Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

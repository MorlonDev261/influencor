import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/widgets/app_dialog.dart';
import '../../../core/l10n/app_strings.dart';
import '../../library/application/library_providers.dart';
import '../../library/domain/library_entry.dart';
import '../application/metadata_cleaner_service.dart';
import '../domain/clean_report.dart';
import 'clean_report_card.dart';
import 'deganeo_icon.dart';

/// How a [showDeganeoCleanFlow] run ended.
typedef DeganeoOutcome = ({int replaced, int copied});

/// Cleans [paths] (photos and / or videos) with Deganeo.
///
/// * One file: it is cleaned and verified, its full report is shown, and the
///   user picks "replace the original" or "keep a copy".
/// * Several files: **all at once** — every file is cleaned and verified in a
///   row (live progress, one status line per file), then a single choice
///   ("replace the originals" / "keep copies") applies to every file that
///   produced a cleaned copy.
///
/// Returns what was saved, or `null` if nothing was.
Future<DeganeoOutcome?> showDeganeoCleanFlow(
  BuildContext context, {
  required List<String> paths,
  required String parentDir,
}) {
  return showDialog<DeganeoOutcome>(
    context: context,
    barrierDismissible: false,
    builder: (_) => paths.length > 1
        ? _DeganeoBatchDialog(paths: paths, parentDir: parentDir)
        : _DeganeoCleanDialog(paths: paths, parentDir: parentDir),
  );
}

/// Thumbnail of a file being cleaned: the image itself, or a video icon.
class _MediaThumb extends StatelessWidget {
  const _MediaThumb({required this.path, required this.size});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isVideo = kindForFile(path) == EntryKind.video;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          isVideo ? Icons.movie_outlined : Icons.image_outlined,
          color: scheme.primary,
          size: size * 0.45,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size > 60 ? 10 : 6),
      child: SizedBox(
        width: size > 60 ? null : size,
        height: size,
        child: isVideo || !canRenderThumbnail(path)
            ? placeholder
            : ColoredBox(
                color: scheme.surfaceContainerHighest,
                child: Image.file(
                  File(path),
                  fit: size > 60 ? BoxFit.contain : BoxFit.cover,
                  cacheHeight: (size * 2).round(),
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => placeholder,
                ),
              ),
      ),
    );
  }
}

/// The "all at once" flow for a selection of several files.
class _DeganeoBatchDialog extends ConsumerStatefulWidget {
  const _DeganeoBatchDialog({required this.paths, required this.parentDir});

  final List<String> paths;
  final String parentDir;

  @override
  ConsumerState<_DeganeoBatchDialog> createState() =>
      _DeganeoBatchDialogState();
}

class _DeganeoBatchDialogState extends ConsumerState<_DeganeoBatchDialog> {
  final _cleaner = const MetadataCleanerService();

  /// Report per file, filled in as cleaning progresses.
  final _reports = <String, CleanReport>{};

  /// Cleaned temp copies already stored (so they are not deleted twice).
  final _stored = <String>{};
  bool _cleaning = true;
  bool _saving = false;
  int _savedCount = 0;
  bool _closed = false;

  List<String> get _ready => [
        for (final path in widget.paths)
          if (_reports[path]?.hasOutput ?? false) path,
      ];

  @override
  void initState() {
    super.initState();
    unawaited(_cleanAll());
  }

  @override
  void dispose() {
    _closed = true;
    for (final report in _reports.values) {
      final out = report.outputPath;
      if (out != null && !_stored.contains(out)) _deleteTempFile(out);
    }
    super.dispose();
  }

  Future<void> _cleanAll() async {
    for (final path in widget.paths) {
      CleanReport report;
      try {
        report = await _cleaner.clean(path);
      } catch (_) {
        report = CleanReport(
          status: CleanStatus.failed,
          format: MediaFormat.unknown,
          sourcePath: path,
        );
      }
      if (_closed) {
        _deleteTempFile(report.outputPath);
        return;
      }
      setState(() => _reports[path] = report);
    }
    if (mounted) setState(() => _cleaning = false);
  }

  Future<void> _saveAll({required bool replace}) async {
    if (_cleaning || _saving) return;
    final strings = ref.read(appStringsProvider);
    final controller = ref.read(libraryControllerProvider);
    final ready = _ready;
    setState(() => _saving = true);
    var saved = 0;
    var failed = 0;
    for (final path in ready) {
      final out = _reports[path]!.outputPath!;
      try {
        await controller.storeCleaned(path, out,
            replace: replace, parentDir: widget.parentDir);
        saved++;
      } catch (_) {
        failed++;
      }
      _stored.add(out);
      _deleteTempFile(out);
      if (mounted) setState(() => _savedCount++);
    }
    if (!mounted) return;
    if (failed > 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(strings.genericError)));
    }
    Navigator.of(context).pop<DeganeoOutcome>(
      saved == 0
          ? null
          : (replaced: replace ? saved : 0, copied: replace ? 0 : saved),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final total = widget.paths.length;
    final ready = _ready.length;
    final canSave = !_cleaning && !_saving && ready > 0;

    final header = _cleaning
        ? strings.deganeoProgress((_reports.length + 1).clamp(1, total), total)
        : _saving
            ? strings.deganeoSaving((_savedCount + 1).clamp(1, ready), ready)
            : strings.deganeoBatchReady(ready, total);
    final progress = _cleaning
        ? _reports.length / total
        : _saving
            ? (ready == 0 ? 1.0 : _savedCount / ready)
            : null;

    return AppDialog(
      titleLeading: const DeganeoIcon(size: 28),
      title: 'Deganeo',
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(header, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            if (progress != null) ...[
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 8),
            ],
            for (final path in widget.paths)
              _BatchRow(
                key: ValueKey(path),
                path: path,
                report: _reports[path],
                waitingLabel: strings.deganeoWaiting,
                statusLabel: (s) => strings.cleanStatusTitle(s),
                scheme: scheme,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        OutlinedButton(
          onPressed: canSave ? () => _saveAll(replace: false) : null,
          child: Text(strings.deganeoKeepCopies),
        ),
        FilledButton(
          onPressed: canSave ? () => _saveAll(replace: true) : null,
          child: Text(strings.deganeoReplaceOriginals),
        ),
      ],
    );
  }
}

/// One file of the batch: thumbnail, name and where it stands.
class _BatchRow extends StatelessWidget {
  const _BatchRow({
    required this.path,
    required this.report,
    required this.waitingLabel,
    required this.statusLabel,
    required this.scheme,
    super.key,
  });

  final String path;
  final CleanReport? report;
  final String waitingLabel;
  final String Function(CleanStatus) statusLabel;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final report = this.report;
    final (icon, color) = switch (report?.status) {
      null => (Icons.hourglass_empty, scheme.outline),
      CleanStatus.verifiedClean => (Icons.verified_outlined, scheme.primary),
      CleanStatus.cleanedWithCaveats => (
          Icons.task_alt_outlined,
          scheme.secondary
        ),
      CleanStatus.residualFound || CleanStatus.unsupported => (
          Icons.warning_amber_outlined,
          scheme.tertiary
        ),
      CleanStatus.failed => (Icons.error_outline, scheme.error),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          _MediaThumb(path: path, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.basename(path),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  report == null ? waitingLabel : statusLabel(report.status),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, color: color, size: 20),
        ],
      ),
    );
  }
}

void _deleteTempFile(String? path) {
  if (path == null) return;
  try {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  } catch (_) {
    // Best effort: a stray temp copy is purged on the next Deganeo start.
  }
}

class _DeganeoCleanDialog extends ConsumerStatefulWidget {
  const _DeganeoCleanDialog({required this.paths, required this.parentDir});

  final List<String> paths;
  final String parentDir;

  @override
  ConsumerState<_DeganeoCleanDialog> createState() =>
      _DeganeoCleanDialogState();
}

class _DeganeoCleanDialogState extends ConsumerState<_DeganeoCleanDialog> {
  final _cleaner = const MetadataCleanerService();
  int _index = 0;
  int _replaced = 0;
  int _copied = 0;
  bool _working = true;
  bool _saving = false;
  bool _detailsOpen = false;
  CleanReport? _report;
  bool _closed = false;

  String get _current => widget.paths[_index];

  @override
  void initState() {
    super.initState();
    unawaited(_cleanCurrent());
  }

  @override
  void dispose() {
    _closed = true;
    _deleteTemp(_report?.outputPath);
    super.dispose();
  }

  Future<void> _cleanCurrent() async {
    final path = _current;
    setState(() {
      _working = true;
      _report = null;
      _detailsOpen = false;
    });
    CleanReport report;
    try {
      report = await _cleaner.clean(path);
    } catch (_) {
      report = CleanReport(
        status: CleanStatus.failed,
        format: MediaFormat.unknown,
        sourcePath: path,
      );
    }
    if (_closed) {
      _deleteTemp(report.outputPath);
      return;
    }
    setState(() {
      _report = report;
      _working = false;
      _detailsOpen = !report.isClean;
    });
  }

  Future<void> _save({required bool replace}) async {
    final out = _report?.outputPath;
    if (out == null || _saving) return;
    final strings = ref.read(appStringsProvider);
    setState(() => _saving = true);
    try {
      await ref.read(libraryControllerProvider).storeCleaned(
            _current,
            out,
            replace: replace,
            parentDir: widget.parentDir,
          );
      if (replace) {
        _replaced++;
      } else {
        _copied++;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(strings.genericError)));
      }
    }
    _deleteTemp(out);
    _report = null;
    _saving = false;
    _next();
  }

  void _next() {
    if (!mounted) return;
    if (_index + 1 >= widget.paths.length) {
      Navigator.of(context).pop<DeganeoOutcome>(
        _replaced + _copied == 0
            ? null
            : (replaced: _replaced, copied: _copied),
      );
      return;
    }
    _index++;
    unawaited(_cleanCurrent());
  }

  void _skip() {
    _deleteTemp(_report?.outputPath);
    _report = null;
    _next();
  }

  void _deleteTemp(String? path) => _deleteTempFile(path);

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final report = _report;
    final canSave = report != null && report.hasOutput && !_saving;

    return AppDialog(
      titleLeading: const DeganeoIcon(size: 28),
      title: 'Deganeo',
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                p.basename(_current),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              _MediaThumb(path: _current, size: 150),
              const SizedBox(height: 12),
              if (_working || _saving)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (report != null)
                CleanReportCard(
                  report: report,
                  expanded: _detailsOpen,
                  onToggle: () => setState(() => _detailsOpen = !_detailsOpen),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _working || _saving ? null : _skip,
          child: Text(strings.cancel),
        ),
        OutlinedButton(
          onPressed: canSave ? () => _save(replace: false) : null,
          child: Text(strings.deganeoKeepCopy),
        ),
        FilledButton(
          onPressed: canSave ? () => _save(replace: true) : null,
          child: Text(strings.deganeoReplaceOriginal),
        ),
      ],
    );
  }
}

import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/library/domain/library_entry.dart';

/// file_picker copies Photos picks into `Documents/picked_images` and never
/// removes them. On iOS that folder shows in the Files app (the workspace lives
/// in Documents) and grows with every import, so the copies move to the
/// temporary folder, under readable names (`IMG_20261022_140305.jpg`), before
/// anyone uses them. Paths outside `picked_images` are returned unchanged.
///
/// [tempDir] replaces the system temporary folder (tests).
Future<List<String>> relocatePickedMedia(
  List<String> paths, {
  Future<Directory> Function() tempDir = getTemporaryDirectory,
}) async {
  if (!paths.any(_isPluginCopy)) return paths;
  final dir = Directory(p.join((await tempDir()).path, 'picked_media'));
  await dir.create(recursive: true);
  final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
  final out = <String>[];
  for (var i = 0; i < paths.length; i++) {
    final path = paths[i];
    if (!_isPluginCopy(path)) {
      out.add(path);
      continue;
    }
    final ext = p.extension(path).toLowerCase();
    final prefix = videoExtensions.contains(ext) ? 'VID' : 'IMG';
    final base =
        paths.length > 1 ? '${prefix}_${stamp}_${i + 1}' : '${prefix}_$stamp';
    var dest = p.join(dir.path, '$base$ext');
    for (var n = 2; File(dest).existsSync(); n++) {
      dest = p.join(dir.path, '$base ($n)$ext');
    }
    try {
      out.add((await File(path).rename(dest)).path);
    } catch (_) {
      out.add(path);
    }
  }
  return out;
}

bool _isPluginCopy(String path) =>
    p.basename(p.dirname(path)) == 'picked_images';

/// Android's photo picker hides the original names and gives a number instead
/// (`1000012345.jpg`): those copies get a readable name, in place. Other names
/// are kept.
Future<List<String>> nameGalleryPicks(List<String> paths) async {
  final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
  final out = <String>[];
  for (var i = 0; i < paths.length; i++) {
    final path = paths[i];
    final ext = p.extension(path).toLowerCase();
    if (!RegExp(r'^\d+$').hasMatch(p.basenameWithoutExtension(path))) {
      out.add(path);
      continue;
    }
    final prefix = videoExtensions.contains(ext) ? 'VID' : 'IMG';
    final suffix = paths.length > 1 ? '_${i + 1}' : '';
    final dest = p.join(p.dirname(path), '${prefix}_$stamp$suffix$ext');
    try {
      out.add((await File(path).rename(dest)).path);
    } catch (_) {
      out.add(path);
    }
  }
  return out;
}

/// Deletes the photo picker's copies, each alone in its own cache folder.
Future<void> deletePickedCopies(List<String> paths) async {
  for (final path in paths) {
    try {
      await File(path).delete();
      // Not recursive: only goes away once empty.
      await File(path).parent.delete();
    } catch (_) {
      // The OS purges its cache anyway.
    }
  }
}

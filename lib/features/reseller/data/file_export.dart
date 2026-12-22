import 'dart:io';
import 'dart:ui' show Rect;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../library/data/file_names.dart';

enum ExportOutcome { done, cancelled, failed }

/// Hands a file made by the app (receipt, QR code, CSV) to the user: the system
/// share sheet on a phone, « Enregistrer sous » on a computer.
class FileExport {
  const FileExport();

  static bool get savesToDisk =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  Future<ExportOutcome> export(Uint8List bytes, String name,
      {required String mimeType, Rect? origin}) async {
    final safeName = sanitizeFileName(name);
    try {
      if (savesToDisk) {
        final path =
            await FilePicker.saveFile(fileName: safeName, bytes: bytes);
        if (path == null) return ExportOutcome.cancelled;
        // Desktop pickers only return the chosen place.
        await File(path).writeAsBytes(bytes, flush: true);
        return ExportOutcome.done;
      }
      final dir = Directory(
          p.join((await getTemporaryDirectory()).path, 'reseller_share'));
      // These files carry amounts and phone numbers: only the latest is kept.
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, safeName));
      await file.writeAsBytes(bytes, flush: true);
      final result = await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, name: safeName, mimeType: mimeType)],
        fileNameOverrides: [safeName],
        sharePositionOrigin: origin,
      ));
      return result.status == ShareResultStatus.dismissed
          ? ExportOutcome.cancelled
          : ExportOutcome.done;
    } catch (e) {
      debugPrint('Export failed: ${e.runtimeType}');
      return ExportOutcome.failed;
    }
  }
}

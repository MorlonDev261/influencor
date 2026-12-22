import 'package:file_picker/file_picker.dart' as native;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import '../../features/library/domain/library_entry.dart';
import 'pick_mode.dart';
import 'picked_media_stub.dart' if (dart.library.io) 'picked_media_io.dart'
    as picked;
// The in-app workspace browser needs dart:io, which does not compile for web.
import 'browser_launcher_stub.dart'
    if (dart.library.io) 'browser_launcher_io.dart' as launcher;

/// Entry point for choosing files or a folder.
///
/// Two worlds, never mixed:
/// - **Inside the workspace** ([root] given): the app's own browser / gallery,
///   confined to that folder.
/// - **Everything else** (phone storage, gallery, other apps, the computer's
///   disks): the system's own pickers, like any other app — the photo picker
///   / gallery, the Files app or Documents UI, the desktop file dialog. They
///   open directly: the app never browses the device itself and shows no screen
///   of its own in between.
abstract final class AppFilePicker {
  /// Returns the selected absolute paths (empty if the user cancels). For
  /// [PickMode.directory] the list holds at most one path.
  ///
  /// On Android and iOS, files chosen in the system pickers are usually
  /// temporary copies: use them right away (import, attach, clean) and call
  /// [releaseTemporaryFiles] when done.
  static Future<List<String>> pick(
    BuildContext context, {
    required PickMode mode,
    bool allowMultiple = true,
    String? title,
    String? initialDirectory,
    String? actionLabel,
    String? root,
  }) {
    if (root != null && !kIsWeb) {
      return launcher.launchInAppBrowser(
        context,
        mode: mode,
        allowMultiple: allowMultiple,
        title: title,
        initialDirectory: initialDirectory,
        actionLabel: actionLabel,
        root: root,
      );
    }
    return switch (mode) {
      PickMode.directory => pickFolder(title: title),
      PickMode.files => _files(native.FileType.any, null, allowMultiple, title),
      PickMode.imageFiles || PickMode.mediaFiles => _isMobile
          ? _gallery(mode, allowMultiple)
          : _media(mode, allowMultiple, title),
    };
  }

  /// Any files, through the system's file picker.
  static Future<List<String>> pickFiles({String? title}) =>
      _files(native.FileType.any, null, true, title);

  /// A whole folder, through the system's folder picker (one path at most).
  static Future<List<String>> pickFolder({String? title}) => _directory(title);

  /// Photos, videos and cleanable documents, through the system's file picker.
  static Future<List<String>> pickMediaFiles({String? title}) =>
      _media(PickMode.mediaFiles, true, title);

  /// One picture with its content, or null if the user cancels.
  static Future<({String name, Uint8List bytes})?> pickPicture() async {
    if (_isAndroid) {
      final file =
          await androidGallery.getImageFromSource(source: ImageSource.gallery);
      if (file == null) return null;
      final picture = (name: file.name, bytes: await file.readAsBytes());
      await picked.deletePickedCopies([file.path]);
      return picture;
    }
    final result = await native.FilePicker.pickFiles(
      type: native.FileType.image,
      // iOS: gives a JPEG instead of a HEIC.
      compressionQuality: _isIOS ? 100 : 0,
      withData: true,
    );
    final file = result?.files.firstOrNull;
    final bytes = file?.bytes;
    return bytes == null ? null : (name: file!.name, bytes: bytes);
  }

  /// Photos and videos straight from the phone's gallery, several at once,
  /// like messaging and social apps: the Android photo picker / iOS photo
  /// library, no storage permission needed. On a computer (or the web), the
  /// file dialog restricted to images and videos.
  static Future<List<String>> pickPhotosAndVideos({String? title}) {
    if (_isMobile) return _gallery(PickMode.mediaFiles, true);
    if (kIsWeb) return _files(native.FileType.media, null, true, title);
    // One filter with every photo AND video extension the library knows
    // (HEIC included): the plugin's own "media" type splits them into two
    // filters on Windows, so both could not be chosen together.
    final extensions = [...imageExtensions, ...videoExtensions]
        .map((ext) => ext.replaceFirst('.', ''))
        .toList();
    return _files(native.FileType.custom, extensions, true, title);
  }

  /// Deletes the temporary copies the system pickers made on Android / iOS.
  /// Best effort; a no-op elsewhere.
  static Future<void> releaseTemporaryFiles() async {
    if (!_isMobile) return;
    final copies = List.of(_galleryCopies);
    _galleryCopies.clear();
    await picked.deletePickedCopies(copies);
    try {
      await native.FilePicker.clearTemporaryFiles();
    } catch (_) {
      // The OS purges its cache anyway.
    }
  }

  /// Android's photo picker. Replaceable in tests.
  @visibleForTesting
  static ImagePickerPlatform androidGallery = ImagePickerAndroid()
    ..useAndroidPhotoPicker = true;

  /// Copies made by [androidGallery], deleted by [releaseTemporaryFiles].
  static final List<String> _galleryCopies = [];

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// The phone's gallery: Android photo picker, iOS photo library (PHPicker).
  /// Neither needs a storage permission.
  static Future<List<String>> _gallery(
    PickMode mode,
    bool allowMultiple,
  ) async {
    if (_isAndroid) {
      final images = mode == PickMode.imageFiles;
      final files = images && allowMultiple
          ? await androidGallery.getMultiImageWithOptions()
          : images
              ? [
                  await androidGallery.getImageFromSource(
                      source: ImageSource.gallery)
                ].nonNulls.toList()
              : await androidGallery.getMedia(
                  options: MediaOptions(allowMultiple: allowMultiple));
      final paths =
          await picked.nameGalleryPicks([for (final f in files) f.path]);
      _galleryCopies.addAll(paths);
      return paths;
    }
    final result = await native.FilePicker.pickFiles(
      type: mode == PickMode.imageFiles
          ? native.FileType.image
          : native.FileType.media,
      allowMultiple: allowMultiple,
      // iOS: any value > 0 asks Photos for its "compatible" copy: JPEG instead
      // of HEIC (which gets no thumbnail here), H.264 instead of HEVC.
      compressionQuality: _isIOS ? 100 : 0,
    );
    final paths =
        result?.files.map((f) => f.path).whereType<String>().toList() ??
            const <String>[];
    return _isIOS ? picked.relocatePickedMedia(paths) : paths;
  }

  /// The system file browser restricted to images / videos / cleanable
  /// documents (Files app, Android Documents UI, desktop dialog).
  static Future<List<String>> _media(
    PickMode mode,
    bool allowMultiple,
    String? title,
  ) {
    if (mode == PickMode.imageFiles) {
      return _files(native.FileType.image, null, allowMultiple, title);
    }
    final extensions = [
      ...imageExtensions,
      ...videoExtensions,
      ...cleanableDocumentExtensions,
    ].map((ext) => ext.replaceFirst('.', '')).toList();
    return _files(native.FileType.custom, extensions, allowMultiple, title);
  }

  static Future<List<String>> _files(
    native.FileType type,
    List<String>? extensions,
    bool allowMultiple,
    String? title,
  ) async {
    final result = await native.FilePicker.pickFiles(
      type: type,
      allowedExtensions: extensions,
      allowMultiple: allowMultiple,
      dialogTitle: title,
    );
    return result?.files.map((f) => f.path).whereType<String>().toList() ??
        const [];
  }

  static Future<List<String>> _directory(String? title) async {
    final dir = await native.FilePicker.getDirectoryPath(dialogTitle: title);
    // Android returns "/" for folders it will not expose.
    return dir == null || dir.isEmpty || dir == '/' ? const [] : [dir];
  }
}

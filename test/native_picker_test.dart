import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:influencor/core/picker/app_file_picker.dart';
import 'package:influencor/core/picker/pick_mode.dart';
import 'package:path/path.dart' as p;

/// Stands for Android's photo picker.
class _Gallery extends ImagePickerPlatform {
  _Gallery(this.files);

  final List<XFile> files;
  final asked = <String>[];

  @override
  Future<List<XFile>> getMedia({required MediaOptions options}) async {
    asked.add(options.allowMultiple ? 'media, several' : 'media, one');
    return files;
  }

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    asked.add('image from ${source.name}');
    return files.firstOrNull;
  }
}

void main() {
  late Directory tmp;
  late ImagePickerPlatform real;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('native_picker_');
    real = AppFilePicker.androidGallery;
  });
  tearDown(() {
    AppFilePicker.androidGallery = real;
    tmp.deleteSync(recursive: true);
  });

  _Gallery gallery(String name) {
    final file = File(p.join(tmp.path, 'copy', name))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);
    final fake = _Gallery([XFile(file.path)]);
    AppFilePicker.androidGallery = fake;
    return fake;
  }

  test("uses Android's photo picker, not the Files app", () {
    expect((real as ImagePickerAndroid).useAndroidPhotoPicker, isTrue);
  });

  testWidgets('photos open the gallery at once, with no screen of the app',
      (tester) async {
    final fake = gallery('1000012345.jpg');
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      }),
    ));

    final paths = await tester
        .runAsync(() => AppFilePicker.pick(context, mode: PickMode.mediaFiles));
    await tester.pump();

    expect(fake.asked, ['media, several']);
    expect(p.basename(paths!.single), startsWith('IMG_'));
    expect(find.byType(BottomSheet), findsNothing);

    await tester.runAsync(AppFilePicker.releaseTemporaryFiles);
    expect(File(paths.single).existsSync(), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a shop picture is read, then its copy deleted', (tester) async {
    final fake = gallery('logo.png');

    final picture = await tester.runAsync(AppFilePicker.pickPicture);

    expect(fake.asked, ['image from gallery']);
    expect(picture!.name, 'logo.png');
    expect(picture.bytes, [1, 2, 3]);
    expect(tmp.listSync(), isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}

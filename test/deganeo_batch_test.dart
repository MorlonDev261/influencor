import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influencor/core/providers/workspace_providers.dart';
import 'package:influencor/features/cleaner/presentation/deganeo_clean_dialog.dart';
import 'package:path/path.dart' as p;

import 'cleaner/fixtures.dart';

/// Several photos / videos selected in the library go through Deganeo in one
/// go: all cleaned, then a single choice saves every one.
void main() {
  late Directory tmp;
  late List<String> paths;

  late Directory cleanTemp;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('deganeo_batch_');
    // Where Deganeo writes its cleaned copies (path_provider in the app).
    cleanTemp = await Directory.systemTemp.createTemp('deganeo_out_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cleanTemp.path,
    );
    final photo = File(p.join(tmp.path, 'photo.jpg'));
    final video = File(p.join(tmp.path, 'clip.mp4'));
    final photo2 = File(p.join(tmp.path, 'photo2.jpg'));
    await photo.writeAsBytes(jpegWithMetadata());
    await video.writeAsBytes(mp4WithMetadata());
    await photo2.writeAsBytes(jpegWithMetadata(orientation: 1));
    paths = [photo.path, video.path, photo2.path];
  });

  tearDown(() async {
    for (final dir in [tmp, cleanTemp]) {
      try {
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {/* Windows may still hold a handle: temp, purged later */}
    }
  });

  Future<DeganeoOutcome?> Function() open(WidgetTester tester) {
    DeganeoOutcome? outcome;
    var done = false;
    tester.binding.platformDispatcher.views.first.physicalSize =
        const Size(1000, 1600);
    return () async {
      await tester.pumpWidget(ProviderScope(
        overrides: [workspaceRootProvider.overrideWithValue(tmp.path)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  outcome = await showDeganeoCleanFlow(context,
                      paths: paths, parentDir: tmp.path);
                  done = true;
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('go'));
      // Cleaning runs on real files: wait for the "ready" step.
      for (var i = 0; i < 200; i++) {
        await settle(tester, rounds: 1);
        if (find.textContaining('ready').evaluate().isNotEmpty) break;
      }
      expect(done, isFalse);
      return outcome;
    };
  }

  testWidgets('cleans every file first, then one choice keeps all copies',
      (tester) async {
    addTearDown(tester.view.reset);
    await open(tester)();

    // Every file was cleaned without asking anything in between.
    expect(find.text('3 of 3 file(s) ready. Choose for all:'), findsOneWidget);
    expect(find.text('photo.jpg'), findsOneWidget);
    expect(find.text('clip.mp4'), findsOneWidget);
    expect(find.text('photo2.jpg'), findsOneWidget);
    expect(find.text('Waiting'), findsNothing);

    await tester.tap(find.text('Keep copies'));
    await settle(tester);

    expect(find.text('Keep copies'), findsNothing, reason: 'dialog closed');
    final names = [
      for (final f in tmp.listSync().whereType<File>()) p.basename(f.path)
    ]..sort();
    expect(names, [
      'clip.mp4',
      'clip_clean.mp4',
      'photo.jpg',
      'photo2.jpg',
      'photo2_clean.jpg',
      'photo_clean.jpg',
    ]);
  });

  testWidgets('replace originals rewrites every file in one go',
      (tester) async {
    addTearDown(tester.view.reset);
    final before = {
      for (final path in paths) path: File(path).lengthSync(),
    };
    await open(tester)();
    await tester.tap(find.text('Replace originals'));
    await settle(tester);

    final names = [
      for (final f in tmp.listSync().whereType<File>()) p.basename(f.path)
    ]..sort();
    expect(names, ['clip.mp4', 'photo.jpg', 'photo2.jpg']);
    for (final path in paths) {
      expect(File(path).lengthSync(), isNot(before[path]),
          reason: '${p.basename(path)} should be the cleaned version');
    }
  });

  testWidgets('cancel saves nothing', (tester) async {
    addTearDown(tester.view.reset);
    await open(tester)();
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(tmp.listSync().whereType<File>(), hasLength(3));
  });
}

Future<void> settle(WidgetTester tester, {int rounds = 30}) async {
  for (var i = 0; i < rounds; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

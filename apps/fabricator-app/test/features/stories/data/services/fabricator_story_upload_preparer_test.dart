import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/stories/data/services/fabricator_story_upload_preparer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('story-preparer-test-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('keeps videos unchanged', () async {
    final source = File('${root.path}/source.mp4');
    await source.writeAsBytes(<int>[1, 2, 3]);
    final preparer = FabricatorStoryUploadPreparer(
      compressImage: (_) async => Uint8List.fromList(<int>[1]),
      createTemporaryDirectory: () async => root,
    );

    final result = await preparer.prepare(
      path: source.path,
      mediaType: StoryMediaType.video,
    );

    expect(result.path, source.path);
    expect(result.isTemporary, isFalse);
  });

  test('optimizes a large story image before upload', () async {
    final source = File('${root.path}/source.jpg');
    await source.writeAsBytes(List<int>.filled(400 * 1024, 7));
    final outputDirectory = Directory('${root.path}/optimized');
    await outputDirectory.create();
    final preparer = FabricatorStoryUploadPreparer(
      compressImage: (_) async => Uint8List.fromList(<int>[1, 2, 3]),
      createTemporaryDirectory: () async => outputDirectory,
    );

    final result = await preparer.prepare(
      path: source.path,
      mediaType: StoryMediaType.image,
    );

    expect(result.path, endsWith('story-optimized.jpg'));
    expect(result.isTemporary, isTrue);
    expect(await File(result.path).readAsBytes(), <int>[1, 2, 3]);
  });
}

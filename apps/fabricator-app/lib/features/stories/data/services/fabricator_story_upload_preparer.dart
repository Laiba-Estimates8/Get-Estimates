import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

class PreparedFabricatorStoryMedia {
  const PreparedFabricatorStoryMedia({
    required this.path,
    required this.isTemporary,
  });

  final String path;
  final bool isTemporary;

  Future<void> discard() async {
    if (!isTemporary) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.parent.delete(recursive: true);
    } catch (_) {}
  }
}

class FabricatorStoryUploadPreparer {
  FabricatorStoryUploadPreparer({
    Future<Uint8List?> Function(String path)? compressImage,
    Future<Directory> Function()? createTemporaryDirectory,
  }) : _compressImage = compressImage ?? _compressStoryImage,
       _createTemporaryDirectory =
           createTemporaryDirectory ?? _defaultTemporaryDirectory;

  static const int _compressionThresholdBytes = 300 * 1024;

  final Future<Uint8List?> Function(String path) _compressImage;
  final Future<Directory> Function() _createTemporaryDirectory;

  Future<PreparedFabricatorStoryMedia> prepare({
    required String path,
    required StoryMediaType mediaType,
  }) async {
    final source = File(path);
    if (mediaType != StoryMediaType.image ||
        !await source.exists() ||
        await source.length() <= _compressionThresholdBytes) {
      return PreparedFabricatorStoryMedia(path: path, isTemporary: false);
    }

    try {
      final optimized = await _compressImage(path);
      if (optimized == null ||
          optimized.isEmpty ||
          optimized.length >= await source.length()) {
        return PreparedFabricatorStoryMedia(path: path, isTemporary: false);
      }
      final directory = await _createTemporaryDirectory();
      final output = File('${directory.path}/story-optimized.jpg');
      await output.writeAsBytes(optimized, flush: true);
      return PreparedFabricatorStoryMedia(path: output.path, isTemporary: true);
    } catch (_) {
      return PreparedFabricatorStoryMedia(path: path, isTemporary: false);
    }
  }

  static Future<Uint8List?> _compressStoryImage(String path) {
    return FlutterImageCompress.compressWithFile(
      path,
      minWidth: 1080,
      minHeight: 1080,
      quality: 72,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
  }

  static Future<Directory> _defaultTemporaryDirectory() {
    return Directory.systemTemp.createTemp('fabricator-story-');
  }
}

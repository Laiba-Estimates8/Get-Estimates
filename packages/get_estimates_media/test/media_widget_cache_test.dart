import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:file/file.dart' as fs;
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_media/get_estimates_media.dart';

const _pngBytesBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

class _CachedOnlyManager implements BaseCacheManager {
  _CachedOnlyManager(this.info);

  final FileInfo info;
  var networkRequests = 0;

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => Stream<FileResponse>.value(info);

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async => info;

  @override
  Future<FileInfo?> getFileFromMemory(String key) async => info;

  @override
  Future<fs.File> getSingleFile(
    String url, {
    String key = '',
    Map<String, String> headers = const {},
  }) async {
    networkRequests++;
    return info.file;
  }

  @override
  Stream<FileInfo> getFile(
    String url, {
    String key = '',
    Map<String, String> headers = const {},
  }) => Stream<FileInfo>.value(info);

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) => throw UnsupportedError('Network access is not expected.');

  @override
  Future<fs.File> putFile(
    String url,
    Uint8List fileBytes, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) => throw UnsupportedError('Not used.');

  @override
  Future<fs.File> putFileStream(
    String url,
    Stream<List<int>> source, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) => throw UnsupportedError('Not used.');

  @override
  Future<void> removeFile(String key) async {}

  @override
  Future<void> emptyCache() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  for (final explicit in [false, true]) {
    testWidgets('decode dimensions respect tile bounds (override: $explicit)', (
      tester,
    ) async {
      final file = await MemoryCacheSystem().createFile('tile.png');
      await file.writeAsBytes(base64Decode(_pngBytesBase64));
      const url = 'https://offline.invalid/tile.png';
      final manager = _CachedOnlyManager(
        FileInfo(
          file,
          FileSource.Cache,
          DateTime.now().add(const Duration(days: 1)),
          url,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              devicePixelRatio: 3,
            ),
            child: Center(
              child: SizedBox(
                width: 80,
                height: 60,
                child: FirestoreImage(
                  uri: url,
                  cacheManager: manager,
                  memCacheWidth: explicit ? 120 : null,
                  memCacheHeight: explicit ? 90 : null,
                ),
              ),
            ),
          ),
        ),
      );
      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.memCacheWidth, explicit ? 120 : 240);
      expect(image.memCacheHeight, explicit ? 90 : 180);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(manager.networkRequests, 0);
    });
  }
  testWidgets('a persisted cached image renders without a network response', (
    tester,
  ) async {
    final file = await MemoryCacheSystem().createFile('cached.png');
    await file.writeAsBytes(base64Decode(_pngBytesBase64));
    const url = 'https://offline.invalid/cached.png';
    final manager = _CachedOnlyManager(
      FileInfo(
        file,
        FileSource.Cache,
        DateTime.now().add(const Duration(days: 1)),
        url,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 80,
          height: 80,
          child: FirestoreImage(
            uri: url,
            contentVersion: 'offline-v1',
            cacheManager: manager,
            placeholder: const ColoredBox(color: Colors.red),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(Image), findsOneWidget);
    expect(manager.networkRequests, 0);
  });
}

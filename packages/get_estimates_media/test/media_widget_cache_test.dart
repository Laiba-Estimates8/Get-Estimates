import 'dart:convert';
import 'dart:typed_data';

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
  var streamRequests = 0;

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    streamRequests++;
    return Stream<FileResponse>.value(info);
  }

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
  testWidgets('render and scroll remount reuse the sized image cache entry', (
    tester,
  ) async {
    final file = await MemoryCacheSystem().createFile('scroll.png');
    await file.writeAsBytes(base64Decode(_pngBytesBase64));
    const url = 'https://offline.invalid/scroll.png';
    final manager = _CachedOnlyManager(
      FileInfo(
        file,
        FileSource.Cache,
        DateTime.now().add(const Duration(days: 1)),
        url,
      ),
    );
    Widget tile() => MaterialApp(
      home: FirestoreImage(
        uri: url,
        width: 80,
        height: 120,
        memCacheWidth: 160,
        memCacheHeight: 240,
        fadeInDuration: Duration.zero,
        cacheManager: manager,
      ),
    );
    await tester.pumpWidget(tile());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    final rendered = tester.widget<Image>(find.byType(Image).last);
    expect(rendered.image, isA<ResizeImage>());
    final provider = rendered.image as ResizeImage;
    expect(provider.width, 160);
    expect(provider.height, 240);
    expect(manager.streamRequests, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(tile());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(manager.streamRequests, 1);
    expect(manager.networkRequests, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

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

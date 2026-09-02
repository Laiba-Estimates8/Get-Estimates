import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:get_estimates_media/get_estimates_media.dart';

const _pngBytesBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

class _UnblockedHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.connectionTimeout = const Duration(seconds: 5);
    return client;
  }
}

Future<HttpServer> _server(void Function() onRequest) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  unawaited(
    server.forEach((request) async {
      onRequest();
      request.response.headers
        ..contentType = ContentType('image', 'png')
        ..set(HttpHeaders.cacheControlHeader, 'public, max-age=3600');
      request.response.add(base64Decode(_pngBytesBase64));
      await request.response.close();
    }),
  );
  return server;
}

void main() {
  final cacheDirectory = Directory.systemTemp.createTempSync(
    'get_estimates_media_test_',
  );
  late GetEstimatesMediaCacheManager manager;

  setUpAll(() {
    HttpOverrides.global = _UnblockedHttpOverrides();
    manager = GetEstimatesMediaCacheManager.forTesting(
      cacheKey: 'get_estimates_media_test',
      repository: JsonCacheInfoRepository.withFile(
        File('${cacheDirectory.path}/cache.json'),
      ),
      fileSystem: MemoryCacheSystem(),
    );
  });

  tearDownAll(() async {
    HttpOverrides.global = null;
    if (cacheDirectory.existsSync()) {
      await cacheDirectory.delete(recursive: true);
    }
  });

  test(
    'concurrent misses deduplicate and warm cache performs zero downloads',
    () async {
      var requests = 0;
      final server = await _server(() => requests++);
      final url = 'http://127.0.0.1:${server.port}/deduplicated.png';
      final key = stableMediaCacheKey(url, contentVersion: 'one');
      await manager.removeFile(key);

      await Future.wait([
        manager.getSingleFile(url, key: key),
        manager.getSingleFile(url, key: key),
      ]);
      expect(requests, 1);

      await server.close(force: true);
      final cached = await manager.getSingleFile(url, key: key);
      expect(await cached.exists(), isTrue);
      expect(requests, 1);
    },
  );

  test('DNS warmup is classified once per canonical host', () async {
    final metrics = <MediaLoadMetric>[];
    GetEstimatesMediaTelemetry.onMetric = metrics.add;
    var requests = 0;
    final server = await _server(() => requests++);
    final first = 'http://localhost:${server.port}/first.png';
    final second = 'http://localhost:${server.port}/second.png';
    await manager.removeFile(stableMediaCacheKey(first));
    await manager.removeFile(stableMediaCacheKey(second));

    await manager.warmHost(first);
    await manager.getSingleFile(first);
    await manager.getSingleFile(second);
    await server.close(force: true);
    GetEstimatesMediaTelemetry.onMetric = null;

    expect(requests, 2);
    expect(
      metrics.where((metric) => metric.stage == MediaLoadStage.dnsLookup),
      hasLength(1),
    );
    expect(
      metrics.where(
        (metric) => metric.stage == MediaLoadStage.connectionAndTls,
      ),
      hasLength(2),
    );
    expect(
      metrics.every((metric) => !metric.redactedKey.contains('http')),
      isTrue,
    );
  });
}

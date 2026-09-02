import 'dart:async';
import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;

import 'media_cache_key.dart';
import 'media_telemetry.dart';

class GetEstimatesMediaCacheManager extends CacheManager {
  GetEstimatesMediaCacheManager._()
    : super(
        Config(
          'get_estimates_media_v1',
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 800,
          fileService: _InstrumentedHttpFileService(),
        ),
      );

  GetEstimatesMediaCacheManager.forTesting({
    required String cacheKey,
    required CacheInfoRepository repository,
    required FileSystem fileSystem,
    FileService? fileService,
  }) : super(
         Config(
           cacheKey,
           stalePeriod: const Duration(days: 30),
           maxNrOfCacheObjects: 800,
           repo: repository,
           fileSystem: fileSystem,
           fileService: fileService ?? _InstrumentedHttpFileService(),
         ),
       );

  static final GetEstimatesMediaCacheManager instance =
      GetEstimatesMediaCacheManager._();

  /// Resolves a media host before background prefetch work begins.
  ///
  /// Visible image requests intentionally do not await this lookup: the HTTP
  /// client owns their DNS/connection path so cold images are not delayed by a
  /// duplicate, serialized lookup.
  Future<void> warmHost(String uri) {
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return Future<void>.value();
    return _DnsWarmup.resolve(
      parsed.host,
      redactedMediaKey(stableMediaCacheKey(uri)),
    );
  }

  Future<bool> containsFresh(String uri, {String contentVersion = ''}) async {
    final key = stableMediaCacheKey(uri, contentVersion: contentVersion);
    if (key.isEmpty) return false;
    final started = Stopwatch()..start();
    final info = await getFileFromCache(key);
    final hit = info != null && info.validTill.isAfter(DateTime.now());
    GetEstimatesMediaTelemetry.emit(
      MediaLoadMetric(
        stage: hit ? MediaLoadStage.diskCacheHit : MediaLoadStage.diskCacheMiss,
        duration: started.elapsed,
        host: Uri.tryParse(uri)?.host ?? '',
        redactedKey: redactedMediaKey(key),
        cacheHit: hit,
      ),
    );
    return hit;
  }
}

class _DnsWarmup {
  static final Map<String, Future<void>> _inFlight = <String, Future<void>>{};
  static final Set<String> _resolved = <String>{};

  static Future<void> resolve(String host, String redactedKey) {
    if (host.isEmpty || _resolved.contains(host) || kIsWebRuntime) {
      return Future<void>.value();
    }
    final pending = _inFlight[host];
    if (pending != null) return pending;
    final future = () async {
      final started = Stopwatch()..start();
      try {
        await InternetAddress.lookup(host);
        _resolved.add(host);
      } on Object {
        // A failed optimization must never prevent the real image request.
      } finally {
        _inFlight.remove(host);
        GetEstimatesMediaTelemetry.emit(
          MediaLoadMetric(
            stage: MediaLoadStage.dnsLookup,
            duration: started.elapsed,
            host: host,
            redactedKey: redactedKey,
          ),
        );
      }
    }();
    _inFlight[host] = future;
    return future;
  }
}

// This package targets the native Homeowner and Fabricator apps. Kept as a
// constant so the networking class remains easy to replace for web consumers.
const bool kIsWebRuntime = bool.fromEnvironment('dart.library.js_interop');

class _InstrumentedHttpFileService extends FileService {
  _InstrumentedHttpFileService() : _client = http.Client() {
    concurrentFetches = 3;
  }

  final http.Client _client;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse(url);
    final key = stableMediaCacheKey(url);
    final redactedKey = redactedMediaKey(key);
    final request = http.Request('GET', uri);
    request.headers.addAll(const <String, String>{'Accept': 'image/*'});
    if (headers != null) request.headers.addAll(headers);

    final started = Stopwatch()..start();
    final response = await _client.send(request);
    GetEstimatesMediaTelemetry.emit(
      MediaLoadMetric(
        stage: MediaLoadStage.connectionAndTls,
        duration: started.elapsed,
        host: uri.host,
        redactedKey: redactedKey,
        statusCode: response.statusCode,
      ),
    );
    return _InstrumentedResponse(
      HttpGetResponse(response),
      host: uri.host,
      redactedKey: redactedKey,
    );
  }
}

class _InstrumentedResponse implements FileServiceResponse {
  _InstrumentedResponse(
    this._delegate, {
    required this.host,
    required this.redactedKey,
  });

  final FileServiceResponse _delegate;
  final String host;
  final String redactedKey;

  @override
  Stream<List<int>> get content async* {
    final started = Stopwatch()..start();
    var bytes = 0;
    try {
      await for (final chunk in _delegate.content) {
        bytes += chunk.length;
        yield chunk;
      }
    } finally {
      GetEstimatesMediaTelemetry.emit(
        MediaLoadMetric(
          stage: MediaLoadStage.responseBody,
          duration: started.elapsed,
          host: host,
          redactedKey: redactedKey,
          byteCount: bytes,
          statusCode: statusCode,
        ),
      );
    }
  }

  @override
  int? get contentLength => _delegate.contentLength;
  @override
  String? get eTag => _delegate.eTag;
  @override
  String get fileExtension => _delegate.fileExtension;
  @override
  int get statusCode => _delegate.statusCode;
  @override
  DateTime get validTill => _delegate.validTill;
}

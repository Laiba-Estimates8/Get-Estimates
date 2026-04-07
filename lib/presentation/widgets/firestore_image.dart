import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// True if [s] is a data-URI image (Firestore `imageCode` / embedded base64).
bool isFirestoreDataImageUri(String s) {
  final t = s.trim();
  return t.startsWith('data:image/') && t.contains('base64,');
}

/// Prefer Firestore `imageCode`, then common URL fields (https or data URI).
String? resolveFirestoreImageUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty) return code;
  for (final key in [
    'imageUrl',
    'photoUrl',
    'thumbnailUrl',
    'url',
    'image',
    'src',
    'previewUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
  }
  return null;
}

bool _isNetworkImageRef(String v) {
  final t = v.trim();
  return t.startsWith('http://') ||
      t.startsWith('https://') ||
      t.startsWith('//');
}

/// Full-size image URL only (Firebase Storage / CDN). Skips `imageCode` so the
/// grid can load a small preview first and fetch the large file separately.
String? resolveGalleryFullImageUrl(Map<String, dynamic>? data) {
  if (data == null) return null;
  for (final key in [
    'imageUrl',
    'photoUrl',
    'url',
    'image',
    'src',
    'imageURL',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty && _isNetworkImageRef(v)) return v;
  }
  return null;
}

/// Low-res preview: embedded `imageCode` (data URI) or explicit thumbnail fields.
String? resolveGalleryPreviewUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty && isFirestoreDataImageUri(code)) return code;
  for (final key in [
    'thumbnailUrl',
    'thumbnail',
    'previewUrl',
    'preview',
    'thumbUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty && _isNetworkImageRef(v)) return v;
  }
  return null;
}

Uint8List? _decodeDataUriToBytes(String dataUri) {
  final i = dataUri.indexOf('base64,');
  if (i == -1) return null;
  try {
    return Uint8List.fromList(base64Decode(dataUri.substring(i + 7)));
  } catch (_) {
    return null;
  }
}

/// Renders a Firestore-stored image: data-URI base64 ([imageCode]) or network URL.
class FirestoreImage extends StatelessWidget {
  const FirestoreImage({
    super.key,
    required this.uri,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
  });

  final String? uri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    final u = uri?.trim() ?? '';
    if (u.isEmpty) {
      return placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Center(child: Icon(Icons.image_not_supported_outlined)),
          );
    }
    if (isFirestoreDataImageUri(u)) {
      final bytes = _decodeDataUriToBytes(u);
      if (bytes != null && bytes.isNotEmpty) {
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          gaplessPlayback: true,
        );
      }
    }
    return Image.network(
      u,
      fit: fit,
      width: width,
      height: height,
      headers: const {
        'Accept': 'image/*',
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return placeholder ??
            const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
      errorBuilder: (context, error, stack) => placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          ),
    );
  }
}

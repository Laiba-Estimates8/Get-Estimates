import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Firestore document size limit (~1 MiB); base64 expands payload ~4/3.
const int kBidChatImageBase64MaxChars = 850000;

/// Shown in thread preview / satisfies non-empty [text] in security rules.
const String kBidChatImagePlaceholderText = 'Photo';

const String kBidChatMessageTypeImage = 'image';

/// Compresses a picked image file to JPEG and base64 — tuned for speed (native codec).
Future<String?> compressImageFileToBase64Jpeg(String filePath) async {
  final steps = <({int side, int quality})>[
    (side: 1280, quality: 74),
    (side: 960, quality: 62),
    (side: 720, quality: 52),
    (side: 640, quality: 45),
  ];

  Uint8List? bytes;
  for (final s in steps) {
    bytes = await FlutterImageCompress.compressWithFile(
      filePath,
      minWidth: s.side,
      minHeight: s.side,
      quality: s.quality,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
    if (bytes == null || bytes.isEmpty) continue;
    if (bytes.length <= 380000) break;
  }

  if (bytes == null || bytes.isEmpty) return null;

  final b64 = await compute(_base64EncodeBytes, bytes);
  if (b64.length > kBidChatImageBase64MaxChars) return null;
  return b64;
}

String _base64EncodeBytes(Uint8List bytes) => base64Encode(bytes);

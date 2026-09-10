import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class PreparedRegistrationDocument {
  const PreparedRegistrationDocument({
    required this.bytes,
    required this.fileName,
    required this.contentType,
    required this.originalByteLength,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
  final int originalByteLength;

  bool get wasCompressed => bytes.length < originalByteLength;
}

class RegistrationDocumentUploadPreparer {
  RegistrationDocumentUploadPreparer({
    Future<Uint8List?> Function(String path)? compressImage,
  }) : _compressImage = compressImage ?? _compressRegistrationImage;

  static const int _compressionThresholdBytes = 1024 * 1024;

  final Future<Uint8List?> Function(String path) _compressImage;

  Future<PreparedRegistrationDocument> prepare(
    SelectedRegistrationDocument document,
  ) async {
    final file = File(document.filePath);
    if (!await file.exists()) {
      throw StateError('Selected registration document could not be found.');
    }

    final originalBytes = await file.readAsBytes();
    final contentType = document.contentType.trim().toLowerCase();
    final canCompress =
        originalBytes.length > _compressionThresholdBytes &&
        (contentType == 'image/jpeg' || contentType == 'image/png');
    if (!canCompress) {
      return PreparedRegistrationDocument(
        bytes: originalBytes,
        fileName: document.fileName,
        contentType: contentType,
        originalByteLength: originalBytes.length,
      );
    }

    try {
      final compressed = await _compressImage(document.filePath);
      if (compressed == null ||
          compressed.isEmpty ||
          compressed.length >= originalBytes.length) {
        return PreparedRegistrationDocument(
          bytes: originalBytes,
          fileName: document.fileName,
          contentType: contentType,
          originalByteLength: originalBytes.length,
        );
      }
      return PreparedRegistrationDocument(
        bytes: compressed,
        fileName: _jpegFileName(document.fileName),
        contentType: 'image/jpeg',
        originalByteLength: originalBytes.length,
      );
    } catch (_) {
      return PreparedRegistrationDocument(
        bytes: originalBytes,
        fileName: document.fileName,
        contentType: contentType,
        originalByteLength: originalBytes.length,
      );
    }
  }

  static Future<Uint8List?> _compressRegistrationImage(String path) {
    return FlutterImageCompress.compressWithFile(
      path,
      minWidth: 1920,
      minHeight: 1920,
      quality: 82,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
  }

  static String _jpegFileName(String originalName) {
    final trimmed = originalName.trim();
    final extensionIndex = trimmed.lastIndexOf('.');
    final base = extensionIndex > 0
        ? trimmed.substring(0, extensionIndex)
        : trimmed.isEmpty
        ? 'registration-document'
        : trimmed;
    return '$base-optimized.jpg';
  }
}

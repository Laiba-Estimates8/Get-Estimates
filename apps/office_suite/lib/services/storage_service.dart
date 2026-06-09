import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

/// Handles file uploads to Firebase Storage.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a file (bytes) to [path] in Firebase Storage and returns
  /// the public download URL.
  Future<String> uploadFile({
    required String path,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final ref = _storage.ref().child(path);
    final meta = SettableMetadata(contentType: mimeType);
    await ref.putData(bytes, meta);
    return await ref.getDownloadURL();
  }

  /// Uploads a task attachment and returns the download URL.
  /// [taskId] - Firestore task document ID.
  /// [fileName] - original file name.
  /// [bytes] - raw file bytes.
  /// [mimeType] - MIME type (e.g. 'image/jpeg', 'application/pdf').
  Future<String> uploadTaskAttachment({
    required String taskId,
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'tasks/$taskId/attachments/${ts}_$fileName';
    return uploadFile(path: path, bytes: bytes, mimeType: mimeType);
  }

  /// Uploads a quotation document and returns the download URL.
  Future<String> uploadQuotation({
    required String taskId,
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/pdf',
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'tasks/$taskId/quotations/${ts}_$fileName';
    return uploadFile(path: path, bytes: bytes, mimeType: mimeType);
  }

  Future<String> uploadDailyTaskAttachment({
    required String userId,
    required String submissionId,
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'daily_tasks/$userId/$submissionId/${ts}_$fileName';
    return uploadFile(path: path, bytes: bytes, mimeType: mimeType);
  }
}

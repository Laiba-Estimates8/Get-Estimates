import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/auth/data/datasources/registration_document_upload_preparer.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporaryDirectory;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'registration-upload-preparer-',
    );
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  test('keeps small registration images unchanged', () async {
    final file = File('${temporaryDirectory.path}/small.jpg');
    final original = Uint8List.fromList(List<int>.filled(1024, 7));
    await file.writeAsBytes(original);
    var compressorCalled = false;
    final preparer = RegistrationDocumentUploadPreparer(
      compressImage: (_) async {
        compressorCalled = true;
        return Uint8List(0);
      },
    );

    final prepared = await preparer.prepare(
      SelectedRegistrationDocument(
        filePath: file.path,
        fileName: 'small.jpg',
        byteLength: original.length,
        contentType: 'image/jpeg',
      ),
    );

    expect(compressorCalled, isFalse);
    expect(prepared.bytes, original);
    expect(prepared.fileName, 'small.jpg');
    expect(prepared.contentType, 'image/jpeg');
  });

  test('uses a smaller JPEG payload for a large image', () async {
    final file = File('${temporaryDirectory.path}/large.png');
    final original = Uint8List(1024 * 1024 + 1);
    final compressed = Uint8List.fromList(List<int>.filled(256 * 1024, 9));
    await file.writeAsBytes(original);
    final preparer = RegistrationDocumentUploadPreparer(
      compressImage: (_) async => compressed,
    );

    final prepared = await preparer.prepare(
      SelectedRegistrationDocument(
        filePath: file.path,
        fileName: 'company registration.png',
        byteLength: original.length,
        contentType: 'image/png',
      ),
    );

    expect(prepared.bytes, compressed);
    expect(prepared.fileName, 'company registration-optimized.jpg');
    expect(prepared.contentType, 'image/jpeg');
    expect(prepared.wasCompressed, isTrue);
  });

  test('keeps PDFs unchanged even when they are large', () async {
    final file = File('${temporaryDirectory.path}/license.pdf');
    final original = Uint8List(1024 * 1024 + 1);
    await file.writeAsBytes(original);
    var compressorCalled = false;
    final preparer = RegistrationDocumentUploadPreparer(
      compressImage: (_) async {
        compressorCalled = true;
        return Uint8List(0);
      },
    );

    final prepared = await preparer.prepare(
      SelectedRegistrationDocument(
        filePath: file.path,
        fileName: 'license.pdf',
        byteLength: original.length,
        contentType: 'application/pdf',
      ),
    );

    expect(compressorCalled, isFalse);
    expect(prepared.bytes.length, original.length);
    expect(prepared.contentType, 'application/pdf');
  });
}

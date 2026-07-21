import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ValidateVerificationLicenseUseCase', () {
    final useCase = ValidateVerificationLicenseUseCase();

    test('accepts pdf, jpg, and png documents within size limit', () {
      final pdfResult = useCase(
        filePath: 'registration.pdf',
        fileName: 'registration.pdf',
        byteLength: 1024,
      );
      final pngResult = useCase(
        filePath: 'license.png',
        fileName: 'license.png',
        byteLength: 1024,
      );
      final jpgResult = useCase(
        filePath: 'license.jpg',
        fileName: 'license.jpg',
        byteLength: 1024,
      );

      expect(pdfResult, isA<Success>());
      expect(pngResult, isA<Success>());
      expect(jpgResult, isA<Success>());
    });

    test('rejects unsupported file extensions', () {
      final result = useCase(
        filePath: 'license.docx',
        fileName: 'license.docx',
        byteLength: 1024,
      );

      expect(result, isA<ResultFailure>());
      final failure = result as ResultFailure;
      expect(failure.error, isA<AuthFailure>());
      expect(failure.error.message, 'Please select a PDF, JPG, or PNG file.');
    });

    test('rejects registration documents larger than 5 MB', () {
      final result = useCase(
        filePath: 'license.jpg',
        fileName: 'license.jpg',
        byteLength: ValidateVerificationLicenseUseCase.maxLicenseBytes + 1,
      );

      expect(result, isA<ResultFailure>());
      final failure = result as ResultFailure;
      expect(
        failure.error.message,
        'Each registration document must be 5 MB or smaller.',
      );
    });
  });
}

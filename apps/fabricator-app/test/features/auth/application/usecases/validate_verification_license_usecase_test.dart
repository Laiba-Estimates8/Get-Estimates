import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ValidateVerificationLicenseUseCase', () {
    final useCase = ValidateVerificationLicenseUseCase();

    test('accepts jpg and png licenses within size limit', () {
      final result = useCase(
        filePath: 'license.png',
        fileName: 'license.png',
        byteLength: 1024,
      );

      expect(result, isA<Success>());
    });

    test('rejects unsupported file extensions', () {
      final result = useCase(
        filePath: 'license.pdf',
        fileName: 'license.pdf',
        byteLength: 1024,
      );

      expect(result, isA<ResultFailure>());
      final failure = result as ResultFailure;
      expect(failure.error, isA<AuthFailure>());
      expect(failure.error.message, 'Please select a JPG or PNG image.');
    });

    test('rejects licenses larger than 5 MB', () {
      final result = useCase(
        filePath: 'license.jpg',
        fileName: 'license.jpg',
        byteLength: ValidateVerificationLicenseUseCase.maxLicenseBytes + 1,
      );

      expect(result, isA<ResultFailure>());
      final failure = result as ResultFailure;
      expect(failure.error.message, 'Company license must be 5 MB or smaller.');
    });
  });
}

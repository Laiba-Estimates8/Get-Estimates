import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/selected_verification_license.dart';

class ValidateVerificationLicenseUseCase {
  static const maxLicenseBytes = 5 * 1024 * 1024;

  Result<SelectedVerificationLicense> call({
    required String filePath,
    required String fileName,
    required int byteLength,
  }) {
    final normalizedName = fileName.trim();
    final extension = normalizedName.contains('.')
        ? normalizedName.split('.').last.toLowerCase()
        : '';
    final isAllowed =
        extension == 'jpg' ||
        extension == 'jpeg' ||
        extension == 'png' ||
        extension == 'pdf';
    if (!isAllowed) {
      return const ResultFailure<SelectedVerificationLicense>(
        AuthFailure('Please select a PDF, JPG, or PNG file.'),
      );
    }

    if (byteLength > maxLicenseBytes) {
      return const ResultFailure<SelectedVerificationLicense>(
        AuthFailure('Each registration document must be 5 MB or smaller.'),
      );
    }

    return Success(
      SelectedVerificationLicense(
        filePath: filePath,
        fileName: normalizedName,
        byteLength: byteLength,
      ),
    );
  }
}

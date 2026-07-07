import 'package:app/core/services/app_error_monitoring.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

class CheckoutPaymentProofErrorReporter {
  const CheckoutPaymentProofErrorReporter._();

  static Future<void> reportSubmissionFailure({
    required Object error,
    required StackTrace stackTrace,
    required bool hasSelectedProof,
    required int itemCount,
  }) {
    return reportAppError(
      screenName: 'HomeOwnerCheckoutPaymentProofPage',
      operation: 'submitPaymentProof',
      errorCategory: 'PaymentProofSubmissionError',
      message: 'Payment proof submission failed',
      error: error,
      stackTrace: stackTrace,
      severity: ErrorSeverity.high,
      context: {'hasSelectedProof': hasSelectedProof, 'itemCount': itemCount},
    );
  }
}

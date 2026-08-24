/// Official payment destination shown to homeowners for bank-transfer payments.
///
/// Keep this data in one place so checkout and exported estimates never show
/// different account information.
final class CompanyPaymentDetails {
  CompanyPaymentDetails._();

  static const bankName = 'United Bank Limited';
  static const accountTitle = 'GET ESTIMATES (SMC-PRIVATE) LIMITED';
  static const accountNumber = '388646632';
  static const iban = 'PK26 UNIL 0109 0003 8864 6632';
  static const instructions =
      'Pay the selected amount to the official account below, upload a clear '
      'screenshot, and wait for office review.';
}

import 'package:flutter/foundation.dart';

const debugArchitectTestPhone = '+923332345678';
const debugArchitectTestOtp = '123456';

bool isDebugArchitectTestPhone(String phoneNumber) {
  if (!kDebugMode) return false;
  final normalized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
  return normalized == debugArchitectTestPhone ||
      normalized == debugArchitectTestPhone.substring(1);
}

bool isDebugArchitectTestCredential({
  required String phoneNumber,
  required String otp,
}) {
  return isDebugArchitectTestPhone(phoneNumber) &&
      otp.trim() == debugArchitectTestOtp;
}

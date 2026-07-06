class OtpChannelEntryOptions {
  const OtpChannelEntryOptions._();

  static const bool enableWhatsappOtp = true;
  static const bool enablePhoneOtp = true;

  // When false, disabled channels still render but stay non-interactive.
  static const bool hideDisabledChannels = false;

  static bool get showWhatsappButton =>
      enableWhatsappOtp || !hideDisabledChannels;

  static bool get showPhoneButton => enablePhoneOtp || !hideDisabledChannels;
}

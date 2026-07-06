class OtpChannelEntryOptions {
  const OtpChannelEntryOptions._();

  static const bool enableWhatsappOtp = true;
  static const bool enablePhoneOtp = true;
  static const bool hideDisabledChannels = false;

  static bool get showWhatsappButton =>
      enableWhatsappOtp || !hideDisabledChannels;

  static bool get showPhoneButton => enablePhoneOtp || !hideDisabledChannels;
}

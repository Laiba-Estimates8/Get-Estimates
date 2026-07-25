class OtpChannelEntryOptions {
  const OtpChannelEntryOptions._();

  static const bool enableWhatsappOtp = true;
  static const bool enablePhoneOtp = false;

  static const bool hideDisabledChannels = true;

  static bool get showWhatsappButton =>
      enableWhatsappOtp || !hideDisabledChannels;

  static bool get showPhoneButton => enablePhoneOtp || !hideDisabledChannels;
}

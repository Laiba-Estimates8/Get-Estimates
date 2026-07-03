class PhoneEntryRouteContext {
  const PhoneEntryRouteContext({
    this.flowKind = 'phone-signup',
    this.restoredPendingPhoneAuth = false,
    this.phoneNumber = '',
  });

  final String flowKind;
  final bool restoredPendingPhoneAuth;
  final String phoneNumber;
}

class AuthSessionUser {
  const AuthSessionUser({required this.uid, this.providerIds = const []});

  final String uid;
  final List<String> providerIds;
}

class AuthPhoneCredential {
  const AuthPhoneCredential(this.nativeCredential);

  final Object nativeCredential;
}

typedef AuthPhoneVerificationCompleted =
    Future<void> Function(AuthPhoneCredential credential);
typedef AuthPhoneVerificationFailed = void Function(Object error);
typedef AuthPhoneCodeSent =
    void Function(String verificationId, int? forceResendingToken);
typedef AuthPhoneCodeAutoRetrievalTimeout =
    void Function(String verificationId);

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

enum SocialAuthProvider { google, apple }

class SocialAuthResult {
  const SocialAuthResult({required this.user, required this.isNewUser});

  final User user;
  final bool isNewUser;
}

class SocialAuthService {
  SocialAuthService._();

  static final SocialAuthService instance = SocialAuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // google_sign_in 7.x: initialize() must be called exactly once.
  // We track it here so the service can be self-initializing.
  static bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    // On Android the client ID comes from google-services.json; no explicit
    // clientId is needed. On iOS it comes from GoogleService-Info.plist.
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }

  Future<SocialAuthResult?> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    // google_sign_in 7.x: use authenticate() — the singleton replaces GoogleSignIn().
    // authentication is now a sync getter that returns only idToken.
    // accessToken is available separately via authorizationClient if needed.
    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final result = await _auth.signInWithCredential(credential);
    return SocialAuthResult(
      user: result.user!,
      isNewUser: result.additionalUserInfo?.isNewUser ?? false,
    );
  }

  Future<SocialAuthResult?> signInWithApple() async {
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      accessToken: appleCredential.authorizationCode,
    );

    final result = await _auth.signInWithCredential(oauthCredential);
    return SocialAuthResult(
      user: result.user!,
      isNewUser: result.additionalUserInfo?.isNewUser ?? false,
    );
  }
}

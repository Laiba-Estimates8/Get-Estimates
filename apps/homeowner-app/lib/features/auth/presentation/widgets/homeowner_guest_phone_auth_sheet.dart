import 'dart:async' show unawaited;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/homeowner_auth_gate.dart';
import 'package:app/core/auth/homeowner_otp_auth_flow.dart';
import 'package:app/core/auth/otp_auth_resolution.dart';
import 'package:app/core/auth/otp_auth_resolution_messages.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_profile_completion_sheet.dart';
import 'package:app/features/auth/presentation/widgets/pakistan_phone_formatter.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/legal_dialog.dart';
import 'package:app/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomeownerGuestPhoneAuthSheet extends StatefulWidget {
  const HomeownerGuestPhoneAuthSheet({
    super.key,
    required this.hostContext,
    required this.title,
    required this.message,
  });

  final BuildContext hostContext;
  final String title;
  final String message;

  @override
  State<HomeownerGuestPhoneAuthSheet> createState() =>
      _HomeownerGuestPhoneAuthSheetState();
}

class _HomeownerGuestPhoneAuthSheetState
    extends State<HomeownerGuestPhoneAuthSheet>
    with WidgetsBindingObserver {
  static const String _kInitialVerificationMessage =
      'Please wait while we confirm this app installation. '
      'A secure verification window may open if Google needs an extra check.';
  static const String _kExternalVerificationMessage =
      'Complete the secure verification window, then return here. '
      'We will continue automatically as soon as Google responds.';
  static const String _kReturnedVerificationMessage =
      'Welcome back. We are still waiting for Google to finish the secure app check.';

  final AuthenticationRepository _authRepository =
      AuthenticationRepository.instance;
  final TextEditingController _phoneController = TextEditingController();
  final PakistanPhoneFormatter _phoneFormatter = PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();

  bool _hasAcceptedTerms = true;
  bool _isLoading = false;
  String _error = '';

  String get _rawPhone =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
  bool get _canSend =>
      _rawPhone.length == 10 && _hasAcceptedTerms && !_isLoading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phoneController.dispose();
    _verificationDialog.disposeController();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (_verificationDialog.isVerifying) {
      if (state == AppLifecycleState.inactive ||
          state == AppLifecycleState.paused) {
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        _verificationDialog.updateVerifyingMessage(
          message: _kReturnedVerificationMessage,
        );
      }
    }
    if (state == AppLifecycleState.resumed &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  Future<void> _showVerifyingDialog() {
    return _verificationDialog.showVerifying(
      context,
      title: 'Checking your app…',
      message: _kInitialVerificationMessage,
    );
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  Future<void> _handleExistingAccountSuccess(
    OtpAuthResolution resolution,
  ) async {
    await LocalStorageService.instance.clearPendingPhoneAuth();
    await LocalStorageService.instance.setIsLoggedIn(true);
    if (!mounted) return;
    unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
    await _verificationDialog.showSuccess(
      context,
      message:
          resolution.status == OtpAuthResolutionStatus.legacyMigrationCompleted
          ? 'We found your existing account and signed you in.'
          : 'Your sign-in was successful.',
    );
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    Navigator.of(context).pop(true);
    if (!widget.hostContext.mounted) return;
    await HomeownerAuthGate.completeAuthAndResume(widget.hostContext);
  }

  Future<void> _handleMissingAccountFlow(String phoneNumber) async {
    await LocalStorageService.instance.clearPendingPhoneAuth();
    if (!mounted) return;
    final draft = await HomeownerGuestProfileCompletionSheet.show(
      context,
      phoneNumber: phoneNumber,
    );
    if (draft == null) {
      await _authRepository.discardCurrentPhoneAuthSession();
      await LocalStorageService.instance.setIsLoggedIn(false);
      if (!mounted) return;
      Navigator.of(context).pop(false);
      return;
    }

    try {
      final resolution = await _authRepository.finalizeOtpAuth(
        OtpAuthFinalizeRequest(
          flow: HomeownerOtpAuthFlow.signup,
          phoneE164: phoneNumber,
          signupDraft: draft,
        ),
      );
      if (!mounted) return;
      switch (resolution.status) {
        case OtpAuthResolutionStatus.signupCreated:
        case OtpAuthResolutionStatus.legacyMigrationCompleted:
        case OtpAuthResolutionStatus.signinSuccess:
          await LocalStorageService.instance.setIsLoggedIn(true);
          if (!mounted) return;
          unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
          await _verificationDialog.showSuccess(
            context,
            message: 'Your account has been created successfully.',
          );
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          if (!mounted) return;
          Navigator.of(context).pop(true);
          if (!widget.hostContext.mounted) return;
          await HomeownerAuthGate.completeAuthAndResume(widget.hostContext);
          return;
        case OtpAuthResolutionStatus.signupPhoneExists:
        case OtpAuthResolutionStatus.phoneConflict:
        case OtpAuthResolutionStatus.signinNoAccount:
        case OtpAuthResolutionStatus.legacyMigrationRequired:
          await _authRepository.discardCurrentPhoneAuthSession();
          await LocalStorageService.instance.setIsLoggedIn(false);
          if (!mounted) return;
          await AppMessagePopup.show(
            context,
            message: friendlyOtpResolutionMessage(resolution),
            isError: true,
          );
          return;
      }
    } on FirebaseAuthException catch (error) {
      await _authRepository.discardCurrentPhoneAuthSession();
      await LocalStorageService.instance.setIsLoggedIn(false);
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: error.message ?? 'Could not create your account.',
        isError: true,
      );
    }
  }

  Future<void> _handleSigninResolution({
    required OtpAuthResolution resolution,
    required String phoneNumber,
  }) async {
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
      case OtpAuthResolutionStatus.signupCreated:
        await _handleExistingAccountSuccess(resolution);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await _handleMissingAccountFlow(phoneNumber);
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        await _authRepository.discardCurrentPhoneAuthSession();
        if (!mounted) return;
        await AppMessagePopup.show(
          context,
          message: friendlyOtpResolutionMessage(resolution),
          isError: true,
        );
        return;
    }
  }

  Future<void> _navigateToOtpVerification({
    required String phoneNumber,
    required String verificationId,
  }) async {
    Navigator.of(context).pop(true);
    if (!widget.hostContext.mounted) return;
    Navigator.of(widget.hostContext).pushReplacementNamed(
      AppRouter.loginSignupFiveOtpVerification,
      arguments: {
        'verificationId': verificationId,
        'phoneNumber': phoneNumber,
        'flow': HomeownerOtpAuthFlow.signin.value,
        'allowProfileCompletion': true,
      },
    );
  }

  Future<void> _submitPhone() async {
    if (!_canSend) return;
    final phoneNumber = '+92$_rawPhone';
    setState(() {
      _isLoading = true;
      _error = '';
    });
    FocusScope.of(context).unfocus();
    await LocalStorageService.instance.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: HomeownerOtpAuthFlow.signin.value,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
    );
    if (!mounted) return;
    await _showVerifyingDialog();

    try {
      final stopwatch = Stopwatch()..start();
      logVerifyPhoneNumberRequest('guest_auth_sheet_get_otp', phoneNumber);
      logPhoneAuthAttemptContext(
        phase: 'guest_auth_sheet_get_otp',
        phoneNumber: phoneNumber,
        flow: HomeownerOtpAuthFlow.signin.value,
        currentUser: _authRepository.currentUser,
      );
      await _authRepository.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          logPhoneAuthCallback(
            'guest_auth_sheet.verifyPhoneNumber(verificationCompleted)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          try {
            await _authRepository.signInWithPhoneCredential(credential);
            final resolution = await _authRepository.finalizeOtpAuth(
              OtpAuthFinalizeRequest(
                flow: HomeownerOtpAuthFlow.signin,
                phoneE164: phoneNumber,
                allowProfileCompletion: true,
              ),
            );
            if (!mounted) return;
            setState(() => _isLoading = false);
            await _handleSigninResolution(
              resolution: resolution,
              phoneNumber: phoneNumber,
            );
          } catch (error, stackTrace) {
            if (!mounted) return;
            if (error is FirebaseAuthException) {
              logPhoneAuthException(
                'guest_auth_sheet.verifyPhoneNumber(verificationCompleted)',
                error,
                stackTrace: stackTrace,
              );
            }
            setState(() => _isLoading = false);
            await _showVerificationFailure(
              error: error is FirebaseAuthException ? error : null,
            );
          }
        },
        verificationFailed: (FirebaseAuthException error) async {
          logPhoneAuthCallback(
            'guest_auth_sheet.verifyPhoneNumber(verificationFailed)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (error.code == 'missing-recaptcha-token') {
            logPhoneAuthAttemptContext(
              phase: 'guest_auth_sheet_missing_recaptcha_token',
              phoneNumber: phoneNumber,
              flow: HomeownerOtpAuthFlow.signin.value,
              currentUser: _authRepository.currentUser,
            );
          }
          if (!mounted) return;
          await LocalStorageService.instance.clearPendingPhoneAuth();
          logPhoneAuthException(
            'guest_auth_sheet.verifyPhoneNumber(verificationFailed)',
            error,
            stackTrace: StackTrace.current,
          );
          setState(() => _isLoading = false);
          await _showVerificationFailure(error: error);
        },
        codeSent: (String verificationId, int? resendToken) async {
          await LocalStorageService.instance
              .updatePendingPhoneAuthVerificationId(verificationId);
          logPhoneAuthCallback(
            'guest_auth_sheet.verifyPhoneNumber(codeSent)',
            elapsedMs: stopwatch.elapsedMilliseconds,
            verificationId: verificationId,
            resendToken: resendToken,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          await _verificationDialog.showSuccess(
            context,
            message: 'We sent an OTP to your phone number.',
          );
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          if (!mounted) return;
          await _navigateToOtpVerification(
            phoneNumber: phoneNumber,
            verificationId: verificationId,
          );
        },
        codeAutoRetrievalTimeout: (_) async {
          logPhoneAuthCallback(
            'guest_auth_sheet.verifyPhoneNumber(codeAutoRetrievalTimeout)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          if (_verificationDialog.state == PhoneVerificationUiState.verifying) {
            await _showVerificationFailure();
          }
        },
      );
    } catch (error, stackTrace) {
      if (!mounted) return;
      await LocalStorageService.instance.clearPendingPhoneAuth();
      if (error is FirebaseAuthException) {
        logPhoneAuthException(
          'guest_auth_sheet.verifyPhoneNumber(outerCatch)',
          error,
          stackTrace: stackTrace,
        );
      }
      setState(() => _isLoading = false);
      await _showVerificationFailure(
        error: error is FirebaseAuthException ? error : null,
      );
    }
  }

  Future<void> _showVerificationFailure({FirebaseAuthException? error}) async {
    if (!mounted) return;
    await _verificationDialog.showFailure(
      context,
      title: 'Verification failed',
      message: error == null
          ? 'We could not verify this app installation. Please try again.'
          : friendlyPhoneAuthVerificationMessage(error),
      onRetry: () async {
        if (!mounted) return;
        await _submitPhone();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181818) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  widget.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : const Color(0xFF5B6472),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    _phoneFormatter,
                  ],
                  onChanged: (_) {
                    if (_error.isNotEmpty) {
                      setState(() => _error = '');
                    } else {
                      setState(() {});
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Phone number',
                    prefixText: '+92 ',
                    hintText: '300-0000-000',
                    border: const OutlineInputBorder(),
                    errorText: _error.isEmpty ? null : _error,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _hasAcceptedTerms,
                      onChanged: (value) {
                        setState(() => _hasAcceptedTerms = value ?? false);
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text:
                                    'By continuing with phone OTP, you agree to our ',
                              ),
                              TextSpan(
                                text: 'Terms Conditions',
                                style: const TextStyle(
                                  color: Color(0xFF2F7C5C),
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _showLegalDialog('Terms Conditions'),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(
                                  color: Color(0xFF2F7C5C),
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _showLegalDialog('Privacy Policy'),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF5B6472),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _canSend ? _submitPhone : null,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : const Text('Continue with OTP'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Not now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

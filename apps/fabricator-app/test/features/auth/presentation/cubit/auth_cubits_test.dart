import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/models/phone_verification_flow_result.dart';
import 'package:app/features/auth/application/usecases/resend_phone_otp_usecase.dart';
import 'package:app/features/auth/application/usecases/restore_pending_phone_auth_usecase.dart';
import 'package:app/features/auth/application/usecases/start_phone_verification_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_otp_verification_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_sign_in_usecase.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/clear_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:app/features/auth/presentation/cubit/auth_sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/fabricator_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubmitSignInUseCase extends Mock implements SubmitSignInUseCase {}

class _MockLoadAuthSignUpDraftUseCase extends Mock
    implements LoadAuthSignUpDraftUseCase {}

class _MockStartPhoneVerificationUseCase extends Mock
    implements StartPhoneVerificationUseCase {}

class _MockRestorePendingPhoneAuthUseCase extends Mock
    implements RestorePendingPhoneAuthUseCase {}

class _MockClearPendingPhoneVerificationUseCase extends Mock
    implements ClearPendingPhoneVerificationUseCase {}

class _MockSubmitOtpVerificationUseCase extends Mock
    implements SubmitOtpVerificationUseCase {}

class _MockResendPhoneOtpUseCase extends Mock
    implements ResendPhoneOtpUseCase {}

class _MockSubmitFabricatorVerificationUseCase extends Mock
    implements SubmitFabricatorVerificationUseCase {}

class _MockClearFabricatorVerificationDraftUseCase extends Mock
    implements ClearFabricatorVerificationDraftUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(const AuthSignUpDraft());
    registerFallbackValue(
      const FabricatorVerificationSubmission(
        companyName: '',
        companyPersonName: '',
        ntnNumber: '',
        workCategoryCode: '',
        contactPersonName: '',
        contactPersonMobileNumber: '',
        businessLocation: '',
        licenseFilePath: '',
        licenseFileName: '',
      ),
    );
  });

  group('AuthSignInCubit', () {
    test('emits success navigation on completed sign-in', () async {
      final useCase = _MockSubmitSignInUseCase();
      when(
        () => useCase(
          tenDigitLocalPhone: any(named: 'tenDigitLocalPhone'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async =>
            const Success(AuthNavigationResult(routeName: '/fabricator-home')),
      );

      final cubit = AuthSignInCubit(useCase);
      cubit
        ..updatePhoneInput('3001112233')
        ..updatePassword('secret');
      await cubit.signIn();

      expect(cubit.state.status, AuthSignInStatus.success);
      expect(cubit.state.navigation?.routeName, '/fabricator-home');
      await cubit.close();
    });
  });

  group('PhoneEntryCubit', () {
    test('loads draft name and emits OTP navigation after sendOtp', () async {
      final loadDraft = _MockLoadAuthSignUpDraftUseCase();
      final startPhoneVerification = _MockStartPhoneVerificationUseCase();
      final restorePending = _MockRestorePendingPhoneAuthUseCase();
      final clearPending = _MockClearPendingPhoneVerificationUseCase();
      when(() => loadDraft()).thenReturn(
        const AuthSignUpDraft(fullName: 'Ali Fabricator', password: 'secret'),
      );
      when(
        () => startPhoneVerification(
          phoneNumber: any(named: 'phoneNumber'),
          flow: any(named: 'flow'),
          draft: any(named: 'draft'),
        ),
      ).thenAnswer(
        (_) async => const Success(
          PhoneVerificationFlowResult(
            message: 'Continue with the OTP we sent to your phone.',
            navigation: AuthNavigationResult(
              routeName: '/login-signup-5-otp-verification',
            ),
          ),
        ),
      );

      final cubit = PhoneEntryCubit(
        loadDraft,
        startPhoneVerification,
        restorePending,
        clearPending,
      );
      cubit
        ..initialize(flowKind: 'phone-signup')
        ..updatePhoneInput('3001112233')
        ..setAgreed(true);
      await cubit.sendOtp();

      expect(cubit.state.fullName, 'Ali Fabricator');
      expect(cubit.state.status, PhoneEntryStatus.codeSent);
      expect(
        cubit.state.navigation?.routeName,
        '/login-signup-5-otp-verification',
      );
      await cubit.close();
    });

    test(
      'editing the phone clears pending OTP state without sending',
      () async {
        final loadDraft = _MockLoadAuthSignUpDraftUseCase();
        final startPhoneVerification = _MockStartPhoneVerificationUseCase();
        final restorePending = _MockRestorePendingPhoneAuthUseCase();
        final clearPending = _MockClearPendingPhoneVerificationUseCase();
        when(() => loadDraft()).thenReturn(const AuthSignUpDraft());
        when(() => clearPending()).thenAnswer((_) async {});

        final cubit = PhoneEntryCubit(
          loadDraft,
          startPhoneVerification,
          restorePending,
          clearPending,
        );
        cubit
          ..initialize(initialPhoneNumber: '3001112233')
          ..setAgreed(true);

        await cubit.editPhoneNumber();

        verify(() => clearPending()).called(1);
        verifyNever(
          () => startPhoneVerification(
            phoneNumber: any(named: 'phoneNumber'),
            flow: any(named: 'flow'),
            draft: any(named: 'draft'),
          ),
        );
        expect(cubit.state.status, PhoneEntryStatus.idle);
        expect(cubit.state.phoneDigits, '3001112233');
        await cubit.close();
      },
    );
  });

  group('OtpVerificationCubit', () {
    test('emits failure message when OTP submission fails', () async {
      final loadDraft = _MockLoadAuthSignUpDraftUseCase();
      final submitOtp = _MockSubmitOtpVerificationUseCase();
      final resendOtp = _MockResendPhoneOtpUseCase();
      when(() => loadDraft()).thenReturn(const AuthSignUpDraft(password: 'pw'));
      when(
        () => submitOtp(
          verificationId: any(named: 'verificationId'),
          smsCode: any(named: 'smsCode'),
          phoneNumber: any(named: 'phoneNumber'),
          draft: any(named: 'draft'),
          fullNameOverride: any(named: 'fullNameOverride'),
          flow: any(named: 'flow'),
          channel: any(named: 'channel'),
          sessionId: any(named: 'sessionId'),
          allowGuestProfileCompletion: any(
            named: 'allowGuestProfileCompletion',
          ),
        ),
      ).thenAnswer(
        (_) async => const ResultFailure<AuthNavigationResult>(
          AuthFailure('Incorrect OTP.'),
        ),
      );

      final cubit = OtpVerificationCubit(loadDraft, submitOtp, resendOtp);
      cubit
        ..initialize(
          verificationId: 'verification-id',
          sessionId: 'session-id',
          channel: 'whatsapp',
          phoneNumber: '+923001112233',
        )
        ..updateOtpCode('123456');
      await cubit.verifyOtp();

      expect(cubit.state.status, OtpVerificationStatus.failure);
      expect(cubit.state.errorMessage, 'Incorrect OTP.');
      await cubit.close();
    });

    test('abandoning OTP clears the active session and code', () async {
      final loadDraft = _MockLoadAuthSignUpDraftUseCase();
      final submitOtp = _MockSubmitOtpVerificationUseCase();
      final resendOtp = _MockResendPhoneOtpUseCase();
      final cubit = OtpVerificationCubit(loadDraft, submitOtp, resendOtp)
        ..initialize(
          verificationId: 'verification-id',
          sessionId: 'session-id',
          phoneNumber: '+923001112233',
        )
        ..updateOtpCode('123456');

      cubit.abandonSession();

      expect(cubit.state.status, OtpVerificationStatus.idle);
      expect(cubit.state.otpCode, isEmpty);
      expect(cubit.state.verificationId, isNull);
      expect(cubit.state.sessionId, isNull);
      expect(cubit.state.phoneNumber, isEmpty);
      expect(cubit.state.secondsRemaining, 0);
      await cubit.close();
    });
  });

  group('FabricatorVerificationCubit', () {
    test('emits success after verification submission completes', () async {
      final submitVerification = _MockSubmitFabricatorVerificationUseCase();
      final clearDraft = _MockClearFabricatorVerificationDraftUseCase();
      when(() => submitVerification(any())).thenAnswer((_) async {});
      when(() => clearDraft()).thenAnswer((_) async {});

      final cubit = FabricatorVerificationCubit(
        submitVerification,
        ValidateVerificationLicenseUseCase(),
        clearDraft: clearDraft,
      );
      await cubit.submit(
        const FabricatorVerificationSubmission(
          companyName: 'Ali Metals',
          companyPersonName: 'Ali',
          ntnNumber: '12345',
          workCategoryCode: 'FWC-1',
          contactPersonName: 'Ali',
          contactPersonMobileNumber: '+923001112233',
          businessLocation: 'Lahore',
          licenseFilePath: 'license.png',
          licenseFileName: 'license.png',
        ),
      );

      expect(cubit.state.status, FabricatorVerificationStatus.success);
      await cubit.close();
    });
  });
}

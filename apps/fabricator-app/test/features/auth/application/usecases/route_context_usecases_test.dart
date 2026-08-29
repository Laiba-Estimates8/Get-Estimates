import 'package:app/features/auth/application/usecases/resolve_otp_verification_route_context_usecase.dart';
import 'package:app/features/auth/application/usecases/resolve_phone_entry_route_context_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResolvePhoneEntryRouteContextUseCase', () {
    final useCase = ResolvePhoneEntryRouteContextUseCase();

    test('maps phone entry route payload into typed context', () {
      final context = useCase(const <String, dynamic>{
        'flow': 'sign-in',
        'restoredPhoneAuth': true,
        'phoneNumber': '+923001112233',
      });

      expect(context.flowKind, 'sign-in');
      expect(context.restoredPendingPhoneAuth, isTrue);
      expect(context.phoneNumber, '+923001112233');
    });

    test('falls back to default phone flow for missing payload', () {
      final context = useCase(null);

      expect(context.flowKind, 'phone-signup');
      expect(context.restoredPendingPhoneAuth, isFalse);
      expect(context.phoneNumber, isEmpty);
    });
  });

  group('ResolveOtpVerificationRouteContextUseCase', () {
    final useCase = ResolveOtpVerificationRouteContextUseCase();

    test('maps otp route payload into typed context', () {
      final context = useCase(const <String, dynamic>{
        'verificationId': 'verification-id',
        'sessionId': 'session-id',
        'phoneNumber': '+923001112233',
        'flow': 'phone-signup',
        'fullName': 'Ali Fabricator',
        'channel': 'whatsapp',
        'cooldownSeconds': 60,
        'phoneFallbackUnlocked': false,
        'restoredPending': true,
      });

      expect(context.verificationId, 'verification-id');
      expect(context.sessionId, 'session-id');
      expect(context.phoneNumber, '+923001112233');
      expect(context.flow, 'phone-signup');
      expect(context.fullName, 'Ali Fabricator');
      expect(context.channel, 'whatsapp');
      expect(context.cooldownSeconds, 60);
      expect(context.phoneFallbackUnlocked, isFalse);
      expect(context.restoredPending, isTrue);
    });

    test('falls back to default otp flow values', () {
      final context = useCase(const <String, dynamic>{});

      expect(context.verificationId, isNull);
      expect(context.sessionId, isNull);
      expect(context.phoneNumber, isEmpty);
      expect(context.flow, 'phone-signup');
      expect(context.fullName, isEmpty);
      expect(context.channel, 'whatsapp');
      expect(context.cooldownSeconds, 60);
      expect(context.phoneFallbackUnlocked, isFalse);
      expect(context.restoredPending, isFalse);
    });
  });
}

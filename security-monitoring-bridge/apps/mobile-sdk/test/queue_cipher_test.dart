import 'package:error_monitoring_sdk/src/storage/queue_cipher.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QueueCipher', () {
    final key = List<int>.generate(32, (index) => index);

    test('round trips an encrypted monitoring payload', () async {
      final cipher = QueueCipher.forTesting(key);
      const payload = '{"message":"redacted error","userId":"sha256:test"}';

      final encrypted = await cipher.encrypt(payload, recordId: 'event-1');
      final decrypted = await cipher.decrypt(encrypted, recordId: 'event-1');

      expect(encrypted, isNot(contains('redacted error')));
      expect(decrypted, payload);
    });

    test('binds ciphertext to its queue record id', () async {
      final cipher = QueueCipher.forTesting(key);
      final encrypted = await cipher.encrypt('payload', recordId: 'event-1');

      expect(
        () => cipher.decrypt(encrypted, recordId: 'event-2'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });
  });
}

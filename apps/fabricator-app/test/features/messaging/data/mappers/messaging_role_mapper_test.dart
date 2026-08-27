import 'package:app/features/messaging/data/mappers/messaging_role_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('allows signed-in Architect accounts to use provider support', () {
    expect(isMessagingFabricatorAllowed(const {'role': 'architect'}), isTrue);
  });

  test('continues allowing Fabricator accounts', () {
    expect(isMessagingFabricatorAllowed(const {'role': 'fabricator'}), isTrue);
  });

  test('rejects unrelated roles', () {
    expect(isMessagingFabricatorAllowed(const {'role': 'homeowner'}), isFalse);
  });
}

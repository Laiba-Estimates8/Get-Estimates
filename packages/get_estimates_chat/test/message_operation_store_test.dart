import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get_estimates_chat/get_estimates_chat.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'failed sends reuse IDs across restart, successful repeated text is new',
    () async {
      String? failedId;
      await expectLater(
        MessageOperationStore().send(
          identity: ['a', 'thread', 'hello'],
          submit: (id) async {
            failedId = id;
            throw StateError('offline');
          },
        ),
        throwsStateError,
      );
      await MessageOperationStore().send(
        identity: ['a', 'thread', 'hello'],
        submit: (id) async {
          expect(id, failedId);
        },
      );
      await MessageOperationStore().send(
        identity: ['a', 'thread', 'hello'],
        submit: (id) async {
          expect(id, isNot(failedId));
        },
      );
      await MessageOperationStore().send(
        identity: ['b', 'thread', 'hello'],
        submit: (id) async {
          expect(id, isNot(failedId));
        },
      );
    },
  );
}

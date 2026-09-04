import 'package:app/features/messaging/presentation/widgets/conversation_error_state.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'permission error offers an accessible retry without raw backend text',
    (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConversationErrorState(
              error: FirebaseException(
                plugin: 'cloud_firestore',
                code: 'permission-denied',
                message: 'private backend detail',
              ),
              onRetry: () => retries++,
            ),
          ),
        ),
      );
      expect(find.textContaining('original account'), findsOneWidget);
      expect(find.textContaining('private backend detail'), findsNothing);
      await tester.tap(find.text('Retry conversation'));
      expect(retries, 1);
    },
  );
}

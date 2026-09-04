import 'package:firebase_core/firebase_core.dart';

String conversationErrorMessage(Object? error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You no longer have access to this conversation. Sign in with the original account or contact support.';
      case 'unauthenticated':
        return 'Your session has expired. Sign in again to continue.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Connection unavailable. Check your connection and retry. Your messages are still saved.';
    }
  }
  return 'Conversation could not be loaded. Please retry. Your messages have not been removed.';
}

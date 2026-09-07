/// Android 13 can report denied before the first notification permission prompt.
bool shouldRequestNotificationPermission({
  required bool alreadyAllowed,
  required bool attemptedThisSession,
  required bool isAndroid,
  required bool denied,
}) => !alreadyAllowed && !attemptedThisSession && (isAndroid || !denied);

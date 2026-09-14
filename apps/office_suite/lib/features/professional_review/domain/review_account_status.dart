/// Verification review must not undo an independent account restriction.
String reviewAccountStatus(Object? current, String next) {
  final status = current?.toString().trim().toLowerCase() ?? '';
  return const {
        'suspended',
        'disabled',
        'deleted',
        'pending_deletion',
      }.contains(status)
      ? status
      : next;
}

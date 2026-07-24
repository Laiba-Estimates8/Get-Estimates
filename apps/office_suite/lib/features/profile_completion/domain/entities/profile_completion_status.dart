class ProfileCompletionStatus {
  const ProfileCompletionStatus({
    required this.userId,
    required this.name,
    required this.role,
    required this.employeeId,
    required this.missingFields,
    this.baseSalary,
  });

  final String userId;
  final String name;
  final String role;
  final String employeeId;
  final List<String> missingFields;
  final double? baseSalary;

  bool get isComplete => missingFields.isEmpty;
}

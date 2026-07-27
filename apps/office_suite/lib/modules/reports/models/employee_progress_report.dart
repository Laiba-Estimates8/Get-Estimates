class FineReasonItem {
  const FineReasonItem({
    required this.label,
    required this.reason,
    required this.amount,
  });

  final String label;
  final String reason;
  final double amount;
}

class EmployeeProgressReport {
  const EmployeeProgressReport({
    required this.userId,
    required this.name,
    required this.employeeId,
    required this.role,
    required this.present,
    required this.absent,
    required this.late,
    required this.leave,
    required this.totalFine,
    required this.fineReasons,
  });

  final String userId;
  final String name;
  final String employeeId;
  final String role;
  final int present;
  final int absent;
  final int late;
  final int leave;
  final double totalFine;
  final List<FineReasonItem> fineReasons;

  int get recordedDays => present + absent + late + leave;

  double get attendanceRate => recordedDays == 0 ? 0 : present / recordedDays;
}

class EmployeeProgressSnapshot {
  const EmployeeProgressSnapshot({
    required this.month,
    required this.employees,
  });

  final DateTime month;
  final List<EmployeeProgressReport> employees;

  int get present => employees.fold(0, (sum, item) => sum + item.present);
  int get absent => employees.fold(0, (sum, item) => sum + item.absent);
  int get late => employees.fold(0, (sum, item) => sum + item.late);
  int get leave => employees.fold(0, (sum, item) => sum + item.leave);
  double get totalFine =>
      employees.fold(0, (sum, item) => sum + item.totalFine);

  double get attendanceRate {
    final recorded = present + absent + late + leave;
    return recorded == 0 ? 0 : present / recorded;
  }
}

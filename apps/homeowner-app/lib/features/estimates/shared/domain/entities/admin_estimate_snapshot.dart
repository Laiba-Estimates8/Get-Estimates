class AdminEstimateLine {
  const AdminEstimateLine({
    required this.title,
    required this.width,
    required this.height,
    required this.quantity,
    required this.total,
  });
  final String title;
  final num width;
  final num height;
  final num quantity;
  final num total;
}

class AdminEstimateSnapshot {
  const AdminEstimateSnapshot({
    required this.title,
    required this.notes,
    required this.reference,
    required this.customerName,
    required this.total,
    required this.items,
  });
  final String title;
  final String notes;
  final String reference;
  final String customerName;
  final num total;
  final List<AdminEstimateLine> items;

  factory AdminEstimateSnapshot.fromMap(Map<String, dynamic> data) {
    num number(Object? value) => value is num && value.isFinite ? value : 0;
    return AdminEstimateSnapshot(
      title: (data['title'] ?? 'Your estimate').toString(),
      notes: (data['notes'] ?? '').toString(),
      reference: (data['adminEstimateId'] ?? '').toString(),
      customerName: (data['customerName'] ?? '').toString(),
      total: number(data['totalPkr'] ?? data['total']),
      items: [
        for (final row
            in data['items'] is List ? data['items'] as List : const [])
          if (row is Map)
            AdminEstimateLine(
              title: (row['title'] ?? 'Item').toString(),
              width: number(row['width']),
              height: number(row['height']),
              quantity: number(row['quantity']),
              total: number(row['totalPkr']),
            ),
      ],
    );
  }
}

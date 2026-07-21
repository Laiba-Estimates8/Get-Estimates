enum PendingFabricatorOperationState { pending, syncing, failed }

class PendingFabricatorOperation {
  const PendingFabricatorOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.stagedAssetPaths,
    required this.attempts,
    required this.nextRetryAt,
    required this.state,
    this.safeErrorCode,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final List<String> stagedAssetPaths;
  final int attempts;
  final DateTime nextRetryAt;
  final PendingFabricatorOperationState state;
  final String? safeErrorCode;

  PendingFabricatorOperation copyWith({
    int? attempts,
    DateTime? nextRetryAt,
    PendingFabricatorOperationState? state,
    String? safeErrorCode,
  }) {
    return PendingFabricatorOperation(
      id: id,
      type: type,
      payload: payload,
      stagedAssetPaths: stagedAssetPaths,
      attempts: attempts ?? this.attempts,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      state: state ?? this.state,
      safeErrorCode: safeErrorCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'stagedAssetPaths': stagedAssetPaths,
    'attempts': attempts,
    'nextRetryAt': nextRetryAt.toUtc().toIso8601String(),
    'state': state.name,
    'safeErrorCode': safeErrorCode,
  };

  factory PendingFabricatorOperation.fromJson(Map<dynamic, dynamic> json) {
    final stateName = (json['state'] ?? '').toString();
    return PendingFabricatorOperation(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      payload: Map<String, dynamic>.from(
        (json['payload'] as Map?) ?? const <String, dynamic>{},
      ),
      stagedAssetPaths: ((json['stagedAssetPaths'] as List?) ?? const [])
          .map((value) => value.toString())
          .toList(growable: false),
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      nextRetryAt:
          DateTime.tryParse((json['nextRetryAt'] ?? '').toString()) ??
          DateTime.now(),
      state: PendingFabricatorOperationState.values.firstWhere(
        (value) => value.name == stateName,
        orElse: () => PendingFabricatorOperationState.pending,
      ),
      safeErrorCode: json['safeErrorCode']?.toString(),
    );
  }
}

class PendingFabricatorOperationException implements Exception {
  const PendingFabricatorOperationException(this.operationId);

  final String operationId;

  @override
  String toString() => 'Saved for pending sync.';
}

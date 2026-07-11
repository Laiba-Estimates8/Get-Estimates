import 'dart:convert';

import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class HomeownerEstimateDraftLocalModel {
  const HomeownerEstimateDraftLocalModel({
    required this.draftId,
    required this.ownerScope,
    required this.flowType,
    required this.draftKey,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    this.linkedEstimateLocalId,
  });

  final String draftId;
  final HomeownerOwnerScope ownerScope;
  final String flowType;
  final String draftKey;
  final String? linkedEstimateLocalId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get payloadJson => jsonEncode(payload);

  factory HomeownerEstimateDraftLocalModel.fromRecord(
    HomeownerEstimateDraftRecord record,
  ) {
    return HomeownerEstimateDraftLocalModel(
      draftId: record.draftId,
      ownerScope: HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.values.byName(record.ownerScopeType),
        id: record.ownerScopeId,
      ),
      flowType: record.flowType,
      draftKey: record.draftKey,
      linkedEstimateLocalId: record.linkedEstimateLocalId,
      payload: _decodeJsonMap(record.payloadJson),
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
    );
  }

  static Map<String, dynamic> _decodeJsonMap(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }
}

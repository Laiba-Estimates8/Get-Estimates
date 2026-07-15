import 'dart:convert';

import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FabricatorSubscriptionLocalDataSource {
  static const _cachePrefix = 'subscription.cached_view_data.';

  Future<FabricatorSubscriptionViewData?> load(String uid) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return null;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString('$_cachePrefix$normalizedUid');
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return FabricatorSubscriptionViewData(
        uid: (decoded['uid'] ?? normalizedUid).toString(),
        subscription: _mapOrNull(_restore(decoded['subscription'])),
        catalog: _mapOrEmpty(_restore(decoded['catalog'])),
        paymentConfig: _mapOrEmpty(_restore(decoded['paymentConfig'])),
        paymentRequests: _listOfMaps(_restore(decoded['paymentRequests'])),
        accountName: (decoded['accountName'] ?? '').toString(),
        isLocalCache: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(FabricatorSubscriptionViewData viewData) async {
    final normalizedUid = viewData.uid.trim();
    if (normalizedUid.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      '$_cachePrefix$normalizedUid',
      jsonEncode(<String, dynamic>{
        'uid': normalizedUid,
        'subscription': _serialize(viewData.subscription),
        'catalog': _serialize(viewData.catalog),
        'paymentConfig': _serialize(viewData.paymentConfig),
        'paymentRequests': _serialize(viewData.paymentRequests),
        'accountName': viewData.accountName,
      }),
    );
  }

  dynamic _serialize(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) {
      return <String, dynamic>{
        '_type': 'datetime',
        'value': value.millisecondsSinceEpoch,
      };
    }
    if (value is List) {
      return value.map<dynamic>(_serialize).toList(growable: false);
    }
    if (value is Map) {
      return value.map<String, dynamic>(
        (key, nestedValue) => MapEntry(key.toString(), _serialize(nestedValue)),
      );
    }
    return value;
  }

  dynamic _restore(dynamic value) {
    if (value is List) {
      return value.map<dynamic>(_restore).toList(growable: false);
    }
    if (value is Map) {
      if (value['_type'] == 'datetime' && value['value'] is num) {
        return DateTime.fromMillisecondsSinceEpoch(
          (value['value'] as num).toInt(),
        );
      }
      return value.map<String, dynamic>(
        (key, nestedValue) => MapEntry(key.toString(), _restore(nestedValue)),
      );
    }
    return value;
  }

  static Map<String, dynamic>? _mapOrNull(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map<String, dynamic>(
        (key, nestedValue) => MapEntry(key.toString(), nestedValue),
      );
    }
    return null;
  }

  static Map<String, dynamic> _mapOrEmpty(dynamic value) {
    return _mapOrNull(value) ?? const <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _listOfMaps(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map(
          (item) => item.map<String, dynamic>(
            (key, nestedValue) => MapEntry(key.toString(), nestedValue),
          ),
        )
        .toList(growable: false);
  }
}

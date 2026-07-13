import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

const _typeKey = '__get_estimates_type';
const _valueKey = 'value';

String encodeFirestoreSafeJson(Object? value) {
  return jsonEncode(_encodeValue(value));
}

Map<String, dynamic> decodeFirestoreSafeJsonMap(String raw) {
  final decoded = jsonDecode(raw);
  final restored = _decodeValue(decoded);
  if (restored is Map<String, dynamic>) {
    return restored;
  }
  if (restored is Map) {
    return restored.map((key, value) => MapEntry(key.toString(), value));
  }
  return <String, dynamic>{};
}

Object? _encodeValue(Object? value) {
  if (value == null ||
      value is String ||
      value is num ||
      value is bool) {
    return value;
  }

  if (value is Timestamp) {
    return <String, Object?>{
      _typeKey: 'timestamp',
      _valueKey: value.toDate().toIso8601String(),
    };
  }

  if (value is DateTime) {
    return <String, Object?>{
      _typeKey: 'datetime',
      _valueKey: value.toIso8601String(),
    };
  }

  if (value is GeoPoint) {
    return <String, Object?>{
      _typeKey: 'geopoint',
      'latitude': value.latitude,
      'longitude': value.longitude,
    };
  }

  if (value is DocumentReference) {
    return <String, Object?>{
      _typeKey: 'document_reference',
      _valueKey: value.path,
    };
  }

  if (value is FieldValue) {
    return <String, Object?>{
      _typeKey: 'field_value',
      _valueKey: value.toString(),
    };
  }

  if (value is Iterable) {
    return value.map(_encodeValue).toList(growable: false);
  }

  if (value is Map) {
    return value.map<String, Object?>(
      (key, entryValue) => MapEntry(key.toString(), _encodeValue(entryValue)),
    );
  }

  return value.toString();
}

Object? _decodeValue(Object? value) {
  if (value is List) {
    return value.map(_decodeValue).toList(growable: false);
  }

  if (value is! Map) {
    return value;
  }

  final normalized = value.map<String, Object?>(
    (key, entryValue) => MapEntry(key.toString(), entryValue),
  );
  final type = normalized[_typeKey];
  if (type == 'timestamp' || type == 'datetime') {
    final raw = normalized[_valueKey]?.toString();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw) ?? raw;
  }
  if (type == 'geopoint') {
    final latitude = normalized['latitude'];
    final longitude = normalized['longitude'];
    if (latitude is num && longitude is num) {
      return GeoPoint(latitude.toDouble(), longitude.toDouble());
    }
    return null;
  }
  if (type == 'document_reference') {
    return normalized[_valueKey]?.toString();
  }
  if (type == 'field_value') {
    return normalized[_valueKey]?.toString();
  }

  return normalized.map<String, dynamic>(
    (key, entryValue) => MapEntry(key, _decodeValue(entryValue)),
  );
}

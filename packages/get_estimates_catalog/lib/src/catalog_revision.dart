import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One public metadata read replaces repeated full-catalog freshness checks.
class CatalogRevision {
  CatalogRevision({
    FirebaseFirestore? firestore,
    Future<Timestamp?> Function()? readTimestamp,
  }) : _firestore = firestore,
       _readTimestamp = readTimestamp;
  final FirebaseFirestore? _firestore;
  final Future<Timestamp?> Function()? _readTimestamp;
  DocumentReference<Map<String, dynamic>> get _reference =>
      (_firestore ?? FirebaseFirestore.instance).doc('catalog_state/current');

  static const _appliedKey = 'catalog.appliedServerRevision.v1';
  static String? token(Object? value) =>
      value is Timestamp ? '${value.seconds}:${value.nanoseconds}' : null;

  Future<bool> isApplied(String revision) async =>
      (await SharedPreferences.getInstance()).getString(_appliedKey) ==
      revision;

  Future<void> markApplied(String? revision) async {
    final prefs = await SharedPreferences.getInstance();
    if (revision == null) {
      await prefs.remove(_appliedKey);
    } else {
      await prefs.setString(_appliedKey, revision);
    }
  }

  Stream<String> watch() async* {
    try {
      await for (final snapshot in _reference.snapshots()) {
        final value = token(snapshot.data()?['updatedAt']);
        if (value != null) yield value;
      }
    } catch (_) {
      // Offline catalog remains readable; the next visit retries the watch.
    }
  }

  Future<String?> read() async {
    try {
      if (_readTimestamp != null) {
        return token(
          await _readTimestamp().timeout(const Duration(seconds: 5)),
        );
      }
      final snapshot = await _reference
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
      return token(snapshot.data()?['updatedAt']);
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasUnappliedRevision() async {
    final revision = await read();
    return revision != null && !await isApplied(revision);
  }
}

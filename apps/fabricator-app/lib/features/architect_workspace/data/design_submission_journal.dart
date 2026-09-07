import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Retains the ID of an unfinished submission across retries and process restarts.
class DesignSubmissionJournal {
  DesignSubmissionJournal(this.preferences);
  final SharedPreferences preferences;
  String _key(String uid, String fingerprint) =>
      'designerSubmission.v1.$uid.${base64Url.encode(utf8.encode(fingerprint))}';

  Future<String> reserve(
    String uid,
    String fingerprint,
    String Function() createId,
  ) async {
    final key = _key(uid, fingerprint);
    final existing = preferences.getString(key);
    if (existing != null) return existing;
    final id = createId();
    if (!await preferences.setString(key, id)) {
      throw StateError('Could not preserve the design submission.');
    }
    return id;
  }

  Future<void> complete(String uid, String fingerprint) async {
    await preferences.remove(_key(uid, fingerprint));
  }
}

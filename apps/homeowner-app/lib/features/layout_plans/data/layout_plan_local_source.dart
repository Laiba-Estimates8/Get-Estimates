import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/layout_plan.dart';

class LayoutPlanLocalSource {
  Future<void> _writes = Future.value();
  String _key(String? uid) => 'layout_plan_draft_v1_${uid ?? 'guest'}';
  Future<LayoutDraft?> read(String? uid) async {
    await _writes;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null) return null;
    return LayoutDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> write(String? uid, LayoutDraft? draft) {
    final next = _writes.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final success = draft == null
          ? await prefs.remove(_key(uid))
          : await prefs.setString(_key(uid), jsonEncode(draft.toJson()));
      if (!success) throw const FileSystemException('Could not save draft.');
    });
    // Keep the queue usable after failure while returning the failure to callers.
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<LayoutReference?> pick(String? uid) async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 88,
    );
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw const FormatException('Choose an image smaller than 10 MB.');
    }
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) {
      throw const FormatException('Choose a JPEG or PNG image.');
    }
    final root = await getApplicationDocumentsDirectory();
    final folder = await Directory(
      '${root.path}/layout_references/${uid ?? 'guest'}',
    ).create(recursive: true);
    final name =
        '${DateTime.now().microsecondsSinceEpoch}.${png ? 'png' : 'jpg'}';
    final file = await File(
      '${folder.path}/$name',
    ).writeAsBytes(bytes, flush: true);
    return LayoutReference(name: name, localPath: file.path);
  }
}

import 'dart:convert';
import 'package:image_picker/image_picker.dart';

Future<String?> pickChatPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 65,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > 600000) {
    throw StateError('Photo is too large. Choose a smaller photo.');
  }
  return base64Encode(bytes);
}

import 'dart:typed_data';

import 'package:http/http.dart' as http;

class BugReportService {
  static const _targetEmail = 'safi.operationskhirki@gmail.com';
  // Use the standard endpoint for multipart file uploads.
  static const _endpoint = 'https://formsubmit.co/$_targetEmail';

  Future<void> submit({
    required String role,
    required String reporter,
    required String message,
    Uint8List? screenshotBytes,
    String? screenshotFileName,
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) throw 'Bug details are required.';

    final request = http.MultipartRequest('POST', Uri.parse(_endpoint))
      ..fields['_captcha'] = 'false'
      ..fields['_template'] = 'table'
      ..fields['_subject'] = '[Office Suite Bug] $role - $reporter'
      ..fields['Role'] = role
      ..fields['Reporter'] = reporter
      ..fields['Message'] = trimmed;

    if (screenshotBytes != null && screenshotBytes.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'attachment',
          screenshotBytes,
          filename: (screenshotFileName == null || screenshotFileName.isEmpty)
              ? 'screenshot.png'
              : screenshotFileName,
        ),
      );
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode >= 400) {
      throw 'Failed to submit bug report (${response.statusCode}).';
    }
  }
}

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';

class DesignerProfileShareService {
  Future<ShareParams> prepare({
    required String uid,
    required String name,
    required String photoUrl,
  }) async {
    final displayName = name.trim().isEmpty ? 'Designer' : name.trim();
    XFile? photo;
    final uri = Uri.tryParse(photoUrl.trim());
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        final file = await DefaultCacheManager()
            .getSingleFile(uri.toString())
            .timeout(const Duration(seconds: 8));
        photo = XFile(file.path);
      } catch (_) {
        // A missing portrait must not prevent sharing the profile link.
      }
    }
    return ShareParams(
      title: displayName,
      subject: displayName,
      text:
          'View $displayName\'s designer profile and portfolio in Get Estimates: '
          'getestimates://architect/${Uri.encodeComponent(uid)}',
      files: photo == null ? null : [photo],
    );
  }
}

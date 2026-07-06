import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:flutter/material.dart';

/// Single image for summary previews and full-screen: asset paths, https, gs, data
/// URIs, etc. (aligned with [HomeOwnerSafetyGrillsEstimatePage] legacy logic.)
class HomeOwnerSummaryImageTile extends StatelessWidget {
  const HomeOwnerSummaryImageTile({
    super.key,
    required this.uri,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackAsset = 'assets/images/frame_12.png',
    this.showNetworkProgress = true,
    this.progressPlaceholder,
    this.fallbackUri,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  final String uri;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String fallbackAsset;
  final bool showNetworkProgress;
  final Widget? progressPlaceholder;

  /// Full-size URL to retry with when [uri] is a `/thumbnails/...` URL that
  /// 404s (resize extension may not have finished writing the thumbnail yet).
  final String? fallbackUri;

  /// Decode cache size in device pixels (forwarded to [FirestoreImage]).
  final int? memCacheWidth;
  final int? memCacheHeight;

  @override
  Widget build(BuildContext context) {
    final raw = uri.trim();
    final fallback = Image.asset(
      fallbackAsset,
      fit: fit,
      width: width,
      height: height,
    );
    if (raw.isEmpty) {
      return fallback;
    }
    if (homeOwnerSummaryIsRemoteOrDataImageUri(raw)) {
      return FirestoreImage(
        uri: raw,
        fallbackUri: fallbackUri,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
        placeholder: fallback,
        progressPlaceholder: showNetworkProgress
            ? (progressPlaceholder ??
                  const ColoredBox(
                    color: Color(0xFFF0F5F3),
                    child: Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF4C8F70),
                        ),
                      ),
                    ),
                  ))
            : fallback,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
      );
    }
    return Image.asset(
      raw,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

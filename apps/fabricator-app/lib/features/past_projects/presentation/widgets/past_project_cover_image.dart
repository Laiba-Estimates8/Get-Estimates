import 'dart:io';

import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PastProjectCoverImage extends StatelessWidget {
  const PastProjectCoverImage({
    required this.uri,
    super.key,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String uri;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final child = _buildImage();
    if (borderRadius == null) {
      return child;
    }
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }

  Widget _buildImage() {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) {
      return Image.asset('assets/images/placeholder_image.png', fit: fit);
    }
    if (trimmed.startsWith('assets/') && trimmed.endsWith('.svg')) {
      return SvgPicture.asset(trimmed, fit: fit);
    }
    if (trimmed.startsWith('assets/')) {
      return Image.asset(trimmed, fit: fit);
    }
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('gs://') ||
        trimmed.startsWith('data:')) {
      return FirestoreImage(uri: trimmed, fit: fit);
    }
    return Image.file(
      File(trimmed),
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset('assets/images/placeholder_image.png', fit: fit);
      },
    );
  }
}

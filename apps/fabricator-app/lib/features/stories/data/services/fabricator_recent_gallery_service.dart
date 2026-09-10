import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

enum FabricatorGalleryMediaType { image, video }

@immutable
class FabricatorGalleryThumbnail {
  const FabricatorGalleryThumbnail({
    required this.id,
    required this.bytes,
    this.mediaType = FabricatorGalleryMediaType.image,
    this.duration = Duration.zero,
  });

  final String id;
  final Uint8List bytes;
  final FabricatorGalleryMediaType mediaType;
  final Duration duration;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FabricatorGalleryThumbnail &&
            id == other.id &&
            listEquals(bytes, other.bytes) &&
            mediaType == other.mediaType &&
            duration == other.duration;
  }

  @override
  int get hashCode =>
      Object.hash(id, Object.hashAll(bytes), mediaType, duration);
}

@immutable
class FabricatorGalleryMedia {
  const FabricatorGalleryMedia({required this.path, required this.mediaType});

  final String path;
  final FabricatorGalleryMediaType mediaType;
}

enum FabricatorGalleryAccess { granted, denied }

@immutable
class FabricatorRecentGalleryResult {
  const FabricatorRecentGalleryResult({
    required this.access,
    this.images = const <FabricatorGalleryThumbnail>[],
  });

  final FabricatorGalleryAccess access;
  final List<FabricatorGalleryThumbnail> images;
}

class FabricatorRecentGalleryService {
  const FabricatorRecentGalleryService();

  Future<FabricatorRecentGalleryResult> loadRecentMedia({
    int limit = 24,
  }) async {
    final permission = await PhotoManager.requestPermissionExtend();
    if (!permission.hasAccess) {
      return const FabricatorRecentGalleryResult(
        access: FabricatorGalleryAccess.denied,
      );
    }

    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.common,
    );
    if (albums.isEmpty) {
      return const FabricatorRecentGalleryResult(
        access: FabricatorGalleryAccess.granted,
      );
    }

    final assets = await albums.first.getAssetListPaged(page: 0, size: limit);
    final supportedAssets = assets.where(
      (asset) => asset.type == AssetType.image || asset.type == AssetType.video,
    );
    final thumbnails = await Future.wait(
      supportedAssets.map((asset) async {
        final bytes = await asset.thumbnailDataWithSize(
          const ThumbnailSize.square(180),
          quality: 72,
        );
        if (bytes == null) return null;
        return FabricatorGalleryThumbnail(
          id: asset.id,
          bytes: bytes,
          mediaType: asset.type == AssetType.video
              ? FabricatorGalleryMediaType.video
              : FabricatorGalleryMediaType.image,
          duration: Duration(seconds: asset.duration),
        );
      }),
    );

    return FabricatorRecentGalleryResult(
      access: FabricatorGalleryAccess.granted,
      images: thumbnails.whereType<FabricatorGalleryThumbnail>().toList(),
    );
  }

  Future<FabricatorGalleryMedia?> resolveMedia(String assetId) async {
    final asset = await AssetEntity.fromId(assetId);
    final file = await asset?.file;
    if (asset == null || file == null) return null;
    return FabricatorGalleryMedia(
      path: file.path,
      mediaType: asset.type == AssetType.video
          ? FabricatorGalleryMediaType.video
          : FabricatorGalleryMediaType.image,
    );
  }

  Future<FabricatorGalleryMedia?> pickMedia() async {
    final selected = await ImagePicker().pickMedia(imageQuality: 85);
    if (selected == null) return null;
    final mimeType = selected.mimeType?.toLowerCase() ?? '';
    final lowerPath = selected.path.toLowerCase();
    final isVideo =
        mimeType.startsWith('video/') ||
        lowerPath.endsWith('.mp4') ||
        lowerPath.endsWith('.mov') ||
        lowerPath.endsWith('.m4v') ||
        lowerPath.endsWith('.webm');
    return FabricatorGalleryMedia(
      path: selected.path,
      mediaType: isVideo
          ? FabricatorGalleryMediaType.video
          : FabricatorGalleryMediaType.image,
    );
  }

  Future<void> openSettings() => PhotoManager.openSetting();
}

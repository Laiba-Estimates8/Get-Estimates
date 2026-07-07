import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/space_designer/space_designer_room_icons_base64.dart';
import 'package:app/features/estimates/shared/data/services/home_owner_category_backend_service.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:app/features/space_designer/domain/repositories/space_designer_repository.dart';
import 'package:flutter/material.dart';

class SpaceDesignerRepositoryImpl implements SpaceDesignerRepository {
  SpaceDesignerRepositoryImpl(this._backendService);

  final HomeOwnerCategoryBackendService _backendService;

  static final List<SpaceRoom> _defaults = [
    const SpaceRoom(
      id: 'kitchen',
      label: 'Kitchen',
      iconKey: 'tune_rounded',
      iconColorValue: 0xFFF97316,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.kitchen,
    ),
    const SpaceRoom(
      id: 'living_room',
      label: 'Living Room',
      iconKey: 'chair_alt_outlined',
      iconColorValue: 0xFF3A7057,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.livingRoom,
    ),
    const SpaceRoom(
      id: 'bedroom',
      label: 'Bedroom',
      iconKey: 'bedroom_parent_outlined',
      iconColorValue: 0xFF8B5CF6,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bedroom,
    ),
    const SpaceRoom(
      id: 'home_office',
      label: 'Home Office',
      iconKey: 'desktop_windows_outlined',
      iconColorValue: 0xFF10B981,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.homeOffice,
    ),
    const SpaceRoom(
      id: 'bathroom',
      label: 'Bathroom',
      iconKey: 'bathtub_outlined',
      iconColorValue: 0xFF06B6D4,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bathroom,
    ),
    const SpaceRoom(
      id: 'dining_room',
      label: 'Dining Room',
      iconKey: 'menu_book_outlined',
      iconColorValue: 0xFFF43F5E,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.diningRoom,
    ),
    const SpaceRoom(
      id: 'study_room',
      label: 'Study Room',
      iconKey: 'auto_stories_outlined',
      iconColorValue: 0xFF4F46E5,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.studyRoom,
    ),
    const SpaceRoom(
      id: 'restaurant',
      label: 'Restaurant',
      iconKey: 'dinner_dining_outlined',
      iconColorValue: 0xFFEAB308,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.restaurant,
    ),
    const SpaceRoom(
      id: 'gaming_room',
      label: 'Gaming Room',
      iconKey: 'sports_esports_outlined',
      iconColorValue: 0xFF8B5CF6,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.gamingRoom,
    ),
    const SpaceRoom(
      id: 'office',
      label: 'Office',
      iconKey: 'business_center_outlined',
      iconColorValue: 0xFF2563EB,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.office,
    ),
    const SpaceRoom(
      id: 'attic',
      label: 'Attic',
      iconKey: 'cottage_outlined',
      iconColorValue: 0xFF78716C,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.attic,
    ),
    const SpaceRoom(
      id: 'toilet',
      label: 'Toilet',
      iconKey: 'wc_outlined',
      iconColorValue: 0xFF14B8A6,
      iconBackgroundValue: 0x00FFFFFF,
      iconSvgBase64: SpaceDesignerRoomIconsBase64.toilet,
    ),
  ];

  @override
  Future<List<SpaceRoom>> loadRooms() async {
    try {
      final config = await _backendService.fetchCategoryConfig();
      return _merge(config);
    } catch (_) {
      return _defaults;
    }
  }

  List<SpaceRoom> _merge(Map<String, dynamic> config) {
    final subCategories = config['subCategories'];
    if (subCategories is! Map) return _defaults;
    final rawList = subCategories['space_designer'];
    if (rawList is! List) return _defaults;

    final remoteById = <String, Map<String, dynamic>>{};
    for (final entry in rawList) {
      if (entry is Map) {
        final map = Map<String, dynamic>.from(entry);
        final id = (map['id'] ?? '').toString().trim();
        if (id.isNotEmpty) {
          remoteById[id] = map;
        }
      }
    }

    final defaultsById = {for (final room in _defaults) room.id: room};
    final merged = <SpaceRoom>[];
    for (final room in _defaults) {
      final remote = remoteById[room.id];
      final label = (remote?['label'] ?? '').toString().trim();
      final imageUris = remote == null
          ? const <String>[]
          : collectFirestoreImageUris(remote);
      final iconColor = _parseHexColor((remote?['iconColor'] ?? '').toString());
      final baseColor = iconColor ?? Color(room.iconColorValue);
      merged.add(
        SpaceRoom(
          id: room.id,
          label: label.isEmpty ? room.label : label,
          iconKey: room.iconKey,
          iconColorValue: baseColor.toARGB32(),
          iconBackgroundValue: room.iconSvgBase64 != null
              ? room.iconBackgroundValue
              : (Color.lerp(baseColor, Colors.white, 0.88) ??
                      Color(room.iconBackgroundValue))
                  .toARGB32(),
          imageUrl: imageUris.isEmpty ? null : imageUris.first,
          iconSvgBase64: room.iconSvgBase64,
        ),
      );
    }

    for (final remoteEntry in remoteById.entries) {
      if (defaultsById.containsKey(remoteEntry.key) ||
          remoteEntry.key == 'space_designer') {
        continue;
      }
      final imageUris = collectFirestoreImageUris(remoteEntry.value);
      final color =
          _parseHexColor((remoteEntry.value['iconColor'] ?? '').toString()) ??
          const Color(0xFF3A7057);
      merged.add(
        SpaceRoom(
          id: remoteEntry.key,
          label: (remoteEntry.value['label'] ?? remoteEntry.key).toString(),
          iconKey: 'label_outline_rounded',
          iconColorValue: color.toARGB32(),
          iconBackgroundValue:
              (Color.lerp(color, Colors.white, 0.88) ??
                      const Color(0xFFF0F5F3))
                  .toARGB32(),
          imageUrl: imageUris.isEmpty ? null : imageUris.first,
        ),
      );
    }
    return merged;
  }

  Color? _parseHexColor(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return null;
    if (value.startsWith('#')) value = value.substring(1);
    final radixValue = int.tryParse(value, radix: 16);
    if (radixValue == null) return null;
    if (value.length == 6) {
      return Color(0xFF000000 | radixValue);
    }
    if (value.length == 8) {
      return Color(radixValue);
    }
    return null;
  }
}

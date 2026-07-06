import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/space_designer/space_designer_room_icons_base64.dart';
import 'package:app/features/estimates/shared/data/services/home_owner_category_backend_service.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:app/features/space_designer/domain/repositories/space_designer_repository.dart';
import 'package:flutter/material.dart';

class SpaceDesignerRepositoryImpl implements SpaceDesignerRepository {
  SpaceDesignerRepositoryImpl(this._backendService);

  final HomeOwnerCategoryBackendService _backendService;

  static const List<SpaceRoom> _defaults = [
    SpaceRoom(
      id: 'kitchen',
      label: 'Kitchen',
      icon: Icons.tune_rounded,
      iconColor: Color(0xFFF97316),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.kitchen,
    ),
    SpaceRoom(
      id: 'living_room',
      label: 'Living Room',
      icon: Icons.chair_alt_outlined,
      iconColor: Color(0xFF3A7057),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.livingRoom,
    ),
    SpaceRoom(
      id: 'bedroom',
      label: 'Bedroom',
      icon: Icons.bedroom_parent_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bedroom,
    ),
    SpaceRoom(
      id: 'home_office',
      label: 'Home Office',
      icon: Icons.desktop_windows_outlined,
      iconColor: Color(0xFF10B981),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.homeOffice,
    ),
    SpaceRoom(
      id: 'bathroom',
      label: 'Bathroom',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFF06B6D4),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bathroom,
    ),
    SpaceRoom(
      id: 'dining_room',
      label: 'Dining Room',
      icon: Icons.menu_book_outlined,
      iconColor: Color(0xFFF43F5E),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.diningRoom,
    ),
    SpaceRoom(
      id: 'study_room',
      label: 'Study Room',
      icon: Icons.auto_stories_outlined,
      iconColor: Color(0xFF4F46E5),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.studyRoom,
    ),
    SpaceRoom(
      id: 'restaurant',
      label: 'Restaurant',
      icon: Icons.dinner_dining_outlined,
      iconColor: Color(0xFFEAB308),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.restaurant,
    ),
    SpaceRoom(
      id: 'gaming_room',
      label: 'Gaming Room',
      icon: Icons.sports_esports_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.gamingRoom,
    ),
    SpaceRoom(
      id: 'office',
      label: 'Office',
      icon: Icons.business_center_outlined,
      iconColor: Color(0xFF2563EB),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.office,
    ),
    SpaceRoom(
      id: 'attic',
      label: 'Attic',
      icon: Icons.cottage_outlined,
      iconColor: Color(0xFF78716C),
      iconBackground: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.attic,
    ),
    SpaceRoom(
      id: 'toilet',
      label: 'Toilet',
      icon: Icons.wc_outlined,
      iconColor: Color(0xFF14B8A6),
      iconBackground: Color(0x00FFFFFF),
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
      final baseColor = iconColor ?? room.iconColor;
      merged.add(
        SpaceRoom(
          id: room.id,
          label: label.isEmpty ? room.label : label,
          icon: room.icon,
          iconColor: baseColor,
          iconBackground: room.iconSvgBase64 != null
              ? room.iconBackground
              : (Color.lerp(baseColor, Colors.white, 0.88) ??
                    room.iconBackground),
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
      final color = _parseHexColor(
            (remoteEntry.value['iconColor'] ?? '').toString(),
          ) ??
          const Color(0xFF3A7057);
      merged.add(
        SpaceRoom(
          id: remoteEntry.key,
          label: (remoteEntry.value['label'] ?? remoteEntry.key).toString(),
          icon: Icons.label_outline_rounded,
          iconColor: color,
          iconBackground:
              Color.lerp(color, Colors.white, 0.88) ?? const Color(0xFFF0F5F3),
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

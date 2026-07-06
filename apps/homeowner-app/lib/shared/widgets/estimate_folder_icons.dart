import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// One selectable list icon for My Estimates (stable [id] + Material or legacy SVG ids).
class EstimateFolderIconOption {
  const EstimateFolderIconOption({required this.id});

  final String id;
}

/// Maps [folderIconId] strings and legacy Firestore `folderIconCodePoint` values
/// to Material [IconData] (tinted in the UI, not black line-art).
abstract final class EstimateFolderIcons {
  EstimateFolderIcons._();

  static const String defaultId = 'folder_rounded';

  /// Standard folder + grid icons.
  static const Map<String, IconData> iconsById = {
    'folder_rounded': Icons.folder_rounded,
    'folder_open_rounded': Icons.folder_open_rounded,
    'delete_rounded': Icons.delete_rounded,
    'apps_rounded': Icons.apps_rounded,
  };

  /// Legacy custom ids (previously custom SVGs) now map to clear Material symbols.
  static const Map<String, IconData> _styleIconsById = {
    'est_icon_window': Icons.view_week_outlined,
    'est_icon_house': Icons.home_rounded,
    'est_icon_main_gate': Icons.door_sliding_outlined,
    'est_icon_safety_grill': Icons.grid_4x4_outlined,
    'est_icon_building': Icons.apartment_rounded,
    'est_icon_office': Icons.work_rounded,
  };

  static const List<EstimateFolderIconOption> pickerOptions = [
    EstimateFolderIconOption(id: 'folder_rounded'),
    EstimateFolderIconOption(id: 'folder_open_rounded'),
    EstimateFolderIconOption(id: 'delete_rounded'),
    EstimateFolderIconOption(id: 'apps_rounded'),
    EstimateFolderIconOption(id: 'est_icon_window'),
    EstimateFolderIconOption(id: 'est_icon_house'),
    EstimateFolderIconOption(id: 'est_icon_main_gate'),
    EstimateFolderIconOption(id: 'est_icon_safety_grill'),
    EstimateFolderIconOption(id: 'est_icon_building'),
    EstimateFolderIconOption(id: 'est_icon_office'),
  ];

  static bool isKnownId(String id) =>
      iconsById.containsKey(id) || _styleIconsById.containsKey(id);

  static IconData _iconDataForResolved(String r) {
    if (iconsById.containsKey(r)) return iconsById[r]!;
    if (_styleIconsById.containsKey(r)) return _styleIconsById[r]!;
    return Icons.folder_rounded;
  }

  static IconData iconForId(String? id) {
    return _iconDataForResolved(_resolveIdString(id));
  }

  /// Renders the saveable list icon with app primary tint (same as pre-SVG behavior).
  static Widget iconWidgetForId(
    String? id, {
    required double size,
    Color? color,
  }) {
    final c = color ?? AppColors.primaryGrStart;
    return Icon(
      _iconDataForResolved(_resolveIdString(id)),
      size: size,
      color: c,
    );
  }

  static String _resolveIdString(String? id) {
    if (id == null) return defaultId;
    final t = id.trim();
    if (t.isEmpty) return defaultId;
    if (isKnownId(t)) return t;
    return defaultId;
  }

  static int? _coerceInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static String? idFromLegacyCodePoint(int? codePoint) {
    if (codePoint == null) return null;
    if (codePoint == Icons.folder_rounded.codePoint) return 'folder_rounded';
    if (codePoint == Icons.folder_open_rounded.codePoint) {
      return 'folder_open_rounded';
    }
    if (codePoint == Icons.delete_rounded.codePoint) return 'delete_rounded';
    if (codePoint == Icons.apps_rounded.codePoint) return 'apps_rounded';
    return null;
  }

  static String resolvedIdFromFirestoreMap(Map<String, dynamic> d) {
    final rawId = d['folderIconId'];
    if (rawId is String) {
      final t = rawId.trim();
      if (t.isNotEmpty && isKnownId(t)) return t;
    }
    final migrated = idFromLegacyCodePoint(
      _coerceInt(d['folderIconCodePoint']),
    );
    if (migrated != null) return migrated;
    return defaultId;
  }

  static String resolvedIdFromArgumentsMap(Map<String, dynamic> args) {
    for (final key in ['folderIconId', 'prefillFolderIconId']) {
      final raw = args[key];
      if (raw is String) {
        final t = raw.trim();
        if (t.isNotEmpty && isKnownId(t)) return t;
      }
    }
    final cp =
        _coerceInt(args['folderIconCodePoint']) ??
        _coerceInt(args['prefillFolderIconCodePoint']);
    return idFromLegacyCodePoint(cp) ?? defaultId;
  }

  static void putFolderIconId(Map<String, dynamic> map, String folderIconId) {
    map['folderIconId'] = folderIconId;
  }
}

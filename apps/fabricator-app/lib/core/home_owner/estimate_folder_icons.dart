import 'package:flutter/material.dart';

/// One selectable folder-style icon for estimate rows. Uses stable [id] strings
/// so icons stay [Icons.*] compile-time constants (release tree-shaking works).
class EstimateFolderIconOption {
  const EstimateFolderIconOption({
    required this.id,
    required this.icon,
    required this.shortLabel,
    required this.subtitle,
  });

  final String id;
  final IconData icon;
  final String shortLabel;
  final String subtitle;
}

/// Maps [folderIconId] strings and legacy Firestore `folderIconCodePoint` values
/// to explicit Material icons.
abstract final class EstimateFolderIcons {
  EstimateFolderIcons._();

  static const String defaultId = 'folder_rounded';

  /// Canonical ids → const icons for tree shaking.
  static const Map<String, IconData> iconsById = {
    'folder_rounded': Icons.folder_rounded,
    'folder_open_rounded': Icons.folder_open_rounded,
    'delete_rounded': Icons.delete_rounded,
    'apps_rounded': Icons.apps_rounded,
  };

  static const List<EstimateFolderIconOption> pickerOptions = [
    EstimateFolderIconOption(
      id: 'folder_rounded',
      icon: Icons.folder_rounded,
      shortLabel: 'Closed',
      subtitle: 'Default list icon',
    ),
    EstimateFolderIconOption(
      id: 'folder_open_rounded',
      icon: Icons.folder_open_rounded,
      shortLabel: 'Open',
      subtitle: 'Open folder',
    ),
    EstimateFolderIconOption(
      id: 'delete_rounded',
      icon: Icons.delete_rounded,
      shortLabel: 'Trash',
      subtitle: 'Delete-style marker',
    ),
    EstimateFolderIconOption(
      id: 'apps_rounded',
      icon: Icons.apps_rounded,
      shortLabel: 'Grid',
      subtitle: 'Apps / grid style',
    ),
  ];

  static IconData iconForId(String? id) {
    if (id == null || id.isEmpty) return Icons.folder_rounded;
    return iconsById[id] ?? Icons.folder_rounded;
  }

  static int? _coerceInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  /// Maps a legacy Material code point from older saves to a canonical id.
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

  /// Prefer `folderIconId`; fall back to legacy `folderIconCodePoint`.
  static String resolvedIdFromFirestoreMap(Map<String, dynamic> d) {
    final rawId = d['folderIconId'];
    if (rawId is String) {
      final t = rawId.trim();
      if (t.isNotEmpty && iconsById.containsKey(t)) return t;
    }
    final migrated = idFromLegacyCodePoint(
      _coerceInt(d['folderIconCodePoint']),
    );
    return migrated ?? defaultId;
  }

  /// Reads route / dialog argument maps (supports legacy int keys).
  static String resolvedIdFromArgumentsMap(Map<String, dynamic> args) {
    for (final key in ['folderIconId', 'prefillFolderIconId']) {
      final raw = args[key];
      if (raw is String) {
        final t = raw.trim();
        if (t.isNotEmpty && iconsById.containsKey(t)) return t;
      }
    }
    final cp =
        _coerceInt(args['folderIconCodePoint']) ??
        _coerceInt(args['prefillFolderIconCodePoint']);
    return idFromLegacyCodePoint(cp) ?? defaultId;
  }

  /// Writes only string ids to JSON/Firestore (no dynamic [IconData]).
  static void putFolderIconId(Map<String, dynamic> map, String folderIconId) {
    map['folderIconId'] = folderIconId;
  }
}

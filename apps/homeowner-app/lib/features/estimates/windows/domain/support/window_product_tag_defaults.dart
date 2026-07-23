class WindowProductTagDefaults {
  const WindowProductTagDefaults._();

  static const georgianBarDesignIds = <String>[
    'grid_2x2',
    'grid_3x3',
    'grid_2x3',
    'grid_3x2',
  ];

  static String windowTypeId({
    required Iterable<String> technicalTags,
    required Iterable<String> displayTags,
    String title = '',
    String description = '',
  }) {
    final normalizedTags = technicalTags
        .map((tag) => tag.toLowerCase().trim())
        .toList(growable: false);
    for (final tag in normalizedTags) {
      if (!tag.startsWith('window_type:')) continue;
      final value = tag.substring('window_type:'.length).trim();
      if (value.isNotEmpty) return value;
    }

    final haystack = [
      title,
      description,
      ...displayTags,
      ...technicalTags,
    ].join(' ').toLowerCase();
    if (haystack.contains('sliding')) return 'sliding_window';
    if (haystack.contains('hinged') || haystack.contains('casement')) {
      return 'open_hinged_window';
    }
    if (haystack.contains('fixed')) return 'fixed_window';
    return '';
  }

  static bool hasGeorgianBar({
    required Iterable<String> technicalTags,
    required Iterable<String> displayTags,
  }) {
    final tags = [
      ...technicalTags,
      ...displayTags,
    ].map((tag) => tag.toLowerCase().trim());
    for (final tag in tags) {
      if (tag == 'georgian_bar:yes' || tag == 'georgian bar: yes') {
        return true;
      }
      if (tag.contains('georgian') &&
          !tag.contains(':no') &&
          !tag.endsWith(' no')) {
        return true;
      }
    }
    return false;
  }

  static int glazingIndex({
    required Iterable<String> technicalTags,
    required Iterable<String> displayTags,
    String title = '',
    String description = '',
  }) {
    if (hasGeorgianBar(
      technicalTags: technicalTags,
      displayTags: displayTags,
    )) {
      return 1;
    }
    final haystack = [
      title,
      description,
      ...displayTags,
      ...technicalTags,
    ].join(' ').toLowerCase();
    if (haystack.contains('window_glazing:both')) {
      return 0;
    }
    if (haystack.contains('double glaze') ||
        haystack.contains('double glazing') ||
        haystack.contains('glazing:double') ||
        haystack.contains('glaze:double')) {
      return 1;
    }
    return 0;
  }

  static int? georgianBarDesignIndex(Iterable<String> technicalTags) {
    for (final tag in technicalTags) {
      final lower = tag.toLowerCase().trim();
      if (!lower.startsWith('georgian_bar_design:')) continue;
      final id = lower.substring('georgian_bar_design:'.length).trim();
      final index = georgianBarDesignIds.indexOf(id);
      if (index >= 0) return index;
    }
    return null;
  }

  static bool hasMesh({
    required Iterable<String> technicalTags,
    required Iterable<String> displayTags,
  }) {
    final tags = [
      ...technicalTags,
      ...displayTags,
    ].map((tag) => tag.toLowerCase().trim());
    for (final tag in tags) {
      if (tag == 'window_mesh:yes' ||
          tag == 'window_fly_mesh:yes' ||
          tag == 'mesh: yes' ||
          tag == 'zigzag fly mesh: yes') {
        return true;
      }
      if (tag == 'window_mesh:no' ||
          tag == 'window_fly_mesh:no' ||
          tag == 'mesh: no' ||
          tag == 'zigzag fly mesh: no') {
        return false;
      }
    }
    return false;
  }

  static int panelCount(Iterable<String> technicalTags, String windowTypeId) {
    for (final tag in technicalTags) {
      final lower = tag.toLowerCase().trim();
      if (!lower.startsWith('window_panels:')) continue;
      final parsed = int.tryParse(lower.substring('window_panels:'.length));
      if (parsed != null && parsed > 0) return parsed;
    }
    if (windowTypeId == 'fixed_window') return 1;
    return 2;
  }
}

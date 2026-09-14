class WindowEstimateDraft {
  const WindowEstimateDraft({
    required this.windowName,
    required this.width,
    required this.height,
    required this.glazingIndex,
    required this.isGeorgianBarEnabled,
    required this.georgianBarDesignIndex,
    required this.frameWidth,
    required this.frameColorIndex,
    required this.glassType,
    required this.glassColorIndex,
    required this.glassThickness,
    required this.gauge,
    this.pricingFields = const {},
  });

  factory WindowEstimateDraft.defaults() {
    return const WindowEstimateDraft(
      windowName: '',
      width: '0ft',
      height: '0ft',
      glazingIndex: 0,
      isGeorgianBarEnabled: true,
      georgianBarDesignIndex: null,
      frameWidth: '60mm',
      frameColorIndex: 0,
      glassType: 'Non Tampered',
      glassColorIndex: 0,
      glassThickness: '60mm',
      gauge: '2.5mm',
    );
  }

  factory WindowEstimateDraft.fromJson(Map<String, dynamic> json) {
    final defaults = WindowEstimateDraft.defaults();
    return WindowEstimateDraft(
      pricingFields: Map<String, dynamic>.from(json),
      windowName: (json['window_name'] ?? defaults.windowName).toString(),
      width: (json['width'] ?? defaults.width).toString(),
      height: (json['height'] ?? defaults.height).toString(),
      glazingIndex: (json['glazing_index'] is int)
          ? json['glazing_index'] as int
          : defaults.glazingIndex,
      isGeorgianBarEnabled: (json['is_georgian_bar_enabled'] is bool)
          ? json['is_georgian_bar_enabled'] as bool
          : defaults.isGeorgianBarEnabled,
      georgianBarDesignIndex: (json['georgian_bar_design_index'] is int)
          ? json['georgian_bar_design_index'] as int
          : defaults.georgianBarDesignIndex,
      frameWidth: (json['frame_width'] ?? defaults.frameWidth).toString(),
      frameColorIndex: (json['frame_color_index'] is int)
          ? json['frame_color_index'] as int
          : defaults.frameColorIndex,
      glassType: (json['glass_type'] ?? defaults.glassType).toString(),
      glassColorIndex: (json['glass_color_index'] is int)
          ? json['glass_color_index'] as int
          : defaults.glassColorIndex,
      glassThickness: (json['glass_thickness'] ?? defaults.glassThickness)
          .toString(),
      gauge: (json['gauge'] ?? defaults.gauge).toString(),
    );
  }

  final String windowName;
  final String width;
  final String height;
  final int glazingIndex;
  final bool isGeorgianBarEnabled;
  final int? georgianBarDesignIndex;
  final String frameWidth;
  final int frameColorIndex;
  final String glassType;
  final int glassColorIndex;
  final String glassThickness;
  final String gauge;
  final Map<String, dynamic> pricingFields;

  String displayLabel(int index) {
    final trimmed = windowName.trim();
    return trimmed.isEmpty ? 'Window ${index + 1}' : trimmed;
  }

  WindowEstimateDraft copyWith({
    String? windowName,
    String? width,
    String? height,
    int? glazingIndex,
    bool? isGeorgianBarEnabled,
    int? georgianBarDesignIndex,
    bool clearGeorgianBarDesignIndex = false,
    String? frameWidth,
    int? frameColorIndex,
    String? glassType,
    int? glassColorIndex,
    String? glassThickness,
    String? gauge,
  }) {
    return WindowEstimateDraft(
      windowName: windowName ?? this.windowName,
      pricingFields: pricingFields,
      width: width ?? this.width,
      height: height ?? this.height,
      glazingIndex: glazingIndex ?? this.glazingIndex,
      isGeorgianBarEnabled: isGeorgianBarEnabled ?? this.isGeorgianBarEnabled,
      georgianBarDesignIndex: clearGeorgianBarDesignIndex
          ? null
          : georgianBarDesignIndex ?? this.georgianBarDesignIndex,
      frameWidth: frameWidth ?? this.frameWidth,
      frameColorIndex: frameColorIndex ?? this.frameColorIndex,
      glassType: glassType ?? this.glassType,
      glassColorIndex: glassColorIndex ?? this.glassColorIndex,
      glassThickness: glassThickness ?? this.glassThickness,
      gauge: gauge ?? this.gauge,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      ...pricingFields,
      'window_name': windowName,
      'width': width,
      'height': height,
      'glazing_index': glazingIndex,
      'is_georgian_bar_enabled': isGeorgianBarEnabled,
      'georgian_bar_design_index': georgianBarDesignIndex,
      'frame_width': frameWidth,
      'frame_color_index': frameColorIndex,
      'glass_type': glassType,
      'glass_color_index': glassColorIndex,
      'glass_thickness': glassThickness,
      'gauge': gauge,
    };
  }
}

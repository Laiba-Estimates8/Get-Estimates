class LayoutBrief {
  LayoutBrief([Map<String, String> values = const {}])
    : values = Map.unmodifiable({...defaults, ...values});

  static const defaults = <String, String>{
    'city': '',
    'width': '',
    'depth': '',
    'unit': 'ft',
    'roadSide': 'Not sure',
    'floors': '2',
    'bedrooms': '4',
    'bathrooms': '3',
    'kitchens': '1',
    'parking': '1',
    'household': '4',
    'budget': '',
    'notes': '',
    'preferences': '',
  };
  final Map<String, String> values;
  String operator [](String key) => values[key] ?? '';
  LayoutBrief change(String key, String value) =>
      LayoutBrief({...values, key: value});
  String? validate(int step) {
    if (step == 0 || step == 3) {
      if (this['city'].trim().isEmpty || this['city'].length > 100) {
        return 'Enter your city (up to 100 characters).';
      }
      for (final key in ['width', 'depth']) {
        final number = double.tryParse(this[key]);
        if (number == null ||
            !number.isFinite ||
            number <= 0 ||
            number > 1000) {
          return 'Enter a valid $key greater than 0 and at most 1,000 ${this['unit']}.';
        }
      }
      if (!['ft', 'm'].contains(this['unit'])) return 'Choose feet or metres.';
      if (![
        'North',
        'South',
        'East',
        'West',
        'Not sure',
      ].contains(this['roadSide'])) {
        return 'Choose the road-facing side.';
      }
    }
    if (step == 1 || step == 3) {
      const bounds = {
        'floors': [1, 4],
        'bedrooms': [1, 20],
        'bathrooms': [1, 20],
        'kitchens': [1, 10],
        'parking': [0, 10],
        'household': [1, 50],
      };
      for (final entry in bounds.entries) {
        final count = int.tryParse(this[entry.key]);
        if (count == null || count < entry.value[0] || count > entry.value[1]) {
          return 'Check the ${entry.key} count.';
        }
      }
      if (this['budget'].length > 100 ||
          this['notes'].length > 3000 ||
          this['preferences'].length > 1000) {
        return 'Please shorten the budget, preferences or notes.';
      }
    }
    return null;
  }

  Map<String, Object> toPayload() => {
    for (final entry in values.entries)
      entry.key: ['width', 'depth'].contains(entry.key)
          ? double.parse(entry.value)
          : [
              'floors',
              'bedrooms',
              'bathrooms',
              'kitchens',
              'parking',
              'household',
            ].contains(entry.key)
          ? int.parse(entry.value)
          : entry.value.trim(),
  };
}

class LayoutReference {
  const LayoutReference({
    required this.name,
    required this.localPath,
    this.remotePath = '',
  });
  final String name;
  final String localPath;
  final String remotePath;
  Map<String, String> toJson() => {
    'name': name,
    'localPath': localPath,
    'remotePath': remotePath,
  };
  factory LayoutReference.fromJson(Map<String, dynamic> data) =>
      LayoutReference(
        name: data['name'] as String,
        localPath: data['localPath'] as String,
        remotePath: data['remotePath'] as String? ?? '',
      );
}

class LayoutDraft {
  LayoutDraft({
    required this.id,
    required this.brief,
    this.step = 0,
    List<LayoutReference> references = const [],
  }) : references = List.unmodifiable(references);
  final String id;
  final LayoutBrief brief;
  final int step;
  final List<LayoutReference> references;
  LayoutDraft copy({
    LayoutBrief? brief,
    int? step,
    List<LayoutReference>? references,
  }) => LayoutDraft(
    id: id,
    brief: brief ?? this.brief,
    step: step ?? this.step,
    references: references ?? this.references,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'brief': brief.values,
    'step': step,
    'references': references.map((r) => r.toJson()).toList(),
  };
  factory LayoutDraft.fromJson(Map<String, dynamic> data) => LayoutDraft(
    id: data['id'] as String,
    brief: LayoutBrief(Map<String, String>.from(data['brief'] as Map)),
    step: ((data['step'] as int?) ?? 0).clamp(0, 3),
    references: (data['references'] as List? ?? [])
        .map(
          (r) => LayoutReference.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList(),
  );
}

class LayoutPlanRequest {
  const LayoutPlanRequest({
    required this.id,
    required this.brief,
    required this.status,
    required this.createdAt,
    this.latestVersionId = '',
    this.staffNote = '',
    this.responseNote = '',
    this.fromCache = false,
  });
  final String id;
  final LayoutBrief brief;
  final String status;
  final DateTime createdAt;
  final String latestVersionId;
  final String staffNote;
  final String responseNote;
  final bool fromCache;
  String get statusLabel =>
      const {
        'submitted': 'Submitted',
        'needs_information': 'Needs information',
        'in_design': 'Generating concept',
        'under_review': 'Under review',
        'delivered': 'Concept ready',
        'revision_requested': 'Revision requested',
        'completed': 'Concept accepted',
      }[status] ??
      'Awaiting update';
}

class LayoutPlanVersion {
  const LayoutPlanVersion({
    required this.id,
    required this.title,
    required this.notes,
    required this.pdfPath,
    required this.createdAt,
  });
  final String id;
  final String title;
  final String notes;
  final String pdfPath;
  final DateTime createdAt;
}

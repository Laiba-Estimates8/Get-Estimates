class DesignImageAnalysis {
  const DesignImageAnalysis(
    this.description,
    this.features,
    this.specifications,
  );
  final String description;
  final List<String> features, specifications;
  factory DesignImageAnalysis.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) => (json[key] as List? ?? const [])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(12)
        .toList();
    final description = (json['description'] as String? ?? '').trim();
    if (description.isEmpty) {
      throw const FormatException(
        'AI returned an empty description. Try again.',
      );
    }
    return DesignImageAnalysis(
      description,
      strings('features'),
      strings('specifications'),
    );
  }
  String get text => [
    description,
    if (features.isNotEmpty)
      'Features\n${features.map((s) => '• $s').join('\n')}',
    if (specifications.isNotEmpty)
      'Specifications to confirm\n${specifications.map((s) => '• $s').join('\n')}',
  ].join('\n\n');
}

abstract interface class DesignImageAnalysisRepository {
  Future<DesignImageAnalysis> analyze(List<String> pictures, String context);
}

class AnalyzeDesignPictures {
  const AnalyzeDesignPictures(this.repository);
  final DesignImageAnalysisRepository repository;
  Future<DesignImageAnalysis> call(List<String> pictures, String context) {
    if (pictures.isEmpty) {
      throw const FormatException('Add a picture first, then tap AI.');
    }
    return repository.analyze(pictures.take(3).toList(), context);
  }
}

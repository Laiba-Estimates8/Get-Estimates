class DesignerLibraryDocument {
  DesignerLibraryDocument(this.id, Map<String, dynamic> fields, this.createdAt)
    : _fields = Map.unmodifiable(fields);
  final String id;
  final Map<String, dynamic> _fields;
  final DateTime createdAt;
  Map<String, dynamic> data() => _fields;

  String get status {
    final value = (_fields['status'] ?? 'pending')
        .toString()
        .trim()
        .toLowerCase();
    return ['', 'draft', 'submitted', 'review'].contains(value)
        ? 'pending'
        : value;
  }

  bool matches(String query, bool approved, {bool rejected = false}) =>
      status ==
          (rejected
              ? 'rejected'
              : approved
              ? 'approved'
              : 'pending') &&
      ['title', 'fileName', 'description', 'descriptionText']
          .map((key) => _fields[key])
          .whereType<String>()
          .join(' ')
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}

abstract interface class DesignerLibraryRepository {
  Stream<List<DesignerLibraryDocument>?> watchLibrary();
  Future<void> deleteDraft(String documentId);
}

class DeleteDesignerDraft {
  const DeleteDesignerDraft(this.repository);
  final DesignerLibraryRepository repository;
  Future<void> call(String documentId) {
    if (documentId.trim().isEmpty || documentId.contains('/')) {
      throw ArgumentError('Choose a valid design.');
    }
    return repository.deleteDraft(documentId);
  }
}

class WatchDesignerLibrary {
  const WatchDesignerLibrary(this.repository);
  final DesignerLibraryRepository repository;
  Stream<List<DesignerLibraryDocument>?> call() => repository.watchLibrary();
}

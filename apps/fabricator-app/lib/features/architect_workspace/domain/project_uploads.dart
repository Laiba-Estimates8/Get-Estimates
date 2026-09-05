import 'dart:math';

String newProjectUploadId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class ProjectUploadDraft {
  const ProjectUploadDraft({
    required this.operationId,
    required this.project,
    required this.assetPaths,
    required this.sessionKey,
    this.baseProject,
  });

  final String operationId;
  final Map<String, dynamic> project;
  final Map<String, dynamic>? baseProject;
  final List<String> assetPaths;
  final String sessionKey;
}

class PendingProjectUpload {
  const PendingProjectUpload({
    required this.id,
    required this.title,
    required this.status,
    this.error,
  });
  final String id;
  final String title;
  final String status;
  final String? error;
}

abstract interface class ProjectUploadsRepository {
  String captureSession();
  Stream<List<PendingProjectUpload>> watch();
  Future<void> enqueue(ProjectUploadDraft draft);
  Future<void> retry(String id);
  Future<void> discard(String id);
}

class ProjectUploadConflict implements Exception {
  const ProjectUploadConflict();
  @override
  String toString() =>
      'This project changed in the cloud. Upload kept on this device.';
}

bool projectValuesEqual(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every(
          (key) => b.containsKey(key) && projectValuesEqual(a[key], b[key]),
        );
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        Iterable<int>.generate(
          a.length,
        ).every((i) => projectValuesEqual(a[i], b[i]));
  }
  return a == b;
}

Map<String, dynamic> _projectSnapshot(Map<String, dynamic> project) => {
  'id': '',
  'title': 'Untitled project',
  'client': '',
  'status': 'Planning',
  'description': '',
  'descriptionHtml': '',
  'assetUrls': <String>[],
  ...project,
};

bool _sameProject(Map<String, dynamic> a, Map<String, dynamic> b) =>
    projectValuesEqual(_projectSnapshot(a), _projectSnapshot(b));

/// Returns null for a confirmed replay; never merges over a changed project.
Map<String, dynamic>? mergeProjectUpload({
  required Map<String, dynamic> workspace,
  required Map<String, dynamic> project,
  required Map<String, dynamic>? baseProject,
  required String operationId,
}) {
  final projects = ((workspace['projects'] as List?) ?? const [])
      .map((value) => Map<String, dynamic>.from(value as Map))
      .toList();
  final id = project['id'];
  final matches = projects.where((p) => p['id'] == id).toList();
  if (matches.length > 1) throw const ProjectUploadConflict();
  final existing = matches.firstOrNull;
  if (existing?['uploadOperationId'] == operationId) return null;
  var index = existing == null ? -1 : projects.indexOf(existing);
  if (baseProject == null) {
    if (existing != null) throw const ProjectUploadConflict();
  } else if ((baseProject['id'] ?? '') == '') {
    // Legacy projects have no ID: match the complete captured value, not index.
    final legacy = projects.where((p) => _sameProject(p, baseProject)).toList();
    if (existing != null || legacy.length != 1) {
      throw const ProjectUploadConflict();
    }
    index = projects.indexOf(legacy.single);
  } else if (existing == null || !_sameProject(existing, baseProject)) {
    throw const ProjectUploadConflict();
  }
  final updated = {
    ...?baseProject,
    ...project,
    'uploadOperationId': operationId,
  };
  if (index < 0) {
    projects.add(updated);
  } else {
    projects[index] = updated;
  }
  return {
    ...workspace,
    'projects': projects,
    'revision': ((workspace['revision'] as num?)?.toInt() ?? 0) + 1,
  };
}

/// Compatibility labels are grouped without rewriting older cloud records.
String architectProjectStatus(String value) {
  switch (value.trim().toLowerCase()) {
    case 'pending':
    case 'planning':
    case 'planned':
    case 'draft':
      return 'Pending';
    case 'closed':
    case 'completed':
    case 'archived':
      return 'Closed';
    default:
      return 'Active';
  }
}

import '../domain/project_uploads.dart';

class ProjectUploadUseCases {
  const ProjectUploadUseCases(this.repository);
  final ProjectUploadsRepository repository;
  String captureSession() => repository.captureSession();
  Stream<List<PendingProjectUpload>> watch() => repository.watch();
  Future<void> queue(ProjectUploadDraft draft) => repository.enqueue(draft);
  Future<void> retry(String id) => repository.retry(id);
  Future<void> discard(String id) => repository.discard(id);
}

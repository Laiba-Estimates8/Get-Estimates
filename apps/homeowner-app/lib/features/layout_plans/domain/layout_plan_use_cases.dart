import 'dart:typed_data';
import 'layout_plan.dart';
import 'layout_plan_repository.dart';

class LoadLayoutDraft {
  const LoadLayoutDraft(this.repository);
  final LayoutPlanRepository repository;
  Future<LayoutDraft> call({bool claimGuestDraft = false}) =>
      repository.loadDraft(claimGuestDraft: claimGuestDraft);
}

class SaveLayoutDraft {
  const SaveLayoutDraft(this.repository);
  final LayoutPlanRepository repository;
  Future<void> call(LayoutDraft draft) => repository.saveDraft(draft);
}

class SubmitLayoutPlan {
  const SubmitLayoutPlan(this.repository);
  final LayoutPlanRepository repository;
  Future<String> call(LayoutDraft draft) {
    final error = draft.brief.validate(3);
    if (error != null) throw FormatException(error);
    if (draft.references.length > 5) {
      throw const FormatException('Choose at most five references.');
    }
    if (repository.ownerUid == null) {
      throw StateError('Sign in before submitting.');
    }
    return repository.submit(draft);
  }
}

class GenerateLayoutConcept {
  const GenerateLayoutConcept(this.repository);
  final LayoutPlanRepository repository;
  Future<void> call(String requestId) {
    if (repository.ownerUid == null) {
      throw StateError('Sign in to generate your layout concept.');
    }
    return repository.generateConcept(requestId);
  }
}

class WatchLayoutPlans {
  const WatchLayoutPlans(this.repository);
  final LayoutPlanRepository repository;
  Stream<List<LayoutPlanRequest>> call() => repository.watchRequests();
  Stream<List<LayoutPlanVersion>> versions(String id) =>
      repository.watchVersions(id);
}

class RespondToLayoutPlan {
  const RespondToLayoutPlan(this.repository);
  final LayoutPlanRepository repository;
  Future<void> call(
    LayoutPlanRequest request, {
    required bool accept,
    String note = '',
  }) {
    if (request.status != 'delivered' || request.latestVersionId.isEmpty) {
      throw StateError('This version is no longer awaiting a response.');
    }
    if ((!accept && note.trim().isEmpty) || note.length > 3000) {
      throw const FormatException(
        'Describe your changes in 1–3,000 characters.',
      );
    }
    return repository.respond(request, accept: accept, note: note.trim());
  }
}

class AttachLayoutReference {
  const AttachLayoutReference(this.repository);
  final LayoutPlanRepository repository;
  Future<LayoutReference?> call() => repository.pickReference();
}

class ReadLayoutPdf {
  const ReadLayoutPdf(this.repository);
  final LayoutPlanRepository repository;
  Future<Uint8List> call(String path) => repository.readPdf(path);
}

import 'dart:typed_data';
import 'layout_plan.dart';

abstract interface class LayoutPlanRepository {
  String? get ownerUid;
  Stream<String?> get ownerChanges;
  Future<LayoutDraft> loadDraft({bool claimGuestDraft = false});
  Future<void> saveDraft(LayoutDraft draft);
  Future<void> clearDraft();
  Future<LayoutReference?> pickReference();
  Future<String> submit(LayoutDraft draft);
  Future<void> generateConcept(String requestId);
  Stream<List<LayoutPlanRequest>> watchRequests();
  Stream<List<LayoutPlanVersion>> watchVersions(String requestId);
  Future<void> respond(
    LayoutPlanRequest request, {
    required bool accept,
    required String note,
  });
  Future<Uint8List> readPdf(String path);
}

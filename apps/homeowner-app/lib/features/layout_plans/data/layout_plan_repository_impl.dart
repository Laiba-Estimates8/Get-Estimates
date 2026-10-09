import 'dart:typed_data';
import '../domain/layout_plan.dart';
import '../domain/layout_plan_repository.dart';
import 'layout_plan_local_source.dart';
import 'layout_plan_remote_source.dart';

class LayoutPlanRepositoryImpl implements LayoutPlanRepository {
  LayoutPlanRepositoryImpl({required this.local, required this.remote});
  final LayoutPlanLocalSource local;
  final LayoutPlanRemoteSource remote;
  @override
  String? get ownerUid => remote.uid;
  @override
  Stream<String?> get ownerChanges => remote.ownerChanges;
  @override
  Future<LayoutDraft> loadDraft({bool claimGuestDraft = false}) async {
    final owner = ownerUid;
    final existing = await local.read(owner);
    if (claimGuestDraft && owner != null && existing == null) {
      final guest = await local.read(null);
      if (guest != null) {
        await local.write(owner, guest);
        await local.write(null, null);
        return guest;
      }
    }
    return existing ?? LayoutDraft(id: remote.newId(), brief: LayoutBrief());
  }

  @override
  Future<void> saveDraft(LayoutDraft draft) => local.write(ownerUid, draft);
  @override
  Future<void> clearDraft() => local.write(ownerUid, null);
  @override
  Future<LayoutReference?> pickReference() => local.pick(ownerUid);
  @override
  Future<String> submit(LayoutDraft draft) async {
    final owner = ownerUid;
    if (owner == null) throw StateError('Sign in before submitting.');
    await local.write(owner, draft);
    final id = await remote.submit(owner, draft);
    // Clearing a local cache must not turn an acknowledged submission into failure.
    try {
      await local.write(owner, null);
    } catch (_) {
      /* Stable ID recovers on retry. */
    }
    return id;
  }

  @override
  Future<void> generateConcept(String requestId) {
    final owner = ownerUid;
    if (owner == null) throw StateError('Sign in to generate your layout concept.');
    return remote.generateConcept(owner, requestId);
  }

  @override
  Stream<List<LayoutPlanRequest>> watchRequests() =>
      ownerUid == null ? Stream.value([]) : remote.watch(ownerUid!);
  @override
  Stream<List<LayoutPlanVersion>> watchVersions(String requestId) =>
      ownerUid == null
      ? Stream.value([])
      : remote.versions(ownerUid!, requestId);
  @override
  Future<void> respond(
    LayoutPlanRequest request, {
    required bool accept,
    required String note,
  }) {
    final owner = ownerUid;
    if (owner == null) throw StateError('Sign in to respond.');
    return remote.respond(owner, request, accept, note);
  }

  @override
  Future<Uint8List> readPdf(String path) {
    final owner = ownerUid;
    if (owner == null) throw StateError('Sign in to view your plan.');
    return remote.pdf(owner, path);
  }
}

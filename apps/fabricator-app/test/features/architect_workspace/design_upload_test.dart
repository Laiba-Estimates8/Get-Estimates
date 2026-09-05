import 'dart:async';
import 'package:app/features/architect_workspace/domain/design_upload.dart';
import 'package:app/features/architect_workspace/presentation/cubit/design_upload_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryUploads implements DesignUploadRepository {
  final drafts = <DesignUploadDraft>[];
  Completer<void>? pending;
  bool fail = false;
  @override
  Future<void> submit(DesignUploadDraft draft) async {
    drafts.add(draft);
    if (fail) throw StateError('offline');
    await pending?.future;
  }
}
void main() {
  test('required room is validated before upload and selected tags are persisted', () async {
    final repo = MemoryUploads();
    final cubit = DesignUploadCubit(SubmitDesignUpload(repo));
    cubit.addPhotos(['a.jpg', 'b.jpg']);
    cubit.category('space_designer');
    await cubit.submit('Twin mirror bath', 'Textured white bathroom', 'white, mirror');
    expect(repo.drafts, isEmpty);
    expect(cubit.state.error, contains('subcategory'));
    cubit.subcategory('bathroom'); cubit.toggleTag('Floating');
    await cubit.submit('Twin mirror bath', 'Textured white bathroom', 'white, mirror, white');
    expect(repo.drafts.single.categoryTags, ['Floating']);
    expect(repo.drafts.single.keywords, ['white','mirror']);
    expect(cubit.state.complete, isTrue);
    await cubit.close();
  });
  test('photo batches append, cap at twelve, remove and choose cover', () async {
    final cubit = DesignUploadCubit(SubmitDesignUpload(MemoryUploads()));
    cubit.addPhotos(['a','b']); cubit.addPhotos(['b','c']);
    expect(cubit.state.paths, ['a','b','c']);
    cubit.makeCover(2); expect(cubit.state.paths, ['c','a','b']);
    cubit.removePhoto(1); expect(cubit.state.paths, ['c','b']);
    cubit.addPhotos(List.generate(15, (i) => 'new$i'));
    expect(cubit.state.paths.length, 12);
    expect(cubit.state.error, contains('12'));
    await cubit.close();
  });
  test('changing category or room clears incompatible tags and blocks stale tags', () async {
    final repo = MemoryUploads(); final submit = SubmitDesignUpload(repo);
    final cubit = DesignUploadCubit(submit);
    cubit.category('space_designer'); cubit.subcategory('bathroom'); cubit.toggleTag('Powder room');
    cubit.subcategory('toilet'); expect(cubit.state.tags, isEmpty);
    cubit.category('ceilings'); expect(cubit.state.subcategoryId, isNull);
    await expectLater(submit(const DesignUploadDraft(title:'A',description:'B',categoryId:'ceilings',paths:['a'])), throwsFormatException);
    await expectLater(submit(const DesignUploadDraft(title:'A',description:'B',categoryId:'space_designer',subcategoryId:'toilet',paths:['a'],categoryTags:['Powder room'])), throwsFormatException);
    expect(repo.drafts, isEmpty); await cubit.close();
  });
  test('saving locks duplicate submissions; failure retains selections for retry', () async {
    final repo = MemoryUploads()..pending = Completer<void>();
    final cubit = DesignUploadCubit(SubmitDesignUpload(repo));
    cubit.addPhotos(['a','b']); cubit.toggleTag('Modern');
    final upload = cubit.submit('Gate', 'Steel gate', 'steel');
    await cubit.submit('Gate', 'Steel gate', 'steel');
    cubit.removePhoto(0); cubit.category('room_door');
    expect(repo.drafts.length, 1); expect(cubit.state.paths.length, 2);
    repo.pending!.completeError(StateError('offline')); await upload;
    expect(cubit.state.error, isNotNull); expect(cubit.state.tags, ['Modern']);
    repo.pending = null; await cubit.submit('Gate', 'Steel gate', 'steel');
    expect(cubit.state.complete, isTrue); await cubit.close();
  });
}

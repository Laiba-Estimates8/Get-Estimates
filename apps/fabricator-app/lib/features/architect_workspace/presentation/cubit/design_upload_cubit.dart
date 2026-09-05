import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/architect_design_taxonomy.dart';
import '../../domain/design_upload.dart';

class DesignUploadState {
  const DesignUploadState({
    this.categoryId = 'main_gate',
    this.subcategoryId,
    this.paths = const [],
    this.tags = const [],
    this.saving = false,
    this.error,
    this.complete = false,
  });
  final String categoryId;
  final String? subcategoryId, error;
  final List<String> paths, tags;
  final bool saving, complete;
}

class DesignUploadCubit extends Cubit<DesignUploadState> {
  DesignUploadCubit(this.submitDesign, {this.initial})
    : super(
        DesignUploadState(
          categoryId: initial?.categoryId ?? 'main_gate',
          subcategoryId: initial?.subcategoryId,
          paths: initial?.paths ?? const [],
          tags: initial?.categoryTags ?? const [],
        ),
      );
  final DesignUploadDraft? initial;
  final SubmitDesignUpload submitDesign;
  void _update({
    String? categoryId,
    String? subcategoryId,
    bool resetSub = false,
    List<String>? paths,
    List<String>? tags,
    bool saving = false,
    String? error,
    bool complete = false,
  }) {
    if (isClosed) return;
    emit(
      DesignUploadState(
        categoryId: categoryId ?? state.categoryId,
        subcategoryId: resetSub ? null : subcategoryId ?? state.subcategoryId,
        paths: List.unmodifiable(paths ?? state.paths),
        tags: List.unmodifiable(tags ?? state.tags),
        saving: saving,
        error: error,
        complete: complete,
      ),
    );
  }

  void category(String id) {
    if (state.saving || ArchitectDesignTaxonomy.categoryById(id) == null) {
      return;
    }
    _update(categoryId: id, resetSub: true, tags: []);
  }

  void subcategory(String id) {
    if (state.saving) return;
    _update(subcategoryId: id, tags: []);
  }

  void toggleTag(String tag) {
    if (state.saving) return;
    final allowed = ArchitectDesignTaxonomy.tagGroups(
      state.categoryId,
      state.subcategoryId,
    ).expand((g) => g.options);
    if (!allowed.contains(tag)) return;
    _update(
      tags: state.tags.contains(tag)
          ? ([...state.tags]..remove(tag))
          : [...state.tags, tag],
    );
  }

  void addPhotos(List<String> paths) {
    if (state.saving) return;
    final combined = {...state.paths, ...paths}.toList();
    _update(
      paths: combined.take(12).toList(),
      error: combined.length > 12 ? 'You can add up to 12 pictures.' : null,
    );
  }

  void removePhoto(int index) {
    if (state.saving) return;
    _update(paths: [...state.paths]..removeAt(index));
  }

  void makeCover(int index) {
    if (state.saving) return;
    final paths = [...state.paths];
    final cover = paths.removeAt(index);
    paths.insert(0, cover);
    _update(paths: paths);
  }

  Future<void> submit(
    String title,
    String description,
    String keywords, {
    String descriptionHtml = '',
  }) async {
    if (state.saving || state.complete) return;
    _update(saving: true);
    try {
      await submitDesign(
        DesignUploadDraft(
          documentId: initial?.documentId,
          title: title.trim(),
          description: description.trim(),
          descriptionHtml: descriptionHtml,
          categoryId: state.categoryId,
          subcategoryId: state.subcategoryId,
          paths: state.paths,
          categoryTags: state.tags,
          keywords: keywords
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList(),
        ),
      );
      _update(complete: true);
    } on FormatException catch (e) {
      _update(error: e.message);
    } catch (_) {
      _update(
        error:
            'Upload could not finish. Your pictures and details are still here. Check your connection and retry.',
      );
    }
  }
}

import 'architect_design_taxonomy.dart';

class DesignUploadDraft {
  const DesignUploadDraft({
    this.documentId,
    required this.title,
    required this.description,
    this.descriptionHtml = '',
    required this.categoryId,
    this.subcategoryId,
    required this.paths,
    this.categoryTags = const [],
    this.keywords = const [],
  });
  final String? documentId;
  final String title, description, categoryId;
  final String descriptionHtml;
  final String? subcategoryId;
  final List<String> paths, categoryTags, keywords;
}

abstract interface class DesignUploadRepository {
  Future<void> submit(DesignUploadDraft draft);
}

class SubmitDesignUpload {
  const SubmitDesignUpload(this.repository);
  final DesignUploadRepository repository;
  Future<void> call(DesignUploadDraft draft) async {
    if (draft.paths.isEmpty || draft.paths.length > 12) {
      throw const FormatException('Choose between 1 and 12 pictures.');
    }
    if (draft.title.trim().isEmpty || draft.description.trim().isEmpty) {
      throw const FormatException('Add a design title and description.');
    }
    final category = ArchitectDesignTaxonomy.categoryById(draft.categoryId);
    if (category == null) throw const FormatException('Choose a category.');
    final hasSub = draft.subcategoryId?.isNotEmpty == true;
    if ((category.requiredSubcategory || hasSub) &&
        !category.subcategories.any((s) => s.id == draft.subcategoryId)) {
      throw FormatException('Choose a subcategory for ${category.label}.');
    }
    final allowed = ArchitectDesignTaxonomy.tagGroups(
      draft.categoryId,
      draft.subcategoryId,
    ).expand((group) => group.options).toSet();
    if (!draft.categoryTags.every(allowed.contains)) {
      throw const FormatException(
        'Select tags that match this category and subcategory.',
      );
    }
    await repository.submit(draft);
  }
}

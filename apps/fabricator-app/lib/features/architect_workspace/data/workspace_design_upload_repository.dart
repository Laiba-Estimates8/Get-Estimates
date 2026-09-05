import 'package:image_picker/image_picker.dart';
import '../domain/design_upload.dart';
import 'architect_workspace_store.dart';

class WorkspaceDesignUploadRepository implements DesignUploadRepository {
  const WorkspaceDesignUploadRepository();
  @override
  Future<void> submit(DesignUploadDraft draft) =>
      ArchitectWorkspaceStore.instance.saveDesignSet(
        documentId: draft.documentId,
        files: draft.paths.map((path) => XFile(path)).toList(),
        title: draft.title,
        categoryId: draft.categoryId,
        subcategoryId: draft.subcategoryId,
        description: draft.description,
        descriptionHtml: draft.descriptionHtml,
        tags: draft.keywords,
        categoryTags: draft.categoryTags,
        features: const [],
      );
}

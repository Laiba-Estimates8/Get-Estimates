import 'package:app/features/stories/data/services/fabricator_story_upload_preparer.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

class PublishFabricatorStoryUseCase {
  const PublishFabricatorStoryUseCase(this._repository, this._uploadPreparer);

  final StoriesRepository _repository;
  final FabricatorStoryUploadPreparer _uploadPreparer;

  Future<bool> call({
    required StoryComposerSource source,
    String caption = '',
  }) {
    return _repository.publishStory(source: source, caption: caption);
  }

  Future<bool> publishMediaFile({
    required String path,
    required StoryMediaType mediaType,
    String caption = '',
  }) async {
    final prepared = await _uploadPreparer.prepare(
      path: path,
      mediaType: mediaType,
    );
    try {
      final published = await _repository.publishMediaFile(
        path: prepared.path,
        mediaType: mediaType,
        caption: caption,
      );
      if (!published) await prepared.discard();
      return published;
    } catch (_) {
      await prepared.discard();
      rethrow;
    }
  }
}

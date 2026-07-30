import 'package:get_estimates_stories/get_estimates_stories.dart';

class PublishFabricatorStoryUseCase {
  const PublishFabricatorStoryUseCase(this._repository);

  final StoriesRepository _repository;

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
  }) {
    return _repository.publishMediaFile(
      path: path,
      mediaType: mediaType,
      caption: caption,
    );
  }
}

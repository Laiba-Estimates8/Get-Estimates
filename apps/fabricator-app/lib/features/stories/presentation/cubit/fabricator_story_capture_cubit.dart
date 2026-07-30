import 'package:app/features/stories/application/usecases/publish_fabricator_story_usecase.dart';
import 'package:app/features/stories/data/services/fabricator_recent_gallery_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

enum FabricatorStoryCaptureStatus {
  idle,
  resolving,
  previewing,
  publishing,
  published,
  failed,
}

enum FabricatorStoryGalleryStatus { initial, loading, loaded, denied, failed }

@immutable
class FabricatorStoryCaptureState {
  const FabricatorStoryCaptureState({
    this.status = FabricatorStoryCaptureStatus.idle,
    this.galleryStatus = FabricatorStoryGalleryStatus.initial,
    this.galleryImages = const <FabricatorGalleryThumbnail>[],
    this.previewPath,
    this.previewMediaType,
    this.errorMessage,
  });

  final FabricatorStoryCaptureStatus status;
  final FabricatorStoryGalleryStatus galleryStatus;
  final List<FabricatorGalleryThumbnail> galleryImages;
  final String? previewPath;
  final StoryMediaType? previewMediaType;
  final String? errorMessage;

  FabricatorStoryCaptureState copyWith({
    FabricatorStoryCaptureStatus? status,
    FabricatorStoryGalleryStatus? galleryStatus,
    List<FabricatorGalleryThumbnail>? galleryImages,
    String? previewPath,
    StoryMediaType? previewMediaType,
    String? errorMessage,
    bool clearError = false,
    bool clearPreview = false,
  }) {
    return FabricatorStoryCaptureState(
      status: status ?? this.status,
      galleryStatus: galleryStatus ?? this.galleryStatus,
      galleryImages: galleryImages ?? this.galleryImages,
      previewPath: clearPreview ? null : previewPath ?? this.previewPath,
      previewMediaType: clearPreview
          ? null
          : previewMediaType ?? this.previewMediaType,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FabricatorStoryCaptureState &&
            status == other.status &&
            galleryStatus == other.galleryStatus &&
            listEquals(galleryImages, other.galleryImages) &&
            previewPath == other.previewPath &&
            previewMediaType == other.previewMediaType &&
            errorMessage == other.errorMessage;
  }

  @override
  int get hashCode => Object.hash(
    status,
    galleryStatus,
    Object.hashAll(galleryImages),
    previewPath,
    previewMediaType,
    errorMessage,
  );
}

class FabricatorStoryCaptureCubit extends Cubit<FabricatorStoryCaptureState> {
  FabricatorStoryCaptureCubit(this._publishStory, this._recentGallery)
    : super(const FabricatorStoryCaptureState());

  final PublishFabricatorStoryUseCase _publishStory;
  final FabricatorRecentGalleryService _recentGallery;

  Future<void> loadRecentGallery() async {
    emit(
      state.copyWith(
        galleryStatus: FabricatorStoryGalleryStatus.loading,
        clearError: true,
      ),
    );
    try {
      final result = await _recentGallery.loadRecentMedia();
      if (isClosed) return;
      emit(
        state.copyWith(
          galleryStatus: result.access == FabricatorGalleryAccess.granted
              ? FabricatorStoryGalleryStatus.loaded
              : FabricatorStoryGalleryStatus.denied,
          galleryImages: result.images,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          galleryStatus: FabricatorStoryGalleryStatus.failed,
          errorMessage: 'Recent photos could not be loaded.',
        ),
      );
    }
  }

  void previewCapturedMedia(String path, StoryMediaType mediaType) {
    if (state.status == FabricatorStoryCaptureStatus.publishing) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.previewing,
        previewPath: path,
        previewMediaType: mediaType,
        clearError: true,
      ),
    );
  }

  Future<void> previewGalleryMedia(String assetId) async {
    if (state.status == FabricatorStoryCaptureStatus.publishing) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.resolving,
        clearError: true,
      ),
    );
    try {
      final media = await _recentGallery.resolveMedia(assetId);
      if (media == null || media.path.isEmpty) {
        throw StateError('Gallery media is unavailable.');
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          status: FabricatorStoryCaptureStatus.previewing,
          previewPath: media.path,
          previewMediaType: _storyMediaType(media.mediaType),
        ),
      );
    } catch (_) {
      _emitSelectionFailure();
    }
  }

  Future<void> pickGalleryMedia() async {
    if (state.status == FabricatorStoryCaptureStatus.publishing) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.resolving,
        clearError: true,
      ),
    );
    try {
      final media = await _recentGallery.pickMedia();
      if (isClosed) return;
      if (media == null) {
        emit(state.copyWith(status: FabricatorStoryCaptureStatus.idle));
        return;
      }
      emit(
        state.copyWith(
          status: FabricatorStoryCaptureStatus.previewing,
          previewPath: media.path,
          previewMediaType: _storyMediaType(media.mediaType),
        ),
      );
    } catch (_) {
      _emitSelectionFailure();
    }
  }

  Future<void> sharePreview({String? mediaPath}) async {
    final path = mediaPath ?? state.previewPath;
    final mediaType = state.previewMediaType;
    if (state.status == FabricatorStoryCaptureStatus.publishing ||
        path == null ||
        mediaType == null) {
      return;
    }
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.publishing,
        clearError: true,
      ),
    );
    try {
      final published = await _publishStory.publishMediaFile(
        path: path,
        mediaType: mediaType,
      );
      _emitPublishResult(published);
    } catch (_) {
      _emitPublishFailure();
    }
  }

  void discardPreview() {
    if (state.status == FabricatorStoryCaptureStatus.publishing) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.idle,
        clearPreview: true,
        clearError: true,
      ),
    );
  }

  Future<void> openGallerySettings() => _recentGallery.openSettings();

  void clearError() {
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.idle,
        clearError: true,
      ),
    );
  }

  StoryMediaType _storyMediaType(FabricatorGalleryMediaType mediaType) {
    return mediaType == FabricatorGalleryMediaType.video
        ? StoryMediaType.video
        : StoryMediaType.image;
  }

  void _emitPublishResult(bool published) {
    if (isClosed) return;
    if (!published) {
      _emitPublishFailure();
      return;
    }
    emit(state.copyWith(status: FabricatorStoryCaptureStatus.published));
  }

  void _emitPublishFailure() {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.failed,
        errorMessage:
            'The status could not be uploaded. Check your connection and try again.',
      ),
    );
  }

  void _emitSelectionFailure() {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: FabricatorStoryCaptureStatus.failed,
        errorMessage: 'The selected media could not be opened.',
      ),
    );
  }
}

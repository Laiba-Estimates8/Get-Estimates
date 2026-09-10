import 'dart:async';
import 'dart:io';

import 'package:app/core/di/injector.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/stories/data/services/fabricator_recent_gallery_service.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_story_capture_cubit.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:video_player/video_player.dart';
import 'package:video_trimmer/video_trimmer.dart';

class FabricatorStoryCameraPage extends StatefulWidget {
  const FabricatorStoryCameraPage({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => BlocProvider(
          create: (_) => getIt<FabricatorStoryCaptureCubit>(),
          child: const FabricatorStoryCameraPage(),
        ),
        transitionsBuilder: (_, animation, _, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(-1, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                    reverseCurve: Curves.easeInCubic,
                  ),
                ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  State<FabricatorStoryCameraPage> createState() =>
      _FabricatorStoryCameraPageState();
}

class _FabricatorStoryCameraPageState extends State<FabricatorStoryCameraPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _maximumVideoDuration = Duration(seconds: 60);

  CameraController? _cameraController;
  Future<void>? _cameraInitialization;
  Trimmer? _videoTrimmer;
  late final AnimationController _galleryAnimationController;
  late final Animation<Offset> _gallerySlideAnimation;
  List<CameraDescription> _cameras = const <CameraDescription>[];
  Timer? _recordingTimer;
  int _selectedCameraIndex = 0;
  String? _cameraError;
  bool _cameraPermissionDenied = false;
  bool _cameraInitializing = true;
  bool _galleryVisible = false;
  bool _isVideoMode = false;
  bool _isRecording = false;
  bool _isVideoPlaying = false;
  bool _videoPreviewLoading = false;
  bool _trimReady = false;
  bool _trimmingExporting = false;
  Duration _recordingElapsed = Duration.zero;
  double _trimStartMs = 0;
  double _trimEndMs = 0;
  String? _activePreviewPath;
  StoryMediaType? _activePreviewMediaType;
  String? _videoPreviewError;
  int _videoPreviewGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _galleryAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _gallerySlideAnimation =
        Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _galleryAnimationController,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );
    unawaited(_initializeMedia());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraGeneration++;
    _recordingTimer?.cancel();
    _galleryAnimationController.dispose();
    unawaited(_videoTrimmer?.videoPlayerController?.dispose());
    _videoTrimmer?.dispose();
    unawaited(_cameraController?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _cameraGeneration++;
      _recordingTimer?.cancel();
      _isRecording = false;
      final controller = _cameraController;
      _cameraController = null;
      unawaited(controller?.dispose());
      return;
    }
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_resumeMedia());
    }
  }

  Future<void> _initializeMedia() async {
    await Future.wait<void>([
      _initializeCamera(0),
      context.read<FabricatorStoryCaptureCubit>().loadRecentGallery(),
    ]);
  }

  Future<void> _resumeMedia() async {
    final initialization = _cameraInitialization;
    if (initialization != null) {
      try {
        await initialization;
      } catch (_) {}
    }
    if (!mounted) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      await _initializeCamera(_selectedCameraIndex);
    }
    if (!mounted) return;
    await context.read<FabricatorStoryCaptureCubit>().loadRecentGallery();
  }

  Future<void> _initializeCamera(int requestedIndex) async {
    final existing = _cameraInitialization;
    if (existing != null) {
      await existing;
      return;
    }
    final generation = ++_cameraGeneration;
    final initialization = _performCameraInitialization(
      requestedIndex,
      generation,
    );
    _cameraInitialization = initialization;
    try {
      await initialization;
    } finally {
      if (identical(_cameraInitialization, initialization)) {
        _cameraInitialization = null;
      }
    }
  }

  int _cameraGeneration = 0;

  Future<void> _performCameraInitialization(
    int requestedIndex,
    int generation,
  ) async {
    if (mounted) {
      setState(() {
        _cameraInitializing = true;
        _cameraError = null;
        _cameraPermissionDenied = false;
      });
    }
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        throw CameraException('no-camera', 'No camera is available.');
      }
      final preferredBackIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      final nextIndex = requestedIndex.clamp(0, _cameras.length - 1);
      _selectedCameraIndex = requestedIndex == 0 && preferredBackIndex >= 0
          ? preferredBackIndex
          : nextIndex;

      final previous = _cameraController;
      final controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: _isVideoMode,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _cameraController = controller;
      await previous?.dispose();
      await controller.initialize();
      if (!mounted ||
          generation != _cameraGeneration ||
          _cameraController != controller) {
        await controller.dispose();
        return;
      }
      setState(() => _cameraInitializing = false);
    } on CameraException catch (error) {
      if (!mounted || generation != _cameraGeneration) return;
      final permissionDenied = <String>{
        'CameraAccessDenied',
        'CameraAccessDeniedWithoutPrompt',
        'CameraAccessRestricted',
        'AudioAccessDenied',
        'AudioAccessDeniedWithoutPrompt',
        'AudioAccessRestricted',
      }.contains(error.code);
      setState(() {
        _cameraInitializing = false;
        _cameraPermissionDenied = permissionDenied;
        _cameraError = permissionDenied
            ? 'Camera and microphone access are required for status media.'
            : 'The camera could not be opened.';
      });
      debugPrint('Status camera initialization failed: ${error.code}');
    } catch (error) {
      if (!mounted || generation != _cameraGeneration) return;
      setState(() {
        _cameraInitializing = false;
        _cameraError = 'The camera could not be opened.';
      });
      debugPrint('Status camera initialization failed: $error');
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _cameraController;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }
    try {
      final photo = await controller.takePicture();
      if (!mounted) return;
      context.read<FabricatorStoryCaptureCubit>().previewCapturedMedia(
        photo.path,
        StoryMediaType.image,
      );
    } on CameraException {
      _showCaptureError('The photo could not be captured.');
    }
  }

  Future<void> _toggleVideoRecording() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (_isRecording) {
      await _finishVideoRecording();
      return;
    }
    try {
      await controller.startVideoRecording();
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _recordingElapsed = Duration.zero;
      });
      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || !_isRecording) {
          timer.cancel();
          return;
        }
        final elapsed = Duration(seconds: timer.tick);
        setState(() => _recordingElapsed = elapsed);
        if (elapsed >= _maximumVideoDuration) {
          timer.cancel();
          unawaited(_finishVideoRecording());
        }
      });
    } on CameraException {
      _showCaptureError('Video recording could not be started.');
    }
  }

  Future<void> _finishVideoRecording() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isRecordingVideo) return;
    _recordingTimer?.cancel();
    try {
      final video = await controller.stopVideoRecording();
      if (!mounted) return;
      setState(() => _isRecording = false);
      _cameraGeneration++;
      if (_cameraController == controller) {
        _cameraController = null;
      }
      await controller.dispose();
      await _waitForVideoFinalization(video.path);
      if (!mounted) return;
      context.read<FabricatorStoryCaptureCubit>().previewCapturedMedia(
        video.path,
        StoryMediaType.video,
      );
    } on CameraException {
      if (mounted) setState(() => _isRecording = false);
      _showCaptureError('The video could not be saved.');
    }
  }

  Future<void> _waitForVideoFinalization(String path) async {
    final file = File(path);
    var previousLength = -1;
    var stableChecks = 0;
    for (var attempt = 0; attempt < 24; attempt++) {
      try {
        final length = await file.length();
        final hasMp4Header = length >= 12 && await _hasMp4Header(file);
        if (length > 1024 && hasMp4Header && length == previousLength) {
          stableChecks++;
          if (stableChecks >= 4) return;
        } else {
          stableChecks = 0;
        }
        previousLength = length;
      } on FileSystemException {
        stableChecks = 0;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<bool> _hasMp4Header(File file) async {
    final handle = await file.open();
    try {
      final header = await handle.read(12);
      return header.length >= 8 &&
          header[4] == 0x66 &&
          header[5] == 0x74 &&
          header[6] == 0x79 &&
          header[7] == 0x70;
    } finally {
      await handle.close();
    }
  }

  Future<void> _switchCaptureMode() async {
    if (_isRecording || _cameraInitializing) return;
    await _closeGallery();
    if (!mounted) return;
    setState(() {
      _isVideoMode = !_isVideoMode;
    });
    await _initializeCamera(_selectedCameraIndex);
  }

  Future<void> _toggleGallery() async {
    if (_galleryVisible) {
      await _closeGallery();
      return;
    }
    setState(() => _galleryVisible = true);
    await _galleryAnimationController.forward(from: 0);
  }

  Future<void> _closeGallery() async {
    if (!_galleryVisible) return;
    await _galleryAnimationController.reverse();
    if (!mounted) return;
    setState(() => _galleryVisible = false);
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _cameraInitializing || _isRecording) return;
    final nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _initializeCamera(nextIndex);
  }

  Future<void> _syncPreviewVideo(FabricatorStoryCaptureState state) async {
    final generation = ++_videoPreviewGeneration;
    final previous = _videoTrimmer;
    _videoTrimmer = null;
    await previous?.videoPlayerController?.dispose();
    previous?.dispose();
    _isVideoPlaying = false;
    _trimReady = false;
    _trimStartMs = 0;
    _trimEndMs = 0;
    _videoPreviewLoading = false;
    _videoPreviewError = null;
    if (state.previewMediaType != StoryMediaType.video ||
        state.previewPath == null) {
      if (mounted) setState(() {});
      return;
    }
    _videoPreviewLoading = true;
    if (mounted) {
      setState(() {});
      await WidgetsBinding.instance.endOfFrame;
    }
    for (var attempt = 0; attempt < 3; attempt++) {
      final trimmer = Trimmer();
      _videoTrimmer = trimmer;
      try {
        await trimmer
            .loadVideo(videoFile: File(state.previewPath!))
            .timeout(const Duration(seconds: 8));
        if (!mounted || generation != _videoPreviewGeneration) {
          await trimmer.videoPlayerController?.dispose();
          trimmer.dispose();
          return;
        }
        final controller = trimmer.videoPlayerController;
        if (controller == null || !controller.value.isInitialized) {
          throw StateError('Video preview could not be initialized.');
        }
        _trimEndMs = controller.value.duration.inMilliseconds
            .clamp(0, 30000)
            .toDouble();
        await controller.play();
        _isVideoPlaying = true;
        _trimReady = true;
        _videoPreviewLoading = false;
        if (mounted) setState(() {});
        return;
      } catch (error) {
        await trimmer.videoPlayerController?.dispose();
        trimmer.dispose();
        if (_videoTrimmer == trimmer) {
          _videoTrimmer = null;
        }
        debugPrint(
          'Status video preview attempt ${attempt + 1} failed: $error',
        );
        if (attempt < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 750));
        }
      }
    }
    if (!mounted || generation != _videoPreviewGeneration) return;
    _videoPreviewLoading = false;
    _videoPreviewError =
        'This video could not be prepared. Please record it again.';
    if (mounted) setState(() {});
  }

  Future<void> _togglePreviewPlayback() async {
    final trimmer = _videoTrimmer;
    if (trimmer == null || !_trimReady) return;
    final isPlaying = await trimmer.videoPlaybackControl(
      startValue: _trimStartMs,
      endValue: _trimEndMs,
    );
    if (mounted) setState(() => _isVideoPlaying = isPlaying);
  }

  Future<void> _sharePreview(FabricatorStoryCaptureState state) async {
    if (state.previewMediaType != StoryMediaType.video) {
      await context.read<FabricatorStoryCaptureCubit>().sharePreview();
      return;
    }
    final trimmer = _videoTrimmer;
    final sourcePath = state.previewPath;
    final controller = trimmer?.videoPlayerController;
    if (trimmer == null ||
        sourcePath == null ||
        controller == null ||
        !_trimReady ||
        _trimmingExporting) {
      return;
    }
    setState(() => _trimmingExporting = true);
    try {
      await controller.pause();
      final durationMs = controller.value.duration.inMilliseconds.toDouble();
      final usesWholeVideo =
          _trimStartMs <= 1 && (_trimEndMs - durationMs).abs() <= 100;
      String uploadPath = sourcePath;
      if (!usesWholeVideo) {
        final output = Completer<String?>();
        await trimmer.saveTrimmedVideo(
          startValue: _trimStartMs,
          endValue: _trimEndMs,
          onSave: output.complete,
        );
        final trimmedPath = await output.future;
        if (trimmedPath == null || trimmedPath.isEmpty) {
          throw StateError('Video trim failed.');
        }
        uploadPath = trimmedPath;
      }
      if (!mounted) return;
      await context.read<FabricatorStoryCaptureCubit>().sharePreview(
        mediaPath: uploadPath,
      );
    } catch (_) {
      _showCaptureError('The trimmed video could not be prepared.');
    } finally {
      if (mounted) setState(() => _trimmingExporting = false);
    }
  }

  Future<void> _close() async {
    if (_isRecording && _cameraController?.value.isRecordingVideo == true) {
      _recordingTimer?.cancel();
      await _cameraController?.stopVideoRecording();
    }
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showCaptureError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      FabricatorStoryCaptureCubit,
      FabricatorStoryCaptureState
    >(
      listenWhen: (previous, current) =>
          previous.previewPath != current.previewPath ||
          previous.previewMediaType != current.previewMediaType ||
          previous.status != current.status,
      listener: (context, state) {
        final wasPreviewing = _activePreviewPath != null;
        if (state.previewPath != null) {
          _galleryAnimationController.value = 0;
          setState(() => _galleryVisible = false);
        }
        if (_activePreviewPath != state.previewPath ||
            _activePreviewMediaType != state.previewMediaType) {
          _activePreviewPath = state.previewPath;
          _activePreviewMediaType = state.previewMediaType;
          unawaited(_syncPreviewVideo(state));
        }
        if (wasPreviewing && state.previewPath == null) {
          unawaited(_resumeMedia());
        }
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (state.status == FabricatorStoryCaptureStatus.published) {
          _close();
          messenger?.showSnackBar(
            const SnackBar(content: Text('Status shared for 24 hours.')),
          );
          return;
        }
        if (state.status == FabricatorStoryCaptureStatus.failed) {
          messenger?.showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'The status could not be uploaded.',
              ),
            ),
          );
          context.read<FabricatorStoryCaptureCubit>().clearError();
        }
      },
      builder: (context, state) {
        final busy =
            state.status == FabricatorStoryCaptureStatus.resolving ||
            state.status == FabricatorStoryCaptureStatus.publishing;
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(child: _buildCameraBackground()),
                if (state.previewPath == null) ...[
                  _buildCameraChrome(busy),
                  if (_galleryVisible)
                    SlideTransition(
                      position: _gallerySlideAnimation,
                      child: _buildGallerySheet(state),
                    ),
                ] else
                  _buildMediaPreview(state),
                if (busy)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Color(0x77000000),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryGrStart,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCameraChrome(bool busy) {
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.2, 0.62, 1],
                  colors: [
                    Color(0x8A000000),
                    Color(0x18000000),
                    Color(0x12000000),
                    Color(0xB8000000),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 10,
          top: 8,
          child: IconButton(
            tooltip: 'Close status camera',
            onPressed: busy ? null : _close,
            icon: const Icon(Icons.close_rounded),
            color: Colors.white,
            disabledColor: Colors.white54,
            iconSize: 30,
          ),
        ),
        if (_cameras.length > 1)
          Positioned(
            right: 10,
            top: 8,
            child: IconButton(
              tooltip: 'Switch camera',
              onPressed: busy || _isRecording ? null : _switchCamera,
              icon: const Icon(Icons.cameraswitch_rounded),
              color: Colors.white,
              disabledColor: Colors.white54,
              iconSize: 28,
            ),
          ),
        if (_isRecording)
          Positioned(
            top: 18,
            left: 0,
            right: 0,
            child: Center(child: _RecordingTimer(elapsed: _recordingElapsed)),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 20,
          child: _CameraControlBar(
            enabled:
                !busy &&
                !_cameraInitializing &&
                _cameraController?.value.isInitialized == true,
            isVideoMode: _isVideoMode,
            isRecording: _isRecording,
            onGallery: _toggleGallery,
            onCapture: _isVideoMode ? _toggleVideoRecording : _capturePhoto,
            onModeSwitch: _switchCaptureMode,
          ),
        ),
      ],
    );
  }

  Widget _buildCameraBackground() {
    final controller = _cameraController;
    if (_cameraInitializing) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryGrStart),
        ),
      );
    }
    if (_cameraError != null ||
        controller == null ||
        !controller.value.isInitialized) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white70,
                  size: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  _cameraError ?? 'The camera could not be opened.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _cameraPermissionDenied
                      ? () => context
                            .read<FabricatorStoryCaptureCubit>()
                            .openGallerySettings()
                      : () => _initializeCamera(_selectedCameraIndex),
                  child: Text(
                    _cameraPermissionDenied ? 'Open settings' : 'Try again',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ColoredBox(
      color: Colors.black,
      child: ClipRect(
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: controller.value.previewSize?.height ?? 720,
              height: controller.value.previewSize?.width ?? 1280,
              child: CameraPreview(controller),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoPreviewFallback(FabricatorStoryCaptureState state) {
    if (_videoPreviewLoading || _videoPreviewError == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGrStart),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.video_file_outlined,
              color: Colors.white70,
              size: 46,
            ),
            const SizedBox(height: 14),
            Text(
              _videoPreviewError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => context
                      .read<FabricatorStoryCaptureCubit>()
                      .discardPreview(),
                  child: const Text('Record again'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => _syncPreviewVideo(state),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGrStart,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Retry preview'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaPreview(FabricatorStoryCaptureState state) {
    final path = state.previewPath!;
    final isVideo = state.previewMediaType == StoryMediaType.video;
    final trimmer = _videoTrimmer;
    final video = trimmer?.videoPlayerController;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: isVideo
                  ? video?.value.isInitialized == true
                        ? Center(
                            child: AspectRatio(
                              aspectRatio: video!.value.aspectRatio,
                              child: VideoPlayer(video),
                            ),
                          )
                        : _buildVideoPreviewFallback(state)
                  : Image.file(
                      File(path),
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 46,
                        ),
                      ),
                    ),
            ),
            if (isVideo && trimmer != null)
              Positioned(
                top: 62,
                left: 12,
                right: 12,
                child: _VideoTrimTimeline(
                  trimmer: trimmer,
                  mediaPath: path,
                  onStartChanged: (value) =>
                      setState(() => _trimStartMs = value),
                  onEndChanged: (value) => setState(() => _trimEndMs = value),
                  onPlaybackChanged: (value) =>
                      setState(() => _isVideoPlaying = value),
                ),
              ),
            if (isVideo && _trimReady)
              Center(
                child: _TransparentPlaybackButton(
                  isPlaying: _isVideoPlaying,
                  onPressed: _togglePreviewPlayback,
                ),
              ),
            Positioned(
              left: 10,
              top: 8,
              child: IconButton(
                tooltip: 'Back to camera',
                onPressed: () => context
                    .read<FabricatorStoryCaptureCubit>()
                    .discardPreview(),
                icon: const Icon(Icons.arrow_back_rounded),
                color: Colors.white,
                iconSize: 28,
              ),
            ),
            const Positioned(
              top: 19,
              left: 64,
              right: 64,
              child: Text(
                'Preview',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 22,
              child: SizedBox(
                width: 156,
                child: FilledButton.icon(
                  onPressed:
                      state.status == FabricatorStoryCaptureStatus.publishing ||
                          _trimmingExporting ||
                          (isVideo && !_trimReady)
                      ? null
                      : () => _sharePreview(state),
                  icon: const Icon(Icons.send_rounded, size: 19),
                  label: Text(
                    _trimmingExporting ? 'Preparing...' : 'Share status',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGrStart,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGallerySheet(FabricatorStoryCaptureState state) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.3,
      maxChildSize: 1,
      snap: true,
      snapSizes: const [0.3, 0.55, 1],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xFF151A18),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 18,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Recent media',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close gallery',
                        onPressed: _closeGallery,
                        icon: const Icon(Icons.close_rounded),
                        color: Colors.white70,
                      ),
                      TextButton.icon(
                        onPressed: () => context
                            .read<FabricatorStoryCaptureCubit>()
                            .pickGalleryMedia(),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 18,
                        ),
                        label: const Text('All media'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryGrStart,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: _buildGalleryContent(state, scrollController),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGalleryContent(
    FabricatorStoryCaptureState state,
    ScrollController scrollController,
  ) {
    switch (state.galleryStatus) {
      case FabricatorStoryGalleryStatus.initial:
      case FabricatorStoryGalleryStatus.loading:
        return _ScrollableGalleryMessage(
          controller: scrollController,
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.primaryGrStart),
          ),
        );
      case FabricatorStoryGalleryStatus.denied:
        return _ScrollableGalleryMessage(
          controller: scrollController,
          child: _GalleryMessage(
            icon: Icons.photo_library_outlined,
            message:
                'Media access is required to show recent photos and videos.',
            actionLabel: 'Open settings',
            onAction: () => context
                .read<FabricatorStoryCaptureCubit>()
                .openGallerySettings(),
          ),
        );
      case FabricatorStoryGalleryStatus.failed:
        return _ScrollableGalleryMessage(
          controller: scrollController,
          child: _GalleryMessage(
            icon: Icons.broken_image_outlined,
            message: 'Recent media could not be loaded.',
            actionLabel: 'Try again',
            onAction: () =>
                context.read<FabricatorStoryCaptureCubit>().loadRecentGallery(),
          ),
        );
      case FabricatorStoryGalleryStatus.loaded:
        if (state.galleryImages.isEmpty) {
          return _ScrollableGalleryMessage(
            controller: scrollController,
            child: const _GalleryMessage(
              icon: Icons.photo_library_outlined,
              message: 'No recent media',
            ),
          );
        }
        return GridView.builder(
          controller: scrollController,
          padding: const EdgeInsets.only(bottom: 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: state.galleryImages.length,
          itemBuilder: (context, index) {
            final media = state.galleryImages[index];
            return _GalleryThumbnail(
              media: media,
              onTap: () => context
                  .read<FabricatorStoryCaptureCubit>()
                  .previewGalleryMedia(media.id),
            );
          },
        );
    }
  }
}

class _VideoTrimTimeline extends StatelessWidget {
  const _VideoTrimTimeline({
    required this.trimmer,
    required this.mediaPath,
    required this.onStartChanged,
    required this.onEndChanged,
    required this.onPlaybackChanged,
  });

  final Trimmer trimmer;
  final String mediaPath;
  final ValueChanged<double> onStartChanged;
  final ValueChanged<double> onEndChanged;
  final ValueChanged<bool> onPlaybackChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xB8000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trim video - maximum 30 seconds',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                return TrimViewer(
                  key: ValueKey(mediaPath),
                  trimmer: trimmer,
                  viewerWidth: constraints.maxWidth,
                  viewerHeight: 54,
                  maxVideoLength: const Duration(seconds: 30),
                  showDuration: true,
                  durationTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  onChangeStart: onStartChanged,
                  onChangeEnd: onEndChanged,
                  onChangePlaybackState: onPlaybackChanged,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TransparentPlaybackButton extends StatelessWidget {
  const _TransparentPlaybackButton({
    required this.isPlaying,
    required this.onPressed,
  });

  final bool isPlaying;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause video preview' : 'Play video preview',
      child: Material(
        color: const Color(0x73000000),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          tooltip: isPlaying ? 'Pause preview' : 'Play preview',
          onPressed: onPressed,
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
          color: Colors.white,
          iconSize: 36,
          padding: const EdgeInsets.all(14),
        ),
      ),
    );
  }
}

class _CameraControlBar extends StatelessWidget {
  const _CameraControlBar({
    required this.enabled,
    required this.isVideoMode,
    required this.isRecording,
    required this.onGallery,
    required this.onCapture,
    required this.onModeSwitch,
  });

  final bool enabled;
  final bool isVideoMode;
  final bool isRecording;
  final VoidCallback onGallery;
  final VoidCallback onCapture;
  final VoidCallback onModeSwitch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 34, 30, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CaptureModeButton(
            tooltip: 'Open gallery',
            icon: Icons.photo_library_outlined,
            label: 'Gallery',
            onPressed: enabled && !isRecording ? onGallery : null,
          ),
          _CameraShutterButton(
            enabled: enabled,
            isVideoMode: isVideoMode,
            isRecording: isRecording,
            onPressed: onCapture,
          ),
          _CaptureModeButton(
            tooltip: isVideoMode
                ? 'Switch to photo mode'
                : 'Switch to video mode',
            icon: isVideoMode
                ? Icons.photo_camera_outlined
                : Icons.videocam_outlined,
            label: isVideoMode ? 'Photo' : 'Video',
            selected: isVideoMode,
            onPressed: enabled && !isRecording ? onModeSwitch : null,
          ),
        ],
      ),
    );
  }
}

class _CameraShutterButton extends StatelessWidget {
  const _CameraShutterButton({
    required this.enabled,
    required this.isVideoMode,
    required this.isRecording,
    required this.onPressed,
  });

  final bool enabled;
  final bool isVideoMode;
  final bool isRecording;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isVideoMode
          ? isRecording
                ? 'Stop video recording'
                : 'Start video recording'
          : 'Capture status photo',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 6,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: SizedBox.square(
            dimension: 72,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: isRecording ? 28 : 58,
                height: isRecording ? 28 : 58,
                decoration: BoxDecoration(
                  color: isVideoMode
                      ? const Color(0xFFE53935)
                      : Colors.transparent,
                  shape: isRecording ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: isRecording ? BorderRadius.circular(6) : null,
                  border: isVideoMode
                      ? null
                      : Border.all(
                          color: enabled
                              ? AppColors.primaryGrStart
                              : Colors.grey.shade400,
                          width: 3,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureModeButton extends StatelessWidget {
  const _CaptureModeButton({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          width: 68,
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? AppColors.primaryGrStart : Colors.white,
                size: 27,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.primaryGrStart : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordingTimer extends StatelessWidget {
  const _RecordingTimer({required this.elapsed});

  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xAA000000),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, color: Color(0xFFE53935), size: 10),
            const SizedBox(width: 6),
            Text(
              '00:$seconds',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryThumbnail extends StatelessWidget {
  const _GalleryThumbnail({required this.media, required this.onTap});

  final FabricatorGalleryThumbnail media;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isVideo = media.mediaType == FabricatorGalleryMediaType.video;
    return Semantics(
      button: true,
      label: isVideo ? 'Preview recent video' : 'Preview recent photo',
      child: Material(
        color: const Color(0xFF252B28),
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(media.bytes, fit: BoxFit.cover),
              if (isVideo)
                const Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0x99000000),
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              if (isVideo)
                Positioned(
                  right: 4,
                  bottom: 3,
                  child: Text(
                    _formatDuration(media.duration),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _ScrollableGalleryMessage extends StatelessWidget {
  const _ScrollableGalleryMessage({
    required this.controller,
    required this.child,
  });

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      physics: const ClampingScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}

class _GalleryMessage extends StatelessWidget {
  const _GalleryMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white54, size: 34),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryGrStart,
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

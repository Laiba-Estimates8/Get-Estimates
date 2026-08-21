import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:ar_flutter_plugin_2/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin_2/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin_2/datatypes/hittest_result_types.dart';
import 'package:ar_flutter_plugin_2/datatypes/node_types.dart';
import 'package:ar_flutter_plugin_2/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_2/models/ar_anchor.dart';
import 'package:ar_flutter_plugin_2/models/ar_hittest_result.dart';
import 'package:ar_flutter_plugin_2/models/ar_node.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

/// Shared live placement experience for every gallery category.
///
/// ARCore devices use anchored GLB placement. Devices without ARCore use the
/// camera placement fallback, so the user still gets a live room preview.
class HomeownerArPlacementPage extends StatefulWidget {
  const HomeownerArPlacementPage({super.key, required this.routeArguments});

  final Map<String, dynamic> routeArguments;

  @override
  State<HomeownerArPlacementPage> createState() =>
      _HomeownerArPlacementPageState();
}

class _HomeownerArPlacementPageState extends State<HomeownerArPlacementPage> {
  static const _capabilityChannel = MethodChannel(
    'get_estimates/device_capabilities',
  );

  ARSessionManager? _session;
  ARObjectManager? _objects;
  ARAnchorManager? _anchors;
  ARPlaneAnchor? _anchor;
  ARNode? _node;
  int _surfaceCount = 0;
  double _scale = 0.42;
  double _rotation = 0;
  bool _showPlanes = true;
  bool _isPlacing = false;
  bool _useCameraFallback = false;
  bool _checkingCapability = true;
  String _status = 'Move your phone slowly to scan the room';

  String get _title =>
      RouteArgs.string(widget.routeArguments, 'title') ?? 'Design preview';
  String get _category =>
      RouteArgs.string(widget.routeArguments, 'flowLabel') ??
      RouteArgs.string(widget.routeArguments, 'category') ??
      'Home design';
  String? get _modelUrl {
    final value = RouteArgs.string(widget.routeArguments, 'arModelUrl');
    final model = value?.trim() ?? '';
    return model.isEmpty ? null : model;
  }
  String? get _previewUrl =>
      RouteArgs.string(widget.routeArguments, 'previewImageUrl');
  String? get _fallbackPreviewUrl =>
      RouteArgs.string(widget.routeArguments, 'fallbackImageUrl');

  PlaneDetectionConfig get _planeConfig {
    final category = _category.toLowerCase();
    if (category.contains('ceiling')) return PlaneDetectionConfig.horizontal;
    if (RegExp(r'door|gate|window|grill|railing').hasMatch(category)) {
      return PlaneDetectionConfig.vertical;
    }
    return PlaneDetectionConfig.horizontalAndVertical;
  }

  bool get _hasExactModel => _modelUrl != null;

  @override
  void initState() {
    super.initState();
    _resolveCapability();
  }

  Future<void> _resolveCapability() async {
    var supported = false;
    try {
      final deviceSupportsAr =
          await _capabilityChannel.invokeMethod<bool>('isArCoreSupported') ??
          false;
      // Native placement is enabled only when this selected design has its
      // own category model. Never place a generic object for another design.
      supported = deviceSupportsAr && _hasExactModel;
    } catch (_) {
      supported = false;
    }
    if (!mounted) return;
    setState(() {
      _useCameraFallback = !supported;
      _checkingCapability = false;
      _status = supported
          ? 'Move your phone slowly to scan a surface for $_category'
          : _hasExactModel
              ? 'Camera preview is ready. Position this $_category design'
              : 'Showing the selected $_category design in camera preview';
    });
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_checkingCapability)
            const ColoredBox(
              color: Color(0xFF101814),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFFB7E6C9)),
              ),
            )
          else if (_useCameraFallback)
            _CameraPlacementFallback(
              category: _category,
              title: _title,
              previewImageUrl: _previewUrl,
              fallbackImageUrl: _fallbackPreviewUrl,
              onStatus: (value) {
                if (mounted) setState(() => _status = value);
              },
            )
          else
            ARView(
              onARViewCreated: _onArViewCreated,
              planeDetectionConfig: _planeConfig,
              permissionPromptDescription:
                  'Camera access is needed to place this design in your room.',
              permissionPromptButtonText: 'Allow camera',
            ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Colors.transparent, Color(0xAA000000)],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _topBar(),
                const Spacer(),
                _statusCard(),
                if (_useCameraFallback)
                  const SizedBox.shrink()
                else
                  _nativeControls(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          _circleButton(Icons.arrow_back_rounded, Navigator.of(context).pop),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _useCameraFallback ? 'LIVE ROOM PREVIEW' : 'VIEW IN YOUR ROOM',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  _title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (!_useCameraFallback)
            _circleButton(
              _showPlanes ? Icons.grid_4x4_rounded : Icons.grid_off_rounded,
              () {
                setState(() => _showPlanes = !_showPlanes);
                _session?.onInitialize(
                  showFeaturePoints: false,
                  showPlanes: _showPlanes,
                  showWorldOrigin: false,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _statusCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(
              _node == null ? Icons.touch_app_rounded : Icons.check_circle_rounded,
              color: const Color(0xFFB7E6C9),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _status,
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.25),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nativeControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: const BoxDecoration(
        color: Color(0xF218211D),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _categoryIcon(),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_category, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    Text(
                      _surfaceCount == 0 ? 'Scanning surfaces...' : '$_surfaceCount surfaces detected',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.62), fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (!_hasExactModel)
                const Tooltip(
                  message: 'Add arModelUrl to use the exact product model',
                  child: Icon(Icons.info_outline_rounded, color: Colors.white54),
                ),
            ],
          ),
          if (_node != null) ...[
            const SizedBox(height: 10),
            _slider(Icons.open_in_full_rounded, 'Size', _scale, 0.12, 1.2, (v) {
              setState(() => _scale = v);
              _node?.scale = Vector3.all(v);
            }),
            _slider(Icons.rotate_right_rounded, 'Angle', _rotation, -3.14, 3.14, (v) {
              setState(() => _rotation = v);
              _node?.eulerAngles = Vector3(0, v, 0);
            }),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _action(Icons.restart_alt_rounded, 'Reset', _resetPlacement)),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: _action(Icons.photo_camera_rounded, 'Save view', _saveSnapshot, filled: true)),
              const SizedBox(width: 10),
              _circleButton(Icons.arrow_forward_rounded, () => AppRouter.push(context, AppRouter.homeOwnerInspirationProductDetails, arguments: widget.routeArguments)),
            ],
          ),
          if (!_hasExactModel) ...[
            const SizedBox(height: 9),
            Text(
              'Preview mode · connect a product 3D model for exact placement',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  Widget _slider(IconData icon, String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 17),
        const SizedBox(width: 8),
        SizedBox(width: 40, child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11))),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF9CD5AF),
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              trackHeight: 3,
            ),
            child: Slider(value: value, min: min, max: max, onChanged: onChanged),
          ),
        ),
      ],
    );
  }

  Widget _categoryIcon() => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.primaryGrStart.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.view_in_ar_rounded, color: Color(0xFFB7E6C9)),
      );

  Widget _circleButton(IconData icon, VoidCallback onTap) => Material(
        color: Colors.black.withValues(alpha: 0.48),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(11), child: Icon(icon, color: Colors.white, size: 21)),
        ),
      );

  Widget _action(IconData icon, String label, VoidCallback onTap, {bool filled = false}) => Material(
        color: filled ? const Color(0xFF3C805D) : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 7),
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  void _onArViewCreated(ARSessionManager session, ARObjectManager objects, ARAnchorManager anchors, ARLocationManager _) {
    _session = session;
    _objects = objects;
    _anchors = anchors;
    try {
      session.onInitialize(showFeaturePoints: false, showPlanes: _showPlanes, showWorldOrigin: false);
      objects.onInitialize();
      session.onPlaneDetected = (count) {
        if (mounted) setState(() => _surfaceCount = count);
      };
      session.onPlaneOrPointTap = _onPlaneTap;
      if (mounted) setState(() => _status = 'Tap a highlighted surface to place the design');
    } catch (_) {
      if (mounted) setState(() => _status = 'AR tracking is unavailable. Return and try camera preview mode.');
    }
  }

  Future<void> _onPlaneTap(List<ARHitTestResult> results) async {
    if (_isPlacing || _anchors == null || _objects == null) return;
    final hit = results.cast<ARHitTestResult?>().firstWhere(
          (value) => value?.type == ARHitTestResultType.plane,
          orElse: () => null,
        );
    if (hit == null) {
      setState(() => _status = 'Tap a highlighted wall or floor surface');
      return;
    }
    setState(() {
      _isPlacing = true;
      _status = 'Placing design...';
    });
    if (_anchor != null) await _anchors!.removeAnchor(_anchor!);
    final anchor = ARPlaneAnchor(transformation: hit.worldTransform);
    if (await _anchors!.addAnchor(anchor) != true) {
      setState(() {
        _isPlacing = false;
        _status = 'Could not place here. Try another surface.';
      });
      return;
    }
    final node = ARNode(
      type: NodeType.webGLB,
      uri: _modelUrl!,
      name: 'get_estimates_design_${_category.toLowerCase().replaceAll(' ', '_')}',
      scale: Vector3.all(_scale),
      position: Vector3.zero(),
      eulerAngles: Vector3(0, _rotation, 0),
      data: {'title': _title, 'category': _category},
    );
    if (await _objects!.addNode(node, planeAnchor: anchor) == true) {
      setState(() {
        _anchor = anchor;
        _node = node;
        _isPlacing = false;
        _status = 'Placed. Adjust size or angle below.';
      });
    } else {
      await _anchors!.removeAnchor(anchor);
      setState(() {
        _isPlacing = false;
        _status = 'The selected $_category model could not load. Check its model URL.';
      });
    }
  }

  Future<void> _resetPlacement() async {
    if (_anchor != null) await _anchors?.removeAnchor(_anchor!);
    setState(() {
      _anchor = null;
      _node = null;
      _scale = 0.42;
      _rotation = 0;
      _status = 'Tap a highlighted surface to place the design';
    });
  }

  Future<void> _saveSnapshot() async {
    final image = await _session?.snapshot();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(image == null ? 'Place a design first' : 'AR view captured successfully'), behavior: SnackBarBehavior.floating),
    );
  }
}

class _CameraPlacementFallback extends StatefulWidget {
  const _CameraPlacementFallback({required this.category, required this.title, required this.previewImageUrl, required this.fallbackImageUrl, required this.onStatus});

  final String category;
  final String title;
  final String? previewImageUrl;
  final String? fallbackImageUrl;
  final ValueChanged<String> onStatus;

  @override
  State<_CameraPlacementFallback> createState() => _CameraPlacementFallbackState();
}

class _CameraPlacementFallbackState extends State<_CameraPlacementFallback> with SingleTickerProviderStateMixin {
  CameraController? _controller;
  late final AnimationController _entry;
  double _scale = 0.55;
  double _rotation = 0;
  Offset _offset = Offset.zero;
  double _startScale = 0.55;
  double _startRotation = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(vsync: this, duration: const Duration(milliseconds: 550))..forward();
    _openCamera();
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera available');
      final selected = cameras.firstWhere((camera) => camera.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final controller = CameraController(selected, ResolutionPreset.high, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _ready = true;
      });
      widget.onStatus('Camera ready. Drag the design to position it');
    } catch (_) {
      widget.onStatus('Camera could not open. Check camera permission in Settings');
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_ready && controller != null)
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(width: controller.value.previewSize?.height ?? 1, height: controller.value.previewSize?.width ?? 1, child: CameraPreview(controller)),
          )
        else
          const ColoredBox(color: Color(0xFF101814), child: Center(child: CircularProgressIndicator(color: Color(0xFFB7E6C9)))),
        if (_ready)
          AnimatedBuilder(
            animation: _entry,
            builder: (context, child) => Opacity(opacity: _entry.value, child: child),
            child: GestureDetector(
              onScaleStart: (_) {
                _startScale = _scale;
                _startRotation = _rotation;
              },
              onScaleUpdate: (details) {
                setState(() {
                  _offset += details.focalPointDelta;
                  _scale = (_startScale * details.scale).clamp(0.18, 1.8);
                  _rotation = _startRotation + details.rotation;
                });
                widget.onStatus('Design moved. Pinch to resize and twist to rotate');
              },
              child: Center(
                child: Transform.translate(
                  offset: _offset,
                  child: Transform.rotate(angle: _rotation, child: Transform.scale(scale: _scale, child: _designPreview())),
                ),
              ),
            ),
          ),
        if (_ready) Align(alignment: Alignment.bottomCenter, child: _controls()),
      ],
    );
  }

  Widget _designPreview() {
    final url = widget.previewImageUrl?.trim() ?? '';
    if (url.isEmpty) {
      return Container(
        width: 160,
        height: 160,
        decoration: BoxDecoration(color: const Color(0xFF3C805D).withValues(alpha: 0.84), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white, width: 2)),
        child: const Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 64),
      );
    }
    return Container(
      constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 2), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 20)]),
      clipBehavior: Clip.antiAlias,
      child: Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) {
          final fallback = widget.fallbackImageUrl?.trim() ?? '';
          if (fallback.isNotEmpty && fallback != url) {
            return Image.network(
              fallback,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_rounded,
                color: Colors.white,
                size: 64,
              ),
            );
          }
          return const Icon(
            Icons.broken_image_rounded,
            color: Colors.white,
            size: 64,
          );
        },
      ),
    );
  }

  Widget _controls() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      decoration: BoxDecoration(color: const Color(0xF218211D), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withValues(alpha: 0.12)), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 8))]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 11),
          Row(
            children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF9CD5AF).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.view_in_ar_rounded, color: Color(0xFFB7E6C9), size: 22)),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)), const SizedBox(height: 3), Text('Live room preview', style: TextStyle(color: Colors.white.withValues(alpha: 0.58), fontSize: 11))])),
              _liveBadge(),
              IconButton(tooltip: 'Reset placement', onPressed: () => setState(() { _scale = 0.55; _rotation = 0; _offset = Offset.zero; }), icon: const Icon(Icons.restart_alt_rounded, color: Colors.white70)),
            ],
          ),
          _slider(Icons.open_in_full_rounded, 'Size', _scale, 0.18, 1.8, (v) => setState(() => _scale = v)),
          _slider(Icons.rotate_right_rounded, 'Angle', _rotation, -3.14, 3.14, (v) => setState(() => _rotation = v)),
          const SizedBox(height: 4),
          Text('Drag to position  ·  pinch to resize  ·  twist to rotate', style: TextStyle(color: Colors.white.withValues(alpha: 0.52), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _liveBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: const Color(0xFF9CD5AF).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF9CD5AF).withValues(alpha: 0.28))),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.circle, color: Color(0xFF9CD5AF), size: 7), SizedBox(width: 5), Text('LIVE', style: TextStyle(color: Color(0xFFB7E6C9), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.7))]),
      );

  Widget _slider(IconData icon, String label, double value, double min, double max, ValueChanged<double> onChanged) => Row(
        children: [
          Icon(icon, color: Colors.white70, size: 17),
          const SizedBox(width: 9),
          SizedBox(width: 38, child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11))),
          Expanded(child: SliderTheme(data: SliderTheme.of(context).copyWith(activeTrackColor: const Color(0xFF9CD5AF), inactiveTrackColor: Colors.white24, thumbColor: Colors.white, trackHeight: 3), child: Slider(value: value, min: min, max: max, onChanged: onChanged))),
        ],
      );
}

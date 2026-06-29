import 'dart:io' show Platform;

import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:ar_flutter_plugin_2/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin_2/datatypes/hittest_result_types.dart';
import 'package:ar_flutter_plugin_2/datatypes/node_types.dart';
import 'package:ar_flutter_plugin_2/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_2/models/ar_hittest_result.dart';
import 'package:ar_flutter_plugin_2/models/ar_node.dart';
import 'package:ar_flutter_plugin_2/widgets/ar_view.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Fullscreen AR: ray through the yellow dot to a **wall plane**, then place the window GLB.
///
/// [modelUrl] must be an `https://` GLB URL (e.g. mesh API or signed Storage URL). On iOS the
/// plugin scales GLB children by `0.01`; procedural meshes are in metres, so we post-scale by 100 on iOS.
class HomeOwnerArWindowPlaceView extends StatefulWidget {
  const HomeOwnerArWindowPlaceView({super.key, required this.modelUrl});

  final String modelUrl;

  @override
  State<HomeOwnerArWindowPlaceView> createState() =>
      _HomeOwnerArWindowPlaceViewState();
}

class _HomeOwnerArWindowPlaceViewState
    extends State<HomeOwnerArWindowPlaceView> {
  ARSessionManager? _arSession;
  ARObjectManager? _arObjects;
  ARNode? _placed;

  bool _busy = false;
  String? _errorMessage;
  bool _anySurfaceTracked = false;

  @override
  void dispose() {
    final placed = _placed;
    final objects = _arObjects;
    if (placed != null && objects != null) {
      objects.removeNode(placed);
    }
    _arSession?.dispose();
    super.dispose();
  }

  void _onArViewCreated(
    ARSessionManager session,
    ARObjectManager objects,
    ARAnchorManager anchors,
    ARLocationManager location,
  ) {
    _arSession = session;
    _arObjects = objects;
    session.onPlaneOrPointTap = (_) {};
    session.onPlaneDetected = (_) {
      if (!mounted) return;
      setState(() => _anySurfaceTracked = true);
    };
    session.onInitialize(
      showAnimatedGuide: false,
      showFeaturePoints: false,
      showPlanes: true,
      handleTaps: false,
      handlePans: false,
      handleRotation: false,
    );
    objects.onInitialize();
  }

  /// iOS SceneKit path applies `0.01` scale to GLB children; metre-sized GLBs need correction.
  static Matrix4 _placementTransform(ARHitTestResult hit) {
    final world = Matrix4.copy(hit.worldTransform);
    if (!kIsWeb && Platform.isIOS) {
      final s = Matrix4.identity()
        ..setEntry(0, 0, 100)
        ..setEntry(1, 1, 100)
        ..setEntry(2, 2, 100);
      return world * s;
    }
    return world;
  }

  Future<void> _placeAtScreenCenter() async {
    final session = _arSession;
    final objects = _arObjects;
    final url = widget.modelUrl.trim();
    if (!kShowArWindowPlaceFeature ||
        session == null ||
        objects == null ||
        url.isEmpty) {
      return;
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      setState(() {
        _errorMessage =
            'AR needs a direct http(s) GLB link. Regenerate or use a hosted URL.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      final hits = await session.hitTestScreenCenter();
      if (!mounted) return;
      final planeHits =
          hits.where((h) => h.type == ARHitTestResultType.plane).toList()
            ..sort((a, b) => a.distance.compareTo(b.distance));
      if (planeHits.isEmpty) {
        setState(() {
          _errorMessage =
              'No wall/floor plane at the dot. Scan the wall until mesh appears, '
              'aim the yellow marker on the opening, then Place.';
        });
        return;
      }
      final hit = planeHits.first;
      final placed = _placed;
      if (placed != null) {
        objects.removeNode(placed);
        _placed = null;
      }

      final node = ARNode(
        type: NodeType.webGLB,
        uri: url,
        transformation: _placementTransform(hit),
      );
      final ok = await objects.addNode(node);
      if (!mounted) return;
      if (ok == true) {
        _placed = node;
        setState(() => _errorMessage = null);
      } else {
        setState(() {
          _errorMessage =
              'Could not load the model. Check your network and that the link is a valid GLB.';
        });
      }
    } catch (error, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerArWindowPlaceView',
        operation: 'placeWindowAtScreenCenter',
        errorCategory: 'ArWindowPlacementError',
        message: 'AR window placement failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.medium,
      );
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not place the window right now. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clearPlacement() {
    final placed = _placed;
    final objects = _arObjects;
    if (placed != null && objects != null) {
      objects.removeNode(placed);
      _placed = null;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ARView(
          onARViewCreated: _onArViewCreated,
          planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
        ),
        const Center(child: _ArReticleDot()),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.92),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Aim the yellow dot at the wall where the window sits. '
                        'When a grid appears on the wall, tap Place window.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: Color(0xFF334155),
                        ),
                      ),
                      if (_anySurfaceTracked)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Plane tracked — you can place the model.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.green.shade800,
                              height: 1.2,
                            ),
                          ),
                        ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: !_busy && kShowArWindowPlaceFeature
                        ? _placeAtScreenCenter
                        : null,
                    icon: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.view_in_ar_outlined),
                    label: Text(_busy ? 'Loading model…' : 'Place window'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _busy ? null : _clearPlacement,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: const Text('Remove placement'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArReticleDot extends StatelessWidget {
  const _ArReticleDot();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEA00),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black87, width: 2),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 6,
                  spreadRadius: 1,
                  color: Color(0x66000000),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'aim here',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.yellow.shade50,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

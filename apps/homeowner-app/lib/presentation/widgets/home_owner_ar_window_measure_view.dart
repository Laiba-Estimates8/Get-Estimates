import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:ar_flutter_plugin_2/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin_2/datatypes/hittest_result_types.dart';
import 'package:ar_flutter_plugin_2/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_2/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_2/models/ar_hittest_result.dart';
import 'package:ar_flutter_plugin_2/widgets/ar_view.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as v64;

/// Fullscreen AR: align each corner of the opening with the yellow centre dot,
/// tap **Pin corner** to raycast through the dot; after 4 corners, [onApply] gets metres.
class HomeOwnerArWindowMeasureView extends StatefulWidget {
  const HomeOwnerArWindowMeasureView({super.key, required this.onApply});

  final void Function(double widthM, double heightM) onApply;

  @override
  State<HomeOwnerArWindowMeasureView> createState() =>
      _HomeOwnerArWindowMeasureViewState();
}

class _HomeOwnerArWindowMeasureViewState
    extends State<HomeOwnerArWindowMeasureView> {
  ARSessionManager? _arSession;
  bool _pinningCorner = false;

  final List<v64.Vector3> _corners = [];
  String? _errorMessage;
  bool _anySurfaceTracked = false;

  @override
  void dispose() {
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

  void _consumeHits(List<ARHitTestResult> hits) {
    if (!kShowArWindowMeasureFeature || _corners.length >= 4) return;
    if (hits.isEmpty) return;

    final planeHits = hits
        .where((h) => h.type == ARHitTestResultType.plane)
        .toList();
    final hit = planeHits.isNotEmpty ? planeHits.first : hits.first;
    final t = hit.worldTransform.getTranslation();

    setState(() {
      _corners.add(t);
      _errorMessage = null;
    });
  }

  Future<void> _pinCornerAtScreenCenter() async {
    final session = _arSession;
    if (!kShowArWindowMeasureFeature ||
        session == null ||
        _corners.length >= 4 ||
        _pinningCorner) {
      return;
    }
    setState(() {
      _pinningCorner = true;
      _errorMessage = null;
    });
    try {
      final hits = await session.hitTestScreenCenter();
      if (!mounted) return;
      if (hits.isEmpty) {
        setState(() {
          _errorMessage =
              'Nothing at the dot. Aim the yellow marker on the corner on the '
              'wall — add light and hold steady — then Pin corner.';
        });
        return;
      }
      _consumeHits(hits);
    } catch (error, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerArWindowMeasureView',
        operation: 'pinCornerAtScreenCenter',
        errorCategory: 'ArMeasurementPinError',
        message: 'AR window measurement pin failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.medium,
        context: {'cornerCount': _corners.length},
      );
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not pin this corner right now. Hold steady and try again.';
      });
    } finally {
      if (mounted) setState(() => _pinningCorner = false);
    }
  }

  double _segmentM(List<v64.Vector3> p, int a, int b) {
    final session = _arSession;
    if (session == null) {
      return 0;
    }
    return session.getDistanceBetweenVectors(p[a], p[b]);
  }

  void _resetCorners() {
    setState(() {
      _corners.clear();
      _errorMessage = null;
      _anySurfaceTracked = false;
    });
  }

  void _apply() {
    if (_corners.length != 4) {
      return;
    }
    final w = (_segmentM(_corners, 0, 1) + _segmentM(_corners, 3, 2)) / 2.0;
    final h = (_segmentM(_corners, 1, 2) + _segmentM(_corners, 0, 3)) / 2.0;
    if (w <= 0 || h <= 0 || w > 50 || h > 50) {
      setState(() {
        _errorMessage =
            'Invalid size. Reset and align corners again (order: BL → BR → TR → TL).';
      });
      return;
    }
    widget.onApply(w, h);
  }

  @override
  Widget build(BuildContext context) {
    final step = _corners.length.clamp(0, 3);
    const shortHints = ['Bottom-left', 'Bottom-right', 'Top-right', 'Top-left'];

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
                      Text(
                        'Line up ${_corners.length + 1}: ${shortHints[step]} '
                        'under the yellow dot, then Pin corner (${_corners.length}/4).',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: Color(0xFF334155),
                        ),
                      ),
                      if (_anySurfaceTracked)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Surface mesh detected — you can Pin corners.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.green.shade800,
                              height: 1.2,
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        'Hold the corner behind the dot, keep the phone steady, '
                        'then tap Pin.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: Colors.grey.shade700,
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
                    onPressed: !_pinningCorner && _corners.length < 4
                        ? _pinCornerAtScreenCenter
                        : null,
                    icon: _pinningCorner
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.push_pin_outlined),
                    label: Text(
                      _pinningCorner
                          ? 'Measuring…'
                          : 'Pin corner (${_corners.length + 1}/4)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _pinningCorner ? null : _resetCorners,
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF15803d),
                          ),
                          onPressed: _corners.length == 4 ? _apply : null,
                          child: const Text('Use size'),
                        ),
                      ),
                    ],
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

/// Yellow reticle centred on the AR viewport (rays use this pixel on native).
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

/// Opens fullscreen AR and returns width/height in metres, or `null` if dismissed.
Future<Map<String, double>?> showHomeOwnerArWindowMeasureOverlay(
  BuildContext context,
) async {
  if (!kShowArWindowMeasureFeature) {
    return null;
  }
  return Navigator.of(context).push<Map<String, double>?>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black87,
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            title: const Text('AR measure'),
          ),
          body: HomeOwnerArWindowMeasureView(
            onApply: (widthM, heightM) {
              Navigator.of(
                ctx,
              ).pop(<String, double>{'widthM': widthM, 'heightM': heightM});
            },
          ),
        );
      },
    ),
  );
}

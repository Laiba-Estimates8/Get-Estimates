import 'package:app/app/router/app_router.dart';
import 'package:app/core/services/window_mesh_api_config.dart';
import 'package:app/data/services/window_mesh_api_client.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Collects window dimensions (metres), calls the procedural mesh API, opens GLB viewer.
///
/// Native AR plane measurement can be layered on later; generation stays async (no UI jank).
class HomeOwnerWindowMeshMeasurePage extends StatefulWidget {
  const HomeOwnerWindowMeshMeasurePage({super.key});

  static const designWidth = 375.0;
  static const designHeight = 812.0;

  static const _styleOptions = [
    ('default', 'Default'),
    ('colonial_04', 'Colonial 04'),
    ('modern_min', 'Modern minimal'),
    ('commercial_a', 'Commercial A'),
  ];

  @override
  State<HomeOwnerWindowMeshMeasurePage> createState() =>
      _HomeOwnerWindowMeshMeasurePageState();
}

class _HomeOwnerWindowMeshMeasurePageState
    extends State<HomeOwnerWindowMeshMeasurePage> {
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  String _styleId = HomeOwnerWindowMeshMeasurePage._styleOptions.first.$1;
  bool _submitting = false;
  late final WindowMeshApiClient _api;

  @override
  void initState() {
    super.initState();
    _api = WindowMeshApiClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final raw = ModalRoute.of(context)?.settings.arguments;
    if (raw is Map) {
      final w = raw['widthM'];
      final h = raw['heightM'];
      final s = raw['styleId']?.toString();
      if (w is num && _widthController.text.isEmpty) {
        _widthController.text = w.toStringAsFixed(3);
      }
      if (h is num && _heightController.text.isEmpty) {
        _heightController.text = h.toStringAsFixed(3);
      }
      if (s != null &&
          s.isNotEmpty &&
          HomeOwnerWindowMeshMeasurePage._styleOptions.any((e) => e.$1 == s)) {
        _styleId = s;
      }
    }
  }

  @override
  void dispose() {
    _api.close();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  double? _parseMeters(String raw) => double.tryParse(raw.trim());

  Future<void> _generate() async {
    if (_submitting) return;
    if (!WindowMeshApiConfig.isConfigured) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Window mesh API is not configured. Set WINDOW_MESH_API_BASE_URL.',
          ),
        ),
      );
      return;
    }
    final w = _parseMeters(_widthController.text);
    final h = _parseMeters(_heightController.text);
    if (w == null || h == null || w <= 0 || h <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid width and height in metres.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final map = await _api.generateWindowMesh(
        widthM: w,
        heightM: h,
        styleId: _styleId,
      );
      if (!mounted) return;
      final src = WindowMeshApiClient.resolvedModelSrc(
        modelUrl: map['model_url'] as String?,
        modelPath: map['model_path'] as String?,
      );
      await Navigator.of(context).pushNamed(
        AppRouter.homeOwnerWindowGlbViewer,
        arguments: {'modelSrc': src, 'title': 'Window preview'},
      );
    } on WindowMeshApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Generate failed (${e.statusCode})')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Generate failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerWindowMeshMeasurePage.designWidth,
      designHeight: HomeOwnerWindowMeshMeasurePage.designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                homeOwnerTabletInset(data),
                data.sy(18) + MediaQuery.paddingOf(context).top,
                homeOwnerTabletInset(data),
                data.homeOwnerShellNavOverlayHeight(context) + data.sy(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        borderRadius: BorderRadius.circular(data.sr(10)),
                        child: Container(
                          width: data.sr(36),
                          height: data.sr(36),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black54),
                            borderRadius: BorderRadius.circular(data.sr(10)),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: data.sr(16),
                          ),
                        ),
                      ),
                      SizedBox(width: data.sx(12)),
                      Expanded(
                        child: Text(
                          '3D window measure',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: data.sp(22).clamp(18.0, 22.0),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: data.sy(14)),
                  Text(
                    'Enter opening size in metres, then generate a procedural GLB '
                    '(serverless-friendly).',
                    style: TextStyle(
                      fontSize: data.sp(13).clamp(11.0, 13.0),
                      color: const Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                  if (kDebugMode) ...[
                    SizedBox(height: data.sy(8)),
                    Text(
                      'Debug API: ${WindowMeshApiConfig.baseUrl}',
                      style: TextStyle(
                        fontSize: data.sp(11).clamp(10.0, 11.0),
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                  SizedBox(height: data.sy(22)),
                  _field(
                    data,
                    label: 'Width (m)',
                    controller: _widthController,
                  ),
                  SizedBox(height: data.sy(14)),
                  _field(
                    data,
                    label: 'Height (m)',
                    controller: _heightController,
                  ),
                  SizedBox(height: data.sy(18)),
                  Text(
                    'Style',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                    ),
                  ),
                  SizedBox(height: data.sy(8)),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(12)),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _styleId,
                        isExpanded: true,
                        padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
                        items: [
                          for (final e
                              in HomeOwnerWindowMeshMeasurePage._styleOptions)
                            DropdownMenuItem(value: e.$1, child: Text(e.$2)),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _styleId = v);
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(28)),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: data.sy(14)),
                      backgroundColor: const Color(0xFF4E8F70),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(data.sr(12)),
                      ),
                    ),
                    onPressed: _submitting ? null : _generate,
                    child: _submitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'Generate 3D window',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(15).clamp(13.0, 15.0),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: HomeOwnerNavTab.home,
                disableActiveState: true,
                useViewPaddingBottomInset: true,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _field(
    ResponsivePageData data, {
    required String label,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: data.sp(14).clamp(12.0, 14.0),
          ),
        ),
        SizedBox(height: data.sy(6)),
        TextField(
          controller: controller,
          scrollPadding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + data.sy(24),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            hintText: 'e.g. 1.524',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
          ),
        ),
      ],
    );
  }
}

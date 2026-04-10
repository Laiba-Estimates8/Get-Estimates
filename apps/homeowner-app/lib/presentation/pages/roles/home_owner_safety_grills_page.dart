import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/data/services/home_owner_category_backend_service.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

import 'package:flutter/material.dart';

class HomeOwnerSafetyGrillsPage extends StatefulWidget {
  const HomeOwnerSafetyGrillsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSafetyGrillsPage> createState() =>
      _HomeOwnerSafetyGrillsPageState();
}

class _HomeOwnerSafetyGrillsPageState extends State<HomeOwnerSafetyGrillsPage> {
  int? _selectedStyleIndex;
  bool _isNavigating = false;

  late List<_FrontElevationStyle> _styles;

  bool _didPrecache = false;

  static List<_FrontElevationStyle> _mergeFrontElevations(dynamic raw) {
    final defaults = HomeOwnerCategoryMap.safetyGrillsFrontElevation;
    final byId = {for (final e in defaults) e.id: e};
    if (raw is! List || raw.isEmpty) {
      return [
        for (final e in defaults)
          _FrontElevationStyle(
            id: e.id,
            label: e.label,
            imageAsset: e.imageAsset!,
          ),
      ];
    }
    final out = <_FrontElevationStyle>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id'] as String?;
      final label = item['label'] as String?;
      if (id == null || label == null) continue;
      final def = byId[id];
      final asset = def?.imageAsset ?? defaults.first.imageAsset!;
      final resolved = resolveFirestoreImageUri(
        Map<String, dynamic>.from(item),
      )?.trim();
      final urlStr =
          (resolved != null && resolved.isNotEmpty) ? resolved : null;
      out.add(
        _FrontElevationStyle(
          id: id,
          label: label,
          imageAsset: asset,
          imageUrl: urlStr,
        ),
      );
    }
    if (out.isEmpty) {
      return [
        for (final e in defaults)
          _FrontElevationStyle(
            id: e.id,
            label: e.label,
            imageAsset: e.imageAsset!,
          ),
      ];
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    _styles = _mergeFrontElevations(null);
    _loadElevations();
  }

  Future<void> _loadElevations() async {
    try {
      final config = await HomeOwnerCategoryBackendService()
          .fetchCategoryConfig();
      final subs = config['subCategories'];
      final raw = subs is Map ? subs['safety_grills_front_elevation'] : null;
      final merged = _mergeFrontElevations(raw);
      if (!mounted) return;
      setState(() => _styles = merged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final s in _styles) {
          final u = s.imageUrl;
          if (u != null &&
              u.isNotEmpty &&
              !u.trim().startsWith('data:image/')) {
            precacheImage(
              NetworkImage(u),
              context,
              onError: (Object e, StackTrace? s) {
                /* ignore failed CDN / offline precache */
              },
            );
          }
        }
      });
    } catch (_) {
      /* keep bundled defaults */
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecache) return;
    _didPrecache = true;
    for (final style in _styles) {
      precacheImage(AssetImage(style.imageAsset), context);
    }
  }

  Widget _buildImageLayer(_FrontElevationStyle style) {
    final url = style.imageUrl;
    if (url != null && url.isNotEmpty) {
      return FirestoreImage(
        uri: url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: Image.asset(
          style.imageAsset,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }
    return Image.asset(
      style.imageAsset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final increasedCardHeight = data.sy(190).clamp(188.0, 216.0);
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                (isProgressFlow ? footerHeight : bottomNavHeight) + data.sy(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(27)),
                  Center(
                    child: Text(
                      'Front Elevation Style',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(40).clamp(26.0, 40.0),
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(12)),
                  Center(
                    child: Text(
                      'Choose your home Front  Elevation',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF646464),
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(16).clamp(13.0, 16.0),
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(21)),
                  ...List.generate(_styles.length, (index) {
                    final style = _styles[index];
                    final selected = _selectedStyleIndex == index;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == _styles.length - 1 ? 0 : data.sy(14),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(data.sr(16)),
                        onTap: () => _onFrontElevationTap(
                          selectedIndex: index,
                          selectedStyle: style.label,
                          args: args,
                        ),
                        child: Container(
                          height: increasedCardHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(data.sr(16)),
                            border: selected
                                ? Border.all(
                                    color: const Color(0xFFD3D7DC),
                                    width: 2,
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: selected
                                    ? const Color(0x33000000)
                                    : const Color(0x22000000),
                                blurRadius: selected ? 16 : 4,
                                spreadRadius: selected ? 1 : 0,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(data.sr(16)),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _buildImageLayer(style),
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(16),
                                    ),
                                    gradient: selected
                                        ? const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0x14000000),
                                              Color(0x24000000),
                                            ],
                                          )
                                        : null,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.bottomLeft,
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      data.sx(10),
                                      0,
                                      data.sx(10),
                                      data.sy(8),
                                    ),
                                    child: Text(
                                      style.label,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            if (isProgressFlow)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildFooter(data),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.home,
                  includeBottomInset: false,
                  disableActiveState: true,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF090909)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: const Color(0xFF090909),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    return Container(
      height: navHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(data.sr(16)),
          topRight: Radius.circular(data.sr(16)),
        ),
        boxShadow: const [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      padding: EdgeInsets.only(left: data.sx(25), right: data.sx(12)),
      child: Row(children: [_ProgressStepper(data: data, activeStep: 0)]),
    );
  }

  Future<void> _onFrontElevationTap({
    required int selectedIndex,
    required String selectedStyle,
    required Map<String, dynamic> args,
  }) async {
    if (_isNavigating) return;
    setState(() {
      _selectedStyleIndex = selectedIndex;
      _isNavigating = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final id = _styles[selectedIndex].id;
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerSafetyGrillsStyle,
      arguments: {
        ...args,
        'frontElevationStyle': selectedStyle,
        'safetyGrillsFrontElevationId': id,
      },
    );
    if (!mounted) return;
    setState(() {
      _isNavigating = false;
      _selectedStyleIndex = null;
    });
  }
}

class _FrontElevationStyle {
  const _FrontElevationStyle({
    required this.id,
    required this.label,
    required this.imageAsset,
    this.imageUrl,
  });

  final String id;
  final String label;
  final String imageAsset;
  final String? imageUrl;
}

class _FooterDot extends StatelessWidget {
  const _FooterDot({required this.active, required this.data});

  final bool active;
  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: data.sr(10),
      height: data.sr(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? const Color(0xFF4C8F70) : const Color(0xFFD9D9D9),
      ),
    );
  }
}

class _ProgressStepper extends StatelessWidget {
  const _ProgressStepper({required this.data, required this.activeStep});

  final ResponsivePageData data;
  final int activeStep;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: data.sx(117).clamp(110.0, 117.0),
      child: Row(
        children: [
          _FooterDot(active: activeStep >= 0, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 1, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 2, data: data),
        ],
      ),
    );
  }
}

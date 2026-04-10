import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/data/services/home_owner_category_backend_service.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

import 'package:flutter/material.dart';

class HomeOwnerSafetyGrillsStylePage extends StatefulWidget {
  const HomeOwnerSafetyGrillsStylePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSafetyGrillsStylePage> createState() =>
      _HomeOwnerSafetyGrillsStylePageState();
}

class _HomeOwnerSafetyGrillsStylePageState
    extends State<HomeOwnerSafetyGrillsStylePage> {
  int? _selectedStyleIndex;
  bool _isNavigating = false;
  bool _didPrecache = false;

  static const _styleCardAsset = 'assets/images/safety_grills_style_bg.png';

  late List<_SafetyGrillsStyleItem> _styles;

  static List<_SafetyGrillsStyleItem> _mergeSafetyGrillStyles(dynamic raw) {
    final defaults = HomeOwnerCategoryMap.safetyGrillsStyles;
    if (raw is! List || raw.isEmpty) {
      return [
        for (final e in defaults)
          _SafetyGrillsStyleItem(id: e.id, label: e.label),
      ];
    }
    final out = <_SafetyGrillsStyleItem>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id'] as String?;
      final label = item['label'] as String?;
      if (id == null || label == null) continue;
      final resolved = resolveFirestoreImageUri(
        Map<String, dynamic>.from(item),
      )?.trim();
      final urlStr =
          (resolved != null && resolved.isNotEmpty) ? resolved : null;
      out.add(_SafetyGrillsStyleItem(id: id, label: label, imageUrl: urlStr));
    }
    if (out.isEmpty) {
      return [
        for (final e in defaults)
          _SafetyGrillsStyleItem(id: e.id, label: e.label),
      ];
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    _styles = _mergeSafetyGrillStyles(null);
    _loadStyles();
  }

  Future<void> _loadStyles() async {
    try {
      final config = await HomeOwnerCategoryBackendService()
          .fetchCategoryConfig();
      final subs = config['subCategories'];
      final raw = subs is Map ? subs['safety_grills_styles'] : null;
      final merged = _mergeSafetyGrillStyles(raw);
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
      /* keep defaults */
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecache) return;
    _didPrecache = true;
    precacheImage(const AssetImage(_styleCardAsset), context);
  }

  Widget _buildCardImage(_SafetyGrillsStyleItem style) {
    final url = style.imageUrl;
    if (url != null && url.isNotEmpty) {
      return FirestoreImage(
        uri: url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: Image.asset(
          _styleCardAsset,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }
    return Image.asset(
      _styleCardAsset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? 'Safety Grills';
    final styleTitle = '$flowLabel Style';
    final styleSubtitle = 'Choose your $flowLabel Style';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsStylePage._designWidth,
      designHeight: HomeOwnerSafetyGrillsStylePage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final responsiveNavSpacer = isProgressFlow
            ? (data.height * 0.24).clamp(120.0, 220.0)
            : (data.height * 0.2).clamp(140.0, 260.0);
        final stickyNavHeight = isProgressFlow ? footerHeight : bottomNavHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: stickyNavHeight,
              child: IgnorePointer(
                child: Container(
                  height: responsiveNavSpacer,
                  color: Colors.transparent,
                ),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                (isProgressFlow ? footerHeight : bottomNavHeight) +
                    data.sy(20) +
                    responsiveNavSpacer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(27)),
                  Center(
                    child: Text(
                      styleTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(40).clamp(26.0, 40.0),
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(12)),
                  Center(
                    child: Text(
                      styleSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF646464),
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(16).clamp(13.0, 16.0),
                        shadows: const [
                          Shadow(
                            color: Color(0x30000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(64)),
                  Center(
                    child: SizedBox(
                      width: data.sx(268).clamp(256.0, 280.0),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _styles.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: data.sx(12),
                          mainAxisSpacing: data.sy(13),
                          childAspectRatio: 128 / 135,
                        ),
                        itemBuilder: (context, index) {
                          final style = _styles[index];
                          final selected = _selectedStyleIndex == index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(data.sr(16)),
                            onTap: () => _onStyleTap(
                              selectedIndex: index,
                              selectedStyle: style.label,
                              selectedStyleId: style.id,
                              flowKind: flowKind,
                              flowLabel: flowLabel,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  data.sr(16),
                                ),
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
                                        : const Color(0x40000000),
                                    blurRadius: selected ? 14 : 4,
                                    spreadRadius: selected ? 1 : 0,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  data.sr(16),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _buildCardImage(style),
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(16),
                                        ),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            selected
                                                ? const Color(0x16000000)
                                                : Colors.transparent,
                                            selected
                                                ? const Color(0x2A000000)
                                                : Colors.black.withValues(
                                                    alpha: 0.18,
                                                  ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Center(
                                      child: Text(
                                        style.label,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                          fontWeight: FontWeight.w700,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x66000000),
                                              blurRadius: 4,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            if (isProgressFlow)
              Positioned(
                left: 0,
                right: 0,
                bottom: -data.bottomOffset,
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

  Future<void> _onStyleTap({
    required int selectedIndex,
    required String selectedStyle,
    required String selectedStyleId,
    required String flowKind,
    required String flowLabel,
  }) async {
    if (_isNavigating) return;
    setState(() {
      _selectedStyleIndex = selectedIndex;
      _isNavigating = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    await _goToInspirationGallery(
      selectedStyle: selectedStyle,
      selectedStyleId: selectedStyleId,
      flowKind: flowKind,
      flowLabel: flowLabel,
    );
    if (!mounted) return;
    setState(() {
      _isNavigating = false;
      _selectedStyleIndex = null;
    });
  }

  Future<void> _goToInspirationGallery({
    required String selectedStyle,
    required String selectedStyleId,
    required String flowKind,
    required String flowLabel,
  }) async {
    final routeArgs = RouteArgs.fromContext(context);
    final feId =
        RouteArgs.string(routeArgs, 'safetyGrillsFrontElevationId') ?? '';
    final galleryArgs = <String, dynamic>{
      'materialType': 'UPVC',
      'flowKind': flowKind,
      'flowLabel': flowLabel,
    };
    if (flowKind == 'mainGate') {
      galleryArgs['mainGateStyle'] = selectedStyle;
    } else if (flowKind == 'safetyGrills') {
      galleryArgs['safetyGrillsStyle'] = selectedStyle;
      galleryArgs['safetyGrillsStyleId'] = selectedStyleId;
      galleryArgs['safetyGrillsFrontElevationId'] = feId;
    } else {
      galleryArgs['selectedStyle'] = selectedStyle;
    }
    await Navigator.of(
      context,
    ).pushNamed(AppRouter.homeOwnerInspirationGallery, arguments: galleryArgs);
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
    final totalFooterHeight = navHeight + data.bottomOffset;
    return Container(
      height: totalFooterHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(data.sr(16)),
          topRight: Radius.circular(data.sr(16)),
        ),
        boxShadow: const [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          data.sx(25),
          0,
          data.sx(12),
          data.bottomOffset,
        ),
        child: Row(children: [_ProgressStepper(data: data, activeStep: 1)]),
      ),
    );
  }
}

class _SafetyGrillsStyleItem {
  const _SafetyGrillsStyleItem({
    required this.id,
    required this.label,
    this.imageUrl,
  });

  final String id;
  final String label;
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
              color: activeStep >= 1
                  ? const Color(0xFF4C8F70)
                  : const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 1, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: activeStep >= 2
                  ? const Color(0xFF4C8F70)
                  : const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 2, data: data),
        ],
      ),
    );
  }
}

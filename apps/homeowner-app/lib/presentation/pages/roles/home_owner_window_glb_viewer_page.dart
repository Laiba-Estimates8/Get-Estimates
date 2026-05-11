import 'package:app/app/router/app_router.dart';
import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

bool _canOfferNativeArPlace(String modelSrc) {
  if (!kShowArWindowPlaceFeature || kIsWeb) return false;
  if (defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }
  final trimmed = modelSrc.trim();
  return trimmed.startsWith('http://') || trimmed.startsWith('https://');
}

/// Full-screen-ish GLB preview via [model_viewer_plus] (WebView-based 3D).
class HomeOwnerWindowGlbViewerPage extends StatelessWidget {
  const HomeOwnerWindowGlbViewerPage({super.key});

  static const designWidth = 375.0;
  static const designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final map = args is Map ? args : const <dynamic, dynamic>{};
    final modelSrc = map['modelSrc']?.toString() ?? '';
    final title = map['title']?.toString() ?? 'Window preview';

    return ResponsivePage(
      designWidth: designWidth,
      designHeight: designHeight,
      backgroundColor: const Color(0xFF1E293B),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        return Stack(
          fit: StackFit.expand,
          children: [
            if (modelSrc.isEmpty)
              Center(
                child: Text(
                  'Missing model URL',
                  style: TextStyle(color: Colors.white, fontSize: data.sp(16)),
                ),
              )
            else
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + data.sy(8),
                  bottom: data.homeOwnerShellNavOverlayHeight(context),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  child: ModelViewer(
                    src: modelSrc,
                    alt: title,
                    ar: false,
                    autoRotate: true,
                    cameraControls: true,
                    backgroundColor: const Color(0xFF334155),
                    loading: Loading.eager,
                    debugLogging: false,
                  ),
                ),
              ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + data.sy(6),
              left: data.sx(8),
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(data.sr(10)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(10)),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(10),
                      vertical: data.sy(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.close, size: 18),
                        SizedBox(width: data.sx(6)),
                        Text(
                          'Close',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(14).clamp(12.0, 14.0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (modelSrc.isNotEmpty && _canOfferNativeArPlace(modelSrc))
              Positioned(
                top: MediaQuery.paddingOf(context).top + data.sy(6),
                right: data.sx(8),
                child: Material(
                  color: const Color(0xFF4E8F70).withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(data.sr(10)),
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        AppRouter.homeOwnerArWindowPlace,
                        arguments: <String, Object?>{
                          'modelSrc': modelSrc,
                        },
                      );
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(10),
                        vertical: data.sy(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.view_in_ar_outlined,
                              color: Colors.white, size: 18),
                          SizedBox(width: data.sx(6)),
                          Text(
                            'Place in room',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: data.sp(13).clamp(12.0, 13.0),
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
}

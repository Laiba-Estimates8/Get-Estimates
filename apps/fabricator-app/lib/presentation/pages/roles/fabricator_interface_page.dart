import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/inspiration_gallery_active_query.dart';
import 'package:app/core/fabricator/inspiration_repository.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/saved_projects_store.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorInterfacePage extends StatelessWidget {
  const FabricatorInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF2F4F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final isTablet = data.width >= 700;
        final bottomNavHeight = data.fabricatorBottomNavOuterHeight;
        final contentHorizontalPadding = isTablet
            ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
            : data.sx(24).clamp(16.0, 32.0).toDouble();

        final topInset = MediaQuery.viewPaddingOf(context).top;
        final bgImageHeight = data.sy(380).clamp(320.0, 420.0);

        // Top-bar metrics (shared between fixed bar and hero padding)
        final topBarHeight = data.sr(44).clamp(40.0, 48.0);
        final topBarTopPad = topInset + data.sy(10).clamp(8.0, 14.0);

        // ── Tray top: pulled up vs before (was bgImageHeight - sy(24))
        // Now sits closer to the hero text — roughly 55–60% of bg height.
        final trayTop = (bgImageHeight * 0.58).clamp(
          topBarTopPad + topBarHeight + data.sy(80),
          bgImageHeight - data.sy(8),
        );

        return Stack(
          children: [
            // ── 1. Fixed Background Image & Overlay ──────────────────
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: bgImageHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/fabricator_header_bg.png',
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x99000000),
                          Color(0x40000000),
                          Color(0x33000000),
                        ],
                        stops: [0.0, 0.42, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── 2. Hero Text (sits on top of bg, below top-bar) ───────
            Positioned(
              left: 0,
              right: 0,
              top: topBarTopPad + topBarHeight + data.sy(4),
              bottom: data.height - trayTop,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: contentHorizontalPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(height: data.sy(14).clamp(10.0, 18.0)),
                    _FabricatorHeroTypoSequence(
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: data.sp(26).clamp(22.0, 32.0),
                        height: 1.15,
                        shadows: const [
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: data.sy(8)),
                    // Center(
                    //   child: Icon(
                    //     Icons.keyboard_arrow_up_rounded,
                    //     color: Colors.white,
                    //     size: data.sr(32).clamp(28.0, 36.0),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),

            // ── 3. Fixed White Tray (does NOT scroll with page) ───────
            Positioned(
              left: 0,
              right: 0,
              top: trayTop,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(data.sr(24)),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 16,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(data.sr(24)),
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      0,
                      data.sy(32).clamp(24.0, 40.0),
                      0,
                      bottomNavHeight + data.sy(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Action Buttons
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: contentHorizontalPadding,
                          ),
                          child: Column(
                            children: [
                              _HeroActionButton(
                                data: data,
                                height: isTablet
                                    ? data.sy(52).clamp(46.0, 58.0)
                                    : data.sy(44).clamp(40.0, 48.0),
                                label: 'Bid on Estimates',
                                icon: Icons.gavel_rounded,
                                textColor: const Color(0xFF4E8F70),
                                usePrimaryGradientForeground: true,
                                backgroundColor: Colors.white,
                                borderColor: const Color(0xFFD7DDD9),
                                onTap: () {
                                  Navigator.of(context)
                                      .pushNamed(AppRouter.fabricatorEstimates);
                                },
                              ),
                              SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
                              _HeroActionButton(
                                data: data,
                                height: isTablet
                                    ? data.sy(52).clamp(46.0, 58.0)
                                    : data.sy(44).clamp(40.0, 48.0),
                                label: "Let's Calculate",
                                icon: Icons.calculate_outlined,
                                textColor: Colors.white,
                                backgroundColor: const Color(0xFF4E8F70),
                                usePrimaryGradientBackground: true,
                                borderColor: Colors.transparent,
                                onTap: () {
                                  showDialog<void>(
                                    context: context,
                                    barrierDismissible: true,
                                    barrierColor: Colors.transparent,
                                    builder: (dialogContext) =>
                                        const _ComingSoonDialog(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: data.sy(24).clamp(20.0, 32.0)),

                        // Estimator Card
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: contentHorizontalPadding,
                          ),
                          child: _EstimatorCard(data: data, isTablet: isTablet),
                        ),
                        SizedBox(height: data.sy(16).clamp(12.0, 18.0)),

                        // Inspiration Gallery
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: contentHorizontalPadding,
                          ),
                          child: _InspirationGalleryCard(
                            data: data,
                            isTablet: isTablet,
                          ),
                        ),
                        SizedBox(height: data.sy(16).clamp(12.0, 18.0)),

                        // Active Projects
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: contentHorizontalPadding,
                          ),
                          child: StreamBuilder<List<FabricatorProjectCardData>>(
                            stream: FabricatorBidProjectsRepository.instance
                                .watchMyBidProjectCards(),
                            builder: (context, fsSnap) {
                              final firestoreBids = fsSnap.data ??
                                  const <FabricatorProjectCardData>[];
                              return ValueListenableBuilder<
                                List<FabricatorProjectCardData>
                              >(
                                valueListenable: FabricatorSubmittedBidsStore
                                    .instance
                                    .projectsListenable,
                                builder: (context, submittedFromBid, _) {
                                  return ValueListenableBuilder<
                                    List<SavedProjectEntry>
                                  >(
                                    valueListenable: SavedProjectsStore
                                        .instance
                                        .projectsListenable,
                                    builder: (context, savedProjects, _) {
                                      final mergedProjects =
                                          buildFabricatorProjectFeed(
                                        savedProjects,
                                        submittedFromBid,
                                        firestoreBids,
                                      );
                                      final allActiveProjects = mergedProjects
                                          .where(isFabricatorProjectActive)
                                          .toList();
                                      final activeProjects = allActiveProjects
                                          .take(4)
                                          .toList();

                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'My Projects',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: data
                                                      .sp(18)
                                                      .clamp(14.0, 18.0),
                                                  color:
                                                      const Color(0xFF101010),
                                                ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                '${allActiveProjects.length} Active',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w400,
                                                  fontSize: data
                                                      .sp(11)
                                                      .clamp(9.0, 11.0),
                                                  color:
                                                      const Color(0xFF6B6B6B),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: data.sy(8)),
                                          if (activeProjects.isEmpty)
                                            Padding(
                                              padding: EdgeInsets.only(
                                                top: data.sy(4),
                                                bottom: data.sy(4),
                                              ),
                                              child: Text(
                                                'No Active Projects',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w400,
                                                  fontSize: data
                                                      .sp(14)
                                                      .clamp(12.0, 14.0),
                                                  color:
                                                      const Color(0xFF6B6B6B),
                                                ),
                                              ),
                                            )
                                          else
                                            ListView.separated(
                                              shrinkWrap: true,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              itemCount: activeProjects.length,
                                              separatorBuilder:
                                                  (context, index) => SizedBox(
                                                height: data
                                                    .sy(10)
                                                    .clamp(8.0, 14.0),
                                              ),
                                              itemBuilder: (context, index) {
                                                final item =
                                                    activeProjects[index];
                                                return FabricatorMyProjectCard(
                                                  data: data,
                                                  item: item,
                                                  statusLabel: 'Active',
                                                  showChat: true,
                                                  compact: true,
                                                  onChatTap: () =>
                                                      openFabricatorBidVendorChat(
                                                    context,
                                                    bidProjectId: item.designId,
                                                    peerTitle: (item.customerName !=
                                                                null &&
                                                            item.customerName!
                                                                .trim()
                                                                .isNotEmpty)
                                                        ? item.customerName!
                                                        : item.title,
                                                  ),
                                                );
                                              },
                                            ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── 4. Fixed TopBar Overlay ───────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  contentHorizontalPadding,
                  topBarTopPad,
                  contentHorizontalPadding,
                  0,
                ),
                child: _HeroTopBar(data: data),
              ),
            ),

            // ── 5. Bottom Nav ─────────────────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.home,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// showVettingPopup
// ─────────────────────────────────────────────────────────────────────────────

void showVettingPopup(BuildContext context, ResponsivePageData data) {
  final siteAddressController = TextEditingController();
  final noteController = TextEditingController();
  final allowDropdownInteraction = ValueNotifier<bool>(false);
  String selectedType = 'Main Gate';

  Future<void>.delayed(const Duration(milliseconds: 250), () {
    if (!context.mounted) return;
    allowDropdownInteraction.value = true;
  });

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Vetting',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).pop(),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(color: const Color(0x8C404040)),
                    ),
                  ),
                ),
                Center(
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: data.sx(320).clamp(300.0, 340.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(25)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 15,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(12),
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: const Color(0xFFE5E5E5),
                                  width: data.sx(1.3).clamp(1.0, 1.4),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Vetting Information',
                                  style: TextStyle(
                                    color: const Color(0xFF4A5565),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(24).clamp(18.0, 24.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                Text(
                                  'Share your experience with this product',
                                  style: TextStyle(
                                    color: const Color(0xFF6A7282),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(10).clamp(9.0, 10.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Site Address',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                TextField(
                                  controller: siteAddressController,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.only(
                                      bottom: data.sy(10),
                                    ),
                                    hintText: 'What\u2019s your site address?',
                                    hintStyle: TextStyle(
                                      color: const Color(0xFF9CA3AF),
                                      fontSize:
                                          data.sp(12.2).clamp(11.0, 13.0),
                                      fontWeight: FontWeight.w400,
                                    ),
                                    enabledBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                    focusedBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Category',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                ValueListenableBuilder<bool>(
                                  valueListenable: allowDropdownInteraction,
                                  builder: (context, canInteract, _) {
                                    return IgnorePointer(
                                      ignoring: !canInteract,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: selectedType,
                                        autofocus: false,
                                        items: [
                                          'Main Gate',
                                          'Windows',
                                          'Railings & Grills',
                                          'Wardrobe & Panels',
                                        ]
                                            .map(
                                              (label) =>
                                                  DropdownMenuItem<String>(
                                                value: label,
                                                child: Text(
                                                  label,
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFF646464,
                                                    ),
                                                    fontSize: data
                                                        .sp(14)
                                                        .clamp(13.0, 14.0),
                                                    fontWeight: FontWeight.w400,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          if (value == null) return;
                                          setModalState(
                                            () => selectedType = value,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                        dropdownColor: Colors.white,
                                        menuMaxHeight:
                                            data.sy(240).clamp(180.0, 260.0),
                                        style: TextStyle(
                                          color: const Color(0xFF646464),
                                          fontSize:
                                              data.sp(14).clamp(13.0, 14.0),
                                          fontWeight: FontWeight.w400,
                                        ),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: data.sx(14),
                                            vertical: data.sy(11),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                        ),
                                        // icon: const Icon(
                                        //   Icons.keyboard_arrow_down_rounded,
                                        //   color: Colors.white,
                                        // ),
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Note:',
                                  style: TextStyle(
                                    color: const Color(0xFF1F1F39),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                Container(
                                  height: data.sy(98).clamp(92.0, 106.0),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.transparent,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(16),
                                    ),
                                  ),
                                  child: TextField(
                                    controller: noteController,
                                    maxLines: null,
                                    expands: true,
                                    style: TextStyle(
                                      color: const Color(0xFF1F1F39),
                                      fontSize: data.sp(12).clamp(11.0, 12.0),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.all(
                                        data.sx(20),
                                      ),
                                      hintText:
                                          'Anything you want to say to our team',
                                      hintStyle: TextStyle(
                                        color: const Color(0xFF9CA3AF),
                                        fontSize:
                                            data.sp(12).clamp(11.0, 12.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(20)),
                                SizedBox(
                                  width: double.infinity,
                                  height: data.sy(48).clamp(45.0, 50.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGrGradient,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(12),
                                        ),
                                        onTap: () =>
                                            Navigator.of(context).pop(),
                                        child: Center(
                                          child: Text(
                                            'Submit',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: data
                                                  .sp(14)
                                                  .clamp(13.0, 14.0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  ).whenComplete(allowDropdownInteraction.dispose);
}

// ─────────────────────────────────────────────────────────────────────────────
// _FabricatorHeroTypoSequence
// ─────────────────────────────────────────────────────────────────────────────

class _FabricatorHeroTypoSequence extends StatefulWidget {
  const _FabricatorHeroTypoSequence({required this.style});
  final TextStyle style;

  @override
  State<_FabricatorHeroTypoSequence> createState() =>
      _FabricatorHeroTypoSequenceState();
}

class _FabricatorHeroTypoSequenceState
    extends State<_FabricatorHeroTypoSequence>
    with SingleTickerProviderStateMixin {
  static const _charStepMs = 38;
  static const _pauseMs = 1200;
  static const _waveMs = 800;
  static const _emoji = '🔨';

  static const _line1 = 'No. 1 Platform for your designs';
  static const _line2 = 'Bid, Build & Deliver';
  static const _line3 = 'Turn Estimates into Projects';

  late final AnimationController _controller;
  late final int _line1Chars;
  late final int _line2Chars;
  late final int _line3Chars;
  late final int _cycleMs;

  @override
  void initState() {
    super.initState();
    _line1Chars = _line1.length;
    _line2Chars = _line2.length;
    _line3Chars = _line3.length;
    _cycleMs =
        (_line1Chars * _charStepMs) +
        _pauseMs +
        (_line2Chars * _charStepMs) +
        _waveMs +
        _pauseMs +
        (_line3Chars * _charStepMs) +
        _pauseMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _cycleMs),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _prefix(String src, int count) =>
      src.substring(0, count.clamp(0, src.length));

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final ms = (_controller.value * _cycleMs).round();

        final line1End = _line1Chars * _charStepMs;
        final pause1End = line1End + _pauseMs;
        final line2End = pause1End + (_line2Chars * _charStepMs);
        final waveEnd = line2End + _waveMs;
        final pause2End = waveEnd + _pauseMs;

        if (ms <= line1End) {
          final visible = (ms / _charStepMs).ceil().clamp(0, _line1Chars);
          return Text(
            _prefix(_line1, visible),
            maxLines: 2,
            softWrap: true,
            style: widget.style,
          );
        }

        if (ms <= pause1End) {
          return Text(
            _line1,
            maxLines: 2,
            softWrap: true,
            style: widget.style,
          );
        }

        if (ms <= waveEnd) {
          final elapsed = ms - pause1End;
          final typeEnd = _line2Chars * _charStepMs;
          final visible = (elapsed / _charStepMs).ceil().clamp(0, _line2Chars);
          final typed = _prefix(_line2, visible);
          final emojiVisible = visible >= _line2Chars;
          final waveProgress = !emojiVisible
              ? 0.0
              : ((elapsed - typeEnd) / _waveMs).clamp(0.0, 1.0);
          final waveAngle = emojiVisible
              ? (0.32 *
                      sin(waveProgress * 2.5 * pi) *
                      (1.0 - waveProgress * 0.4))
                  .clamp(-0.32, 0.32)
              : 0.0;

          return RichText(
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(text: typed),
                if (emojiVisible) ...[
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Transform.rotate(
                      angle: waveAngle,
                      child: Text(_emoji, style: widget.style),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        if (ms <= pause2End) {
          return RichText(
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(text: _line2),
                const TextSpan(text: ' '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Text(_emoji, style: widget.style),
                ),
              ],
            ),
          );
        }

        final elapsed3 = ms - pause2End;
        final visible3 = (elapsed3 / _charStepMs).ceil().clamp(0, _line3Chars);
        return Text(
          _prefix(_line3, visible3),
          maxLines: 2,
          softWrap: true,
          style: widget.style,
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HeroTopBar
// ─────────────────────────────────────────────────────────────────────────────

class _HeroTopBar extends StatelessWidget {
  const _HeroTopBar({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _HeroAvatarChip(
          data: data,
          initials: 'SU',
          onTap: () =>
              Navigator.of(context).pushNamed(AppRouter.fabricatorProfile),
        ),
        SizedBox(width: data.sx(10).clamp(8.0, 12.0)),
        Expanded(child: _HeroSearchChip(data: data)),
        SizedBox(width: data.sx(10).clamp(8.0, 12.0)),
        _HeroIconChip(
          data: data,
          icon: Icons.chat_bubble_rounded,
          onTap: () =>
              Navigator.of(context).pushNamed(AppRouter.fabricatorLiveChat),
        ),
        SizedBox(width: data.sx(8).clamp(6.0, 10.0)),
        _HeroIconChip(
          data: data,
          icon: Icons.notifications_rounded,
          onTap: () =>
              Navigator.of(context).pushNamed(AppRouter.fabricatorNotification),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HeroAvatarChip
// ─────────────────────────────────────────────────────────────────────────────

class _HeroAvatarChip extends StatelessWidget {
  const _HeroAvatarChip({
    required this.data,
    required this.initials,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final side = data.sr(44).clamp(40.0, 48.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(side / 2),
      child: Container(
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF5C9E76),
          shape: BoxShape.circle,
        ),
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: data.sp(14).clamp(13.0, 15.0),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HeroSearchChip
// ─────────────────────────────────────────────────────────────────────────────

class _HeroSearchChip extends StatelessWidget {
  const _HeroSearchChip({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showDialog<void>(
          context: context,
          barrierDismissible: true,
          barrierColor: Colors.transparent,
          builder: (_) => const _ComingSoonDialog(
            title: 'Search coming soon',
            message: 'Fabricator search is not available yet.',
          ),
        );
      },
      borderRadius: BorderRadius.circular(data.sr(22)),
      child: Container(
        height: data.sy(44).clamp(40.0, 48.0),
        padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(22)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: const Color(0xFF5F6B65),
              size: data.sr(20).clamp(18.0, 22.0),
            ),
            SizedBox(width: data.sx(10)),
            Text(
              'Search',
              style: TextStyle(
                color: const Color(0xFF8A938E),
                fontSize: data.sp(14).clamp(13.0, 15.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HeroIconChip
// ─────────────────────────────────────────────────────────────────────────────

class _HeroIconChip extends StatelessWidget {
  const _HeroIconChip({
    required this.data,
    required this.icon,
    required this.onTap,
  });

  final ResponsivePageData data;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final side = data.sr(44).clamp(40.0, 48.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(side / 2),
      child: Container(
        width: side,
        height: side,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: const Color(0xFF232323),
          size: data.sr(20).clamp(18.0, 22.0),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ComingSoonDialog
// ─────────────────────────────────────────────────────────────────────────────

class _ComingSoonDialog extends StatelessWidget {
  const _ComingSoonDialog({
    this.title = 'Coming soon',
    this.message =
        'Let\'s Calculate is not available in the fabricator app yet.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 32,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGrGradient,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Icon(
                          Icons.hourglass_top_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGrStart,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DelayedTypingGreeting
// ─────────────────────────────────────────────────────────────────────────────

class _DelayedTypingGreeting extends StatefulWidget {
  const _DelayedTypingGreeting({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_DelayedTypingGreeting> createState() => _DelayedTypingGreetingState();
}

class _DelayedTypingGreetingState extends State<_DelayedTypingGreeting> {
  Timer? _replayTimer;
  Timer? _typingTimer;
  int _visibleChars = 0;

  @override
  void initState() {
    super.initState();
    _restartTypingCycle();
    _replayTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _restartTypingCycle();
    });
  }

  void _restartTypingCycle() {
    _typingTimer?.cancel();
    setState(() {
      _visibleChars = 0;
    });
    _startTyping();
  }

  void _startTyping() {
    _typingTimer = Timer.periodic(const Duration(milliseconds: 85), (timer) {
      if (!mounted) return;
      if (_visibleChars >= widget.text.length) {
        timer.cancel();
        return;
      }
      setState(() {
        _visibleChars += 1;
      });
    });
  }

  @override
  void didUpdateWidget(covariant _DelayedTypingGreeting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _restartTypingCycle();
    }
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleText = widget.text.substring(0, _visibleChars);
    return Text(visibleText, maxLines: 1, style: widget.style);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HeroActionButton
// ─────────────────────────────────────────────────────────────────────────────

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.data,
    required this.height,
    required this.label,
    required this.icon,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
    this.usePrimaryGradientForeground = false,
    this.usePrimaryGradientBackground = false,
  });

  final ResponsivePageData data;
  final double height;
  final String label;
  final IconData icon;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;
  final bool usePrimaryGradientForeground;
  final bool usePrimaryGradientBackground;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(18)),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: usePrimaryGradientBackground ? null : backgroundColor,
            gradient: usePrimaryGradientBackground
                ? AppColors.primaryGrGradient
                : null,
            borderRadius: BorderRadius.circular(data.sr(18)),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: const Color(0x26000000),
                blurRadius: data.sr(10),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              usePrimaryGradientForeground
                  ? ShaderMask(
                      shaderCallback: (bounds) {
                        return AppColors.primaryGrGradient.createShader(bounds);
                      },
                      blendMode: BlendMode.srcIn,
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: data.sr(24).clamp(20.0, 24.0),
                      ),
                    )
                  : Icon(
                      icon,
                      color: textColor,
                      size: data.sr(24).clamp(20.0, 24.0),
                    ),
              SizedBox(width: data.sx(12).clamp(8.0, 12.0)),
              usePrimaryGradientForeground
                  ? ShaderMask(
                      shaderCallback: (bounds) {
                        return AppColors.primaryGrGradient.createShader(bounds);
                      },
                      blendMode: BlendMode.srcIn,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: data.sp(16).clamp(14.0, 18.0),
                          height: 1,
                        ),
                      ),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(16).clamp(14.0, 18.0),
                        height: 1,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _EstimatorCard
// ─────────────────────────────────────────────────────────────────────────────

class _EstimatorCard extends StatefulWidget {
  const _EstimatorCard({required this.data, required this.isTablet});

  final ResponsivePageData data;
  final bool isTablet;

  @override
  State<_EstimatorCard> createState() => _EstimatorCardState();
}

class _EstimatorCardState extends State<_EstimatorCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _gradientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = widget.isTablet;
    return AnimatedBuilder(
      animation: _gradientController,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_gradientController.value);
        final begin = Alignment(-1 + (t * 2), -1);
        final end = Alignment(1 - (t * 2), 1);
        final pulse = 1 - ((t * 2) - 1).abs();
        final ringScale = 1 + (0.16 * pulse);
        final sparkleOpacity = 0.35 + (0.65 * pulse);
        return Container(
          height: isTablet
              ? data.sy(222).clamp(200.0, 250.0)
              : data.sy(176).clamp(162.0, 200.0),
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(12).clamp(10.0, 14.0),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: begin,
              end: end,
              colors: const [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ),
            borderRadius: BorderRadius.circular(data.sr(16)),
            boxShadow: [
              BoxShadow(
                color: const Color(0x22000000),
                blurRadius: data.sr(12),
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Align(
                alignment: const Alignment(0, 0.42),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: data.sr(106).clamp(96.0, 120.0),
                      height: data.sr(106).clamp(96.0, 120.0),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: ringScale,
                            child: Container(
                              width: data.sr(75).clamp(69.0, 84.0),
                              height: data.sr(75).clamp(69.0, 84.0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  width: data.sr(2).clamp(1.4, 2.2),
                                ),
                              ),
                            ),
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.0, -0.95),
                            size: data.sr(5).clamp(3.8, 5.6),
                            opacity: sparkleOpacity,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.72, -0.62),
                            size: data.sr(4).clamp(3.0, 4.8),
                            opacity: sparkleOpacity * 0.92,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(-0.76, -0.56),
                            size: data.sr(4).clamp(3.0, 4.8),
                            opacity: sparkleOpacity * 0.9,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.83, 0.04),
                            size: data.sr(3.5).clamp(2.8, 4.2),
                            opacity: sparkleOpacity * 0.8,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(-0.86, 0.08),
                            size: data.sr(3.5).clamp(2.8, 4.2),
                            opacity: sparkleOpacity * 0.8,
                          ),
                          Container(
                            width: data.sr(75).clamp(69.0, 84.0),
                            height: data.sr(75).clamp(69.0, 84.0),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: const Color(0xFFF2B01E),
                              size: data.sr(40).clamp(36.0, 45.0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: data.sy(14).clamp(10.0, 16.0)),
                    Text(
                      'Get 3 months FREE membership!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(16).clamp(14.0, 17.0),
                      ),
                    ),
                    SizedBox(height: data.sy(3).clamp(2.0, 4.0)),
                    Text(
                      'Become a member now for just Rs 999 PKR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFFF3F4F6),
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(11).clamp(9.0, 12.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _CelebrationSparkle
// ─────────────────────────────────────────────────────────────────────────────

class _CelebrationSparkle extends StatelessWidget {
  const _CelebrationSparkle({
    required this.alignment,
    required this.size,
    required this.opacity,
  });

  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: 0.78,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: Color(0xFFFFFFFF),
              shape: BoxShape.rectangle,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _InspirationGalleryCard
// ─────────────────────────────────────────────────────────────────────────────

class _InspirationGalleryCard extends StatefulWidget {
  const _InspirationGalleryCard({
    required this.data,
    required this.isTablet,
  });

  final ResponsivePageData data;
  final bool isTablet;

  @override
  State<_InspirationGalleryCard> createState() =>
      _InspirationGalleryCardState();
}

class _InspirationGalleryCardState extends State<_InspirationGalleryCard> {
  static const _virtualItemCount = 1000000;
  final Random _random = Random();
  late final PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<String> _slides = const [];
  bool _loadedFromGallery = false;
  bool _galleryLoading = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _currentIndex,
      viewportFraction: 1.0,
    );
    _configureAutoSlide();
    _loadRandomGallerySlides();
  }

  void _configureAutoSlide() {
    _timer?.cancel();
    if (_slides.isEmpty) return;
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = _currentIndex + 1;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  Future<void> _loadRandomGallerySlides() async {
    try {
      final docs = await fetchActiveInspirationGalleryDocuments();
      final urls = docs
          .map((doc) => doc.data())
          .where((data) {
            final targetApps = data['targetApps'];
            if (targetApps is! List) return true;
            final normalized = targetApps
                .map((entry) => entry.toString().trim().toLowerCase())
                .where((entry) => entry.isNotEmpty)
                .toSet();
            return normalized.isEmpty ||
                normalized.contains('fabricator') ||
                normalized.contains('homeowner');
          })
          .where((data) {
            final category = (data['category'] ?? '').toString().trim();
            final categoryId = (data['categoryId'] ?? '').toString().trim();
            final subCategory = (data['subCategory'] ?? '').toString().trim();
            final subCategoryId =
                (data['subCategoryId'] ?? '').toString().trim();
            final rawTags = data['tags'];
            final singleTag = (data['tag'] ?? '').toString().trim();
            final allTags = <String>[
              if (rawTags is List)
                ...rawTags
                    .map((entry) => entry.toString().trim())
                    .where((entry) => entry.isNotEmpty),
              if (singleTag.isNotEmpty) singleTag,
              if (category.isNotEmpty) category,
              if (subCategory.isNotEmpty) subCategory,
            ];
            return !inspirationRowIsArchitectureCategory(
              category: category,
              categoryId: categoryId,
              subCategory: subCategory,
              subCategoryId: subCategoryId,
              allTags: allTags,
            );
          })
          .map((data) {
            final galleryUris = collectFirestoreImageUris(data);
            final hero = InspirationRepository.heroAndFallbackForGalleryTile(
              data,
              galleryUris,
            );
            return hero.displayUri;
          })
          .where((url) => url.isNotEmpty)
          .toSet()
          .toList();

      if (!mounted) return;
      if (urls.isEmpty) {
        setState(() {
          _slides = const [];
          _loadedFromGallery = false;
          _galleryLoading = false;
        });
        return;
      }

      urls.shuffle(_random);
      final midpoint = _virtualItemCount ~/ 2;
      final newInitial = midpoint - (midpoint % urls.length);

      setState(() {
        _slides = urls;
        _loadedFromGallery = true;
        _currentIndex = newInitial;
        _galleryLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        _pageController.jumpToPage(newInitial);
      });
      _configureAutoSlide();
      unawaited(
        FirestoreImagePrecache.warmUris(
          context,
          urls,
          limit: 12,
          logicalTileSize: 220,
        ),
      );
    } catch (e, st) {
      debugPrint('Fabricator home carousel load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _slides = const [];
        _loadedFromGallery = false;
        _galleryLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = widget.isTablet;
    final carouselH = isTablet
        ? (data.width * 0.36).clamp(300.0, 440.0)
        : (data.width * 0.62).clamp(232.0, 300.0);
    final gapBelowCarousel = data.sy(12);
    final buttonH = data.sy(40).clamp(36.0, 44.0);
    final totalH = carouselH + gapBelowCarousel + buttonH + data.sy(6);
    final cardWidth = data.width.clamp(1.0, double.infinity);
    return SizedBox(
      height: totalH,
      child: Column(
        children: [
          SizedBox(
            height: carouselH,
            child: _galleryLoading
                ? Container(
                    width: double.infinity,
                    height: carouselH,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F3),
                      borderRadius: BorderRadius.circular(data.sr(20)),
                    ),
                  )
                : _slides.isEmpty
                    ? Container(
                        width: double.infinity,
                        height: carouselH,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(data.sr(20)),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        padding:
                            EdgeInsets.symmetric(horizontal: data.sx(24)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_library_outlined,
                              size: data.sr(34).clamp(28.0, 36.0),
                              color: const Color(0xFFB6C1BB),
                            ),
                            SizedBox(height: data.sy(10)),
                            Text(
                              'No inspiration images yet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: const Color(0xFF5F6B65),
                                fontWeight: FontWeight.w600,
                                fontSize: data.sp(15).clamp(13.0, 15.0),
                              ),
                            ),
                            SizedBox(height: data.sy(4)),
                            Text(
                              'Only storage images from the gallery will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: const Color(0xFF95A39D),
                                fontWeight: FontWeight.w400,
                                fontSize: data.sp(12).clamp(10.0, 12.0),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(data.sr(20)),
                        child: PageView.builder(
                          controller: _pageController,
                          physics: const ClampingScrollPhysics(),
                          itemCount: _virtualItemCount,
                          onPageChanged: (index) {
                            _currentIndex = index;
                            _configureAutoSlide();
                          },
                          itemBuilder: (context, index) {
                            if (_slides.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return _CarouselCardItem(
                              data: data,
                              imageAsset: _slides[index % _slides.length],
                              isNetwork: _loadedFromGallery,
                              cardWidth: cardWidth,
                              cardHeight: carouselH,
                            );
                          },
                        ),
                      ),
          ),
          SizedBox(height: gapBelowCarousel),
          InkWell(
            onTap: () => Navigator.of(context)
                .pushNamed(AppRouter.fabricatorInspirationGallery),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              height: buttonH,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(10)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGrStart.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    color: Colors.white,
                    size: data.sr(20).clamp(18.0, 22.0),
                  ),
                  SizedBox(width: data.sx(10)),
                  Text(
                    'Inspiration Gallery',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _CarouselCardItem
// ─────────────────────────────────────────────────────────────────────────────

class _CarouselCardItem extends StatelessWidget {
  const _CarouselCardItem({
    required this.data,
    required this.imageAsset,
    required this.isNetwork,
    required this.cardWidth,
    required this.cardHeight,
  });

  final ResponsivePageData data;
  final String imageAsset;
  final bool isNetwork;
  final double cardWidth;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final widthPx = (cardWidth * dpr).round().clamp(400, 2048);
    final heightPx = (cardHeight * dpr).round().clamp(300, 2048);

    return Container(
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(color: const Color(0x0F000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: isNetwork
          ? FirestoreImage(
              uri: imageAsset,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              memCacheWidth: widthPx,
              memCacheHeight: heightPx,
              fadeInDuration: Duration.zero,
              placeholder: const ColoredBox(color: Color(0xFFF2F4F3)),
            )
          : Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
            ),
    );
  }
}
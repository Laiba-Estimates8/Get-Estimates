import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/features/build_boards/domain/entities/build_board.dart';
import 'package:app/features/build_boards/presentation/bloc/build_boards_cubit.dart';
import 'package:app/features/build_boards/presentation/bloc/build_boards_state.dart';
import 'package:app/features/build_boards/presentation/pages/homeowner_build_categories_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ===========================================================================
// Construction categories for "Build from Scratch" picker
// ===========================================================================

class _BuildCategory {
  final String name;
  final IconData icon;
  final List<Color> gradient;
  final Color depth;

  const _BuildCategory({
    required this.name,
    required this.icon,
    required this.gradient,
    required this.depth,
  });
}

const _kBuildCategories = <_BuildCategory>[
  _BuildCategory(
    name: 'Architecture',
    icon: Icons.architecture_rounded,
    gradient: [Color(0xFF5BB386), Color(0xFF2E7D63)],
    depth: Color(0xFF1A5C42),
  ),
  _BuildCategory(
    name: 'Entrance Door',
    icon: Icons.door_front_door_rounded,
    gradient: [Color(0xFF7E57C2), Color(0xFF512DA8)],
    depth: Color(0xFF311B92),
  ),
  _BuildCategory(
    name: 'Room Door',
    icon: Icons.meeting_room_rounded,
    gradient: [Color(0xFF42A5F5), Color(0xFF1565C0)],
    depth: Color(0xFF0D47A1),
  ),
  _BuildCategory(
    name: 'Main Gate',
    icon: Icons.fence_rounded,
    gradient: [Color(0xFFFF7043), Color(0xFFBF360C)],
    depth: Color(0xFF8A2500),
  ),
  _BuildCategory(
    name: 'Window',
    icon: Icons.window_rounded,
    gradient: [Color(0xFF26C6DA), Color(0xFF00838F)],
    depth: Color(0xFF005662),
  ),
  _BuildCategory(
    name: 'Safety Grills',
    icon: Icons.grid_on_rounded,
    gradient: [Color(0xFFEF5350), Color(0xFFB71C1C)],
    depth: Color(0xFF7F0000),
  ),
  _BuildCategory(
    name: 'Railing',
    icon: Icons.stairs_rounded,
    gradient: [Color(0xFFFFCA28), Color(0xFFF57F17)],
    depth: Color(0xFFBF6000),
  ),
  _BuildCategory(
    name: 'Ceilings',
    icon: Icons.roofing_rounded,
    gradient: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
    depth: Color(0xFF1B5E20),
  ),
  _BuildCategory(
    name: 'Estimation',
    icon: Icons.calculate_rounded,
    gradient: [Color(0xFFAB47BC), Color(0xFF6A1B9A)],
    depth: Color(0xFF4A148C),
  ),
];

String? _categoryImageAsset(String? category) {
  const assets = <String, String>{
    'Architecture': 'assets/images/build_category_architecture_3d.png',
    'Entrance Door': 'assets/images/build_category_entrance_door_3d.png',
    'Room Door': 'assets/images/build_category_room_door_3d.png',
    'Main Gate': 'assets/images/build_category_main_gate_3d.png',
    'Window': 'assets/images/build_category_window_3d.png',
    'Safety Grills': 'assets/images/build_category_safety_grills_3d.png',
    'Railing': 'assets/images/build_category_railing_3d.png',
    'Ceilings': 'assets/images/build_category_ceilings_3d.png',
    'Estimation': 'assets/images/build_category_estimation_3d.png',
  };
  return assets[category];
}

// ===========================================================================
// Page Root
// ===========================================================================

class HomeownerBuildBoardsPage extends StatefulWidget {
  const HomeownerBuildBoardsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeownerBuildBoardsPage> createState() =>
      _HomeownerBuildBoardsPageState();
}

class _HomeownerBuildBoardsPageState extends State<HomeownerBuildBoardsPage>
    with TickerProviderStateMixin {
  // Overlay animation: 0 = closed, 1 = open
  late final AnimationController _overlayController;
  late final Animation<double> _overlayFade;
  late final Animation<double> _overlaySlide;
  // Spin animation: 0° = "+" , 0.375 turn = "×"
  late final Animation<double> _iconSpin;

  bool _overlayOpen = false;

  @override
  void initState() {
    super.initState();
    _overlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _overlayFade = CurvedAnimation(
      parent: _overlayController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      reverseCurve: const Interval(0.3, 1.0, curve: Curves.easeIn),
    );

    _overlaySlide = Tween<double>(begin: 48.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _overlayController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
        reverseCurve: const Interval(0.2, 1.0, curve: Curves.easeInCubic),
      ),
    );

    _iconSpin = Tween<double>(begin: 0.0, end: 0.375).animate(
      CurvedAnimation(parent: _overlayController, curve: Curves.easeInOutBack),
    );
  }

  @override
  void dispose() {
    _overlayController.dispose();
    super.dispose();
  }

  void _toggleOverlay() {
    if (_overlayOpen) {
      _overlayController.reverse();
    } else {
      _overlayController.forward();
    }
    setState(() => _overlayOpen = !_overlayOpen);
  }

  void _closeOverlay({bool immediately = false}) {
    if (_overlayOpen) {
      if (immediately) {
        _overlayController.stop();
        _overlayController.value = 0;
      } else {
        _overlayController.reverse();
      }
      setState(() => _overlayOpen = false);
    }
  }

  void _createScratchFolder(BuildContext ctx) {
    _closeOverlay(immediately: true);
    ctx.read<BuildBoardsCubit>().addBuildBoard('Build from Scratch', 'scratch');
  }

  void _createRemodelFolder(BuildContext ctx) {
    _closeOverlay(immediately: true);
    ctx.read<BuildBoardsCubit>().addBuildBoard(
      'Remodel & Renovation',
      'remodel',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

    return BlocProvider(
      create: (_) => BuildBoardsCubit(),
      child: PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            AppRouter.go(context, AppRouter.homeOwnerInterface);
          }
        },
        child: ResponsivePage(
          designWidth: HomeownerBuildBoardsPage._designWidth,
          designHeight: HomeownerBuildBoardsPage._designHeight,
          backgroundColor: isDark
              ? AppColors.darkBackground
              : const Color(0xFFF0F5F3),
          statusBarForegroundColor: isDark ? Colors.white : Colors.black,
          builder: (context, data) {
            final topRadius = data.sr(24);

            return Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        homeOwnerTabletInset(data),
                        data.sy(59) + 3,
                        homeOwnerTabletInset(data),
                        0,
                      ),
                      child: HomeOwnerMintMessagesHeaderRow(
                        data: data,
                        title: 'Build Boards',
                        onBack: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                            return;
                          }
                          AppRouter.go(context, AppRouter.homeOwnerInterface);
                        },
                      ),
                    ),
                    SizedBox(height: data.sy(20)),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(topRadius),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: BlocBuilder<BuildBoardsCubit, BuildBoardsState>(
                          builder: (context, state) {
                            if (state.isLoading) {
                              return Center(
                                child: CircularProgressIndicator(
                                  color: isDark
                                      ? const Color(0xFF79C9A1)
                                      : const Color(0xFF2E7D63),
                                ),
                              );
                            }
                            return Stack(
                              children: [
                                // ── Main content ──────────────────────────
                                Positioned.fill(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      bottom: data.sy(90),
                                    ),
                                    child: state.boards.isEmpty
                                        ? _EmptyState(
                                            data: data,
                                            isDark: isDark,
                                            overlayOpen: _overlayOpen,
                                            onAddPressed: _toggleOverlay,
                                            onBuildScratch: () =>
                                                _createScratchFolder(context),
                                            onRemodel: () =>
                                                _createRemodelFolder(context),
                                          )
                                        : _ActiveState(
                                            data: data,
                                            isDark: isDark,
                                            boards: state.boards,
                                          ),
                                  ),
                                ),

                                // ── Glassmorphic overlay (active state) ──
                                if (state.boards.isNotEmpty)
                                  _GlassOverlay(
                                    data: data,
                                    isDark: isDark,
                                    overlayFade: _overlayFade,
                                    overlaySlide: _overlaySlide,
                                    onDismiss: _closeOverlay,
                                    onBuildScratch: () =>
                                        _createScratchFolder(context),
                                    onRemodel: () =>
                                        _createRemodelFolder(context),
                                  ),

                                // ── 3-D Floating Action Button ────────────
                                Positioned(
                                  right: data.sx(20),
                                  bottom: data.sy(100),
                                  child: _Fab3D(
                                    data: data,
                                    spinAnim: _iconSpin,
                                    onTap: _toggleOverlay,
                                    visible:
                                        state.boards.isNotEmpty || _overlayOpen,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                // ── Bottom nav ─────────────────────────────────────────────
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
        ),
      ),
    );
  }
}

// ===========================================================================
// Empty State — centered hero button + inline questionnaire
// ===========================================================================

class _EmptyState extends StatefulWidget {
  final ResponsivePageData data;
  final bool isDark;
  final bool overlayOpen;
  final VoidCallback onAddPressed;
  final VoidCallback onBuildScratch;
  final VoidCallback onRemodel;

  const _EmptyState({
    required this.data,
    required this.isDark,
    required this.overlayOpen,
    required this.onAddPressed,
    required this.onBuildScratch,
    required this.onRemodel,
  });

  @override
  State<_EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<_EmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveCtrl;
  late final Animation<double> _moveAnim;

  @override
  void initState() {
    super.initState();
    _moveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _moveAnim = CurvedAnimation(
      parent: _moveCtrl,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _moveCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _EmptyState old) {
    super.didUpdateWidget(old);
    if (widget.overlayOpen != old.overlayOpen) {
      if (widget.overlayOpen) {
        _moveCtrl.forward();
      } else {
        _moveCtrl.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isDark = widget.isDark;

    return Stack(
      children: [
        // ── Question panel ──────────────────────────────────────────
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _moveCtrl,
            builder: (_, child) {
              return Opacity(
                opacity: _moveAnim.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 40 * (1 - _moveAnim.value)),
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(28)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _QuestionPanel(
                    data: data,
                    isDark: isDark,
                    onBuildScratch: widget.onBuildScratch,
                    onRemodel: widget.onRemodel,
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Centered hero prompt (fades out when overlay opens) ─────
        AnimatedBuilder(
          animation: _moveCtrl,
          builder: (_, child) {
            return IgnorePointer(
              ignoring: _moveAnim.value > 0.05,
              child: Opacity(
                opacity: (1.0 - _moveAnim.value * 2.5).clamp(0.0, 1.0),
                child: child,
              ),
            );
          },
          child: Center(
            child: _CenteredHero(
              data: data,
              isDark: isDark,
              onTap: widget.onAddPressed,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _CenteredHero extends StatelessWidget {
  final ResponsivePageData data;
  final bool isDark;
  final VoidCallback onTap;

  const _CenteredHero({
    required this.data,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Fab3D(
          data: data,
          spinAnim: AlwaysStoppedAnimation(0.0),
          onTap: onTap,
          visible: true,
          heroSize: data.sr(96),
        ),
        SizedBox(height: data.sy(24)),
        Text(
          'Create your first Build Board',
          style: TextStyle(
            fontSize: data.sp(18),
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF16222A),
          ),
        ),
        SizedBox(height: data.sy(8)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: data.sx(40)),
          child: Text(
            'Organise your space plans, inspiration, and estimate\ndocuments in one gorgeous hub.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: data.sp(13),
              height: 1.5,
              color: isDark ? const Color(0xFFB7C8BF) : const Color(0xFF5F7380),
            ),
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// Active State — reorderable board list + header row
// ===========================================================================

class _ActiveState extends StatelessWidget {
  final ResponsivePageData data;
  final bool isDark;
  final List<BuildBoard> boards;

  const _ActiveState({
    required this.data,
    required this.isDark,
    required this.boards,
  });

  Future<void> _openBoard(BuildContext context, BuildBoard board) async {
    final selection = await AppRouter.push<HomeownerBuildCategorySelection>(
      context,
      AppRouter.homeOwnerBuildCategories,
      arguments: {
        'mode': board.type == 'scratch' ? 'build' : 'renovation',
        'initialCategory': board.category,
      },
    );
    if (selection == null || !context.mounted) return;
    context.read<BuildBoardsCubit>().updateBoardCategory(
      board.id,
      selection.category,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Padding(
          padding: EdgeInsets.fromLTRB(
            data.sx(20),
            data.sy(20),
            data.sx(20),
            data.sy(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Boards (${boards.length})',
                style: TextStyle(
                  fontSize: data.sp(16),
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF16222A),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(10),
                  vertical: data.sy(6),
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D63).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(data.sr(30)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: data.sr(13),
                      color: const Color(0xFF2E7D63),
                    ),
                    SizedBox(width: data.sx(5)),
                    Text(
                      '${boards.length} active',
                      style: TextStyle(
                        fontSize: data.sp(11),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2E7D63),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Drag-hint pill
        Padding(
          padding: EdgeInsets.only(left: data.sx(20), bottom: data.sy(6)),
          child: Row(
            children: [
              Icon(
                Icons.drag_indicator_rounded,
                size: data.sr(12),
                color: isDark
                    ? const Color(0xFF5A6B63)
                    : const Color(0xFFAABBB4),
              ),
              SizedBox(width: data.sx(4)),
              Text(
                'Hold and drag to reorder',
                style: TextStyle(
                  fontSize: data.sp(10),
                  color: isDark
                      ? const Color(0xFF5A6B63)
                      : const Color(0xFFAABBB4),
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),

        // Reorderable card list
        Expanded(
          child: ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(
              data.sx(20),
              data.sy(4),
              data.sx(20),
              data.sy(20),
            ),
            buildDefaultDragHandles: false,
            onReorderItem: context.read<BuildBoardsCubit>().reorderBoards,
            proxyDecorator: (child, index, animation) => Material(
              color: Colors.transparent,
              elevation: 8,
              borderRadius: BorderRadius.circular(data.sr(18)),
              child: child,
            ),
            itemCount: boards.length,
            itemBuilder: (context, index) {
              final board = boards[index];
              return Padding(
                key: ValueKey(board.id),
                padding: EdgeInsets.only(bottom: data.sy(12)),
                child: _HorizontalBoardCard(
                  data: data,
                  isDark: isDark,
                  board: board,
                  index: index,
                  onOpen: () => _openBoard(context, board),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// Horizontal Board Card — with rename, duplicate, drag, delete
// ===========================================================================

class _HorizontalBoardCard extends StatefulWidget {
  final ResponsivePageData data;
  final bool isDark;
  final BuildBoard board;
  final int index;
  final VoidCallback onOpen;

  const _HorizontalBoardCard({
    required this.data,
    required this.isDark,
    required this.board,
    required this.index,
    required this.onOpen,
  });

  @override
  State<_HorizontalBoardCard> createState() => _HorizontalBoardCardState();
}

class _HorizontalBoardCardState extends State<_HorizontalBoardCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  Future<void> _renameBoard() async {
    var draftName = widget.board.title;
    final board = widget.board;
    final isScratch = board.type == 'scratch';
    final categoryData = board.category != null
        ? _kBuildCategories.firstWhere(
            (c) => c.name == board.category,
            orElse: () => _kBuildCategories.first,
          )
        : null;
    final accentColor =
        categoryData?.gradient.first ??
        (isScratch ? const Color(0xFF4F9672) : const Color(0xFF2A8FBF));
    final imageAsset = _categoryImageAsset(board.category);

    final renamed = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.30),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, _, _) => _GlassBoardRenameDialog(
        initialName: draftName,
        imageAsset: imageAsset,
        accentColor: accentColor,
        fallbackIcon:
            categoryData?.icon ??
            (isScratch
                ? Icons.foundation_rounded
                : Icons.home_repair_service_rounded),
        onChanged: (value) => draftName = value,
        onCancel: () => Navigator.of(dialogContext).pop(),
        onSave: () => Navigator.of(dialogContext).pop(draftName),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
    if (!mounted || renamed == null || renamed.trim().isEmpty) return;
    context.read<BuildBoardsCubit>().renameBoard(
      widget.board.id,
      renamed.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isDark = widget.isDark;
    final board = widget.board;
    final isScratch = board.type == 'scratch';

    // Track-based theming
    final trackColor = isScratch
        ? const Color(0xFF2E7D63)
        : const Color(0xFF1E6F9F);
    final trackGradient = isScratch
        ? [const Color(0xFF4F9672), const Color(0xFF2E7D63)]
        : [const Color(0xFF2A8FBF), const Color(0xFF1E6F9F)];

    // If board has a category, find its gradient for the left panel
    final categoryData = board.category != null
        ? _kBuildCategories.firstWhere(
            (c) => c.name == board.category,
            orElse: () => _kBuildCategories.first,
          )
        : null;

    final panelGradient = categoryData?.gradient ?? trackGradient;
    final panelIcon =
        categoryData?.icon ??
        (isScratch ? Icons.architecture_rounded : Icons.home_work_rounded);
    final categoryImage = _categoryImageAsset(board.category);

    final trackLabel = isScratch ? 'BUILD FROM SCRATCH' : 'RENOVATION';
    final trackIcon = isScratch
        ? Icons.foundation_rounded
        : Icons.home_repair_service_rounded;

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) => _pressCtrl.reverse(),
      onTapCancel: () => _pressCtrl.reverse(),
      onTap: widget.onOpen,
      onDoubleTap: () {
        _pressCtrl.reverse();
        widget.onOpen();
      },
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: Container(
          height: data.sr(94),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF252525) : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(18)),
            border: Border.all(
              color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE5ECE8),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: trackColor.withValues(alpha: isDark ? 0.12 : 0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              // ── Drag handle ──────────────────────────────────────────
              // ── Left icon panel ──────────────────────────────────────
              Container(
                width: data.sr(68),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: panelGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -data.sr(16),
                      left: -data.sr(16),
                      child: Container(
                        width: data.sr(56),
                        height: data.sr(56),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: data.sr(36),
                        height: data.sr(36),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.0,
                          ),
                        ),
                        child: categoryImage == null
                            ? Icon(
                                panelIcon,
                                size: data.sr(18),
                                color: Colors.white,
                              )
                            : Image.asset(
                                categoryImage,
                                width: data.sr(48),
                                height: data.sr(48),
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, _, _) => Icon(
                                  panelIcon,
                                  size: data.sr(18),
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Middle info ──────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(10),
                    vertical: data.sy(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ── Inline rename field or title ─────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              board.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: data.sp(13),
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF16222A),
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                          Tooltip(
                            message: 'Rename board',
                            child: InkResponse(
                              onTap: _renameBoard,
                              radius: data.sr(18),
                              child: SizedBox(
                                width: data.sr(30),
                                height: data.sr(30),
                                child: Icon(
                                  Icons.edit_rounded,
                                  size: data.sr(15),
                                  color: isDark
                                      ? const Color(0xFF7A8F87)
                                      : const Color(0xFF82938B),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: data.sy(4)),

                      // ── Category / track pill ─────────────────────
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: data.sx(7),
                          vertical: data.sy(2),
                        ),
                        decoration: BoxDecoration(
                          color: trackColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(data.sr(20)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              trackIcon,
                              size: data.sr(10),
                              color: trackColor,
                            ),
                            SizedBox(width: data.sx(4)),
                            Flexible(
                              child: Text(
                                trackLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: data.sp(9),
                                  fontWeight: FontWeight.w600,
                                  color: trackColor,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: data.sy(4)),
                      Text(
                        '${board.category ?? 'General project'}  •  Just now',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: data.sp(9),
                          color: isDark
                              ? const Color(0xFF7A8F87)
                              : const Color(0xFF9CAAA3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Action buttons: duplicate + delete ───────────────────
              Padding(
                padding: EdgeInsets.only(right: data.sx(8)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ReorderableDragStartListener(
                      index: widget.index,
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        size: data.sr(20),
                        color: isDark
                            ? const Color(0xFF7A8F87)
                            : const Color(0xFF8EA098),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _IconActionButton(
                          data: data,
                          isDark: isDark,
                          icon: Icons.copy_rounded,
                          iconColor: trackColor,
                          bgColor: trackColor,
                          onTap: () => context
                              .read<BuildBoardsCubit>()
                              .duplicateBoard(board.id),
                        ),
                        _IconActionButton(
                          data: data,
                          isDark: isDark,
                          icon: Icons.delete_outline_rounded,
                          iconColor: Colors.redAccent,
                          bgColor: Colors.redAccent,
                          onTap: () => context
                              .read<BuildBoardsCubit>()
                              .deleteBuildBoard(board.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Reusable small icon action button
// ===========================================================================

class _IconActionButton extends StatefulWidget {
  final ResponsivePageData data;
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final VoidCallback onTap;

  const _IconActionButton({
    required this.data,
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.onTap,
  });

  @override
  State<_IconActionButton> createState() => _IconActionButtonState();
}

class _GlassBoardRenameDialog extends StatelessWidget {
  const _GlassBoardRenameDialog({
    required this.initialName,
    required this.imageAsset,
    required this.accentColor,
    required this.fallbackIcon,
    required this.onChanged,
    required this.onCancel,
    required this.onSave,
  });

  final String initialName;
  final String? imageAsset;
  final Color accentColor;
  final IconData fallbackIcon;
  final ValueChanged<String> onChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xEE25302B), const Color(0xE619211E)]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        const Color(0xFFE8F6EF).withValues(alpha: 0.84),
                      ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.74),
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.22),
                  blurRadius: 34,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accentColor.withValues(alpha: 0.25),
                              accentColor.withValues(alpha: 0.05),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.52),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.26),
                              blurRadius: 26,
                            ),
                          ],
                        ),
                        child: imageAsset == null
                            ? Icon(fallbackIcon, size: 36, color: accentColor)
                            : Image.asset(
                                imageAsset!,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, _, _) => Icon(
                                  fallbackIcon,
                                  size: 36,
                                  color: accentColor,
                                ),
                              ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Material(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.72),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: onCancel,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(Icons.close_rounded, size: 19),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      'EDIT BOARD',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Rename your folder',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Keep your build board easy to find.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.mutedText,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  initialValue: initialName,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    labelText: 'Board name',
                    prefixIcon: Icon(
                      Icons.drive_file_rename_outline_rounded,
                      color: accentColor,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? Colors.black.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.66),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(
                        color: accentColor.withValues(alpha: 0.28),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(
                        color: accentColor.withValues(alpha: 0.22),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: accentColor, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: onCancel,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGrGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.30),
                                blurRadius: 16,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          child: TextButton.icon(
                            onPressed: onSave,
                            icon: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'Save name',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconActionButtonState extends State<_IconActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 0.82,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) async {
        await _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: Container(
          width: data.sr(28),
          height: data.sr(28),
          decoration: BoxDecoration(
            color: widget.bgColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(data.sr(8)),
            border: Border.all(
              color: widget.bgColor.withValues(alpha: 0.18),
              width: 1.0,
            ),
          ),
          child: Icon(
            widget.icon,
            size: data.sr(14),
            color: widget.iconColor.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// 3-D Floating Action Button
// ===========================================================================

class _Fab3D extends StatefulWidget {
  final ResponsivePageData data;
  final Animation<double> spinAnim;
  final VoidCallback onTap;
  final bool visible;
  final double? heroSize;

  const _Fab3D({
    required this.data,
    required this.spinAnim,
    required this.onTap,
    required this.visible,
    this.heroSize,
  });

  @override
  State<_Fab3D> createState() => _Fab3DState();
}

class _Fab3DState extends State<_Fab3D> with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final size = widget.heroSize ?? data.sr(56);
    const depthPx = 4.0;

    return AnimatedOpacity(
      opacity: widget.visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: GestureDetector(
          onTapDown: (_) => _pressCtrl.forward(),
          onTapUp: (_) async {
            await _pressCtrl.reverse();
            widget.onTap();
          },
          onTapCancel: () => _pressCtrl.reverse(),
          child: AnimatedBuilder(
            animation: Listenable.merge([_pressCtrl, widget.spinAnim]),
            builder: (_, child) {
              final press = _pressAnim.value;
              final yOffset = press * depthPx;
              return SizedBox(
                width: size,
                height: size + depthPx,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // ── Depth (shadow) layer ──────────────────────────
                    Positioned(
                      bottom: 0,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF1F5E42),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1F5E42,
                              ).withValues(alpha: 0.55 - press * 0.15),
                              blurRadius: 18 - press * 6,
                              spreadRadius: 1,
                              offset: Offset(0, 6 - press * 3),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Face layer (translates down on press) ─────────
                    Positioned(
                      top: yOffset,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: const [
                              Color(0xFF5BB386),
                              Color(0xFF3F8F68),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                            width: 1.0,
                          ),
                        ),
                        child: Center(
                          child: RotationTransition(
                            turns: widget.spinAnim,
                            child: Icon(
                              Icons.add_rounded,
                              size: size * 0.48,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Glassmorphic Overlay (active state question panel)
// ===========================================================================

class _GlassOverlay extends StatelessWidget {
  final ResponsivePageData data;
  final bool isDark;
  final Animation<double> overlayFade;
  final Animation<double> overlaySlide;
  final VoidCallback onDismiss;
  final VoidCallback onBuildScratch;
  final VoidCallback onRemodel;

  const _GlassOverlay({
    required this.data,
    required this.isDark,
    required this.overlayFade,
    required this.overlaySlide,
    required this.onDismiss,
    required this.onBuildScratch,
    required this.onRemodel,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: overlayFade,
      builder: (_, child) {
        final v = overlayFade.value;
        if (v == 0.0) return const SizedBox.shrink();
        return Stack(
          children: [
            // Tap-to-dismiss backdrop
            Positioned.fill(
              child: GestureDetector(
                onTap: onDismiss,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8 * v, sigmaY: 8 * v),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.38 * v),
                  ),
                ),
              ),
            ),

            // Question panel
            Positioned(
              left: data.sx(14),
              right: data.sx(14),
              bottom: data.sy(110),
              child: Transform.translate(
                offset: Offset(0, overlaySlide.value),
                child: Opacity(
                  opacity: v.clamp(0.0, 1.0),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(18),
                      data.sx(16),
                      data.sy(16),
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF202321) : Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(26)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFE2EBE6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: _QuestionPanel(
                      data: data,
                      isDark: isDark,
                      onBuildScratch: onBuildScratch,
                      onRemodel: onRemodel,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ===========================================================================
// Question Panel (shared between empty + active states)
// ===========================================================================

class _QuestionPanel extends StatelessWidget {
  final ResponsivePageData data;
  final bool isDark;
  final VoidCallback? onBuildScratch;
  final VoidCallback? onRemodel;

  const _QuestionPanel({
    required this.data,
    required this.isDark,
    this.onBuildScratch,
    this.onRemodel,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF16222A);
    final subtitleColor = isDark
        ? const Color(0xFFB7C8BF)
        : const Color(0xFF5F7380);

    final onScratch =
        onBuildScratch ??
        () => context.read<BuildBoardsCubit>().addBuildBoard(
          'Build from Scratch',
          'scratch',
        );
    final onRem =
        onRemodel ??
        () => context.read<BuildBoardsCubit>().addBuildBoard(
          'Remodel & Renovation',
          'remodel',
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Decorative accent row ─────────────────────────────────────
        Row(
          children: [
            Container(
              width: data.sx(4),
              height: data.sy(40),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4F9672), Color(0xFF2A8FBF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(data.sr(4)),
              ),
            ),
            SizedBox(width: data.sx(14)),
            Expanded(
              child: Text(
                'What are you Planning?',
                style: TextStyle(
                  fontSize: data.sp(20),
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  height: 1.25,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: data.sy(6)),
        Padding(
          padding: EdgeInsets.only(left: data.sx(18)),
          child: Text(
            'Pick the track that fits your project.',
            style: TextStyle(
              fontSize: data.sp(13),
              color: subtitleColor,
              letterSpacing: 0.1,
            ),
          ),
        ),
        SizedBox(height: data.sy(24)),

        // ── 3-D option buttons ────────────────────────────────────────
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ProjectTrackCard(
                  data: data,
                  isDark: isDark,
                  imageAsset:
                      'assets/images/homeowner_build_from_scratch_3d.png',
                  title: 'Build from Scratch',
                  subtitle: 'Create a new project',
                  accent: AppColors.primaryGrStart,
                  onTap: onScratch,
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: _ProjectTrackCard(
                  data: data,
                  isDark: isDark,
                  imageAsset: 'assets/images/homeowner_renovation_3d.png',
                  title: 'Remodel & Renovation',
                  subtitle: 'Upgrade existing spaces',
                  accent: const Color(0xFF1E6F9F),
                  onTap: onRem,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProjectTrackCard extends StatelessWidget {
  const _ProjectTrackCard({
    required this.data,
    required this.isDark,
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final ResponsivePageData data;
  final bool isDark;
  final String imageAsset;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(20)),
        child: Ink(
          padding: EdgeInsets.fromLTRB(
            data.sx(10),
            data.sy(10),
            data.sx(10),
            data.sy(13),
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF252525) : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(20)),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : accent.withValues(alpha: 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: isDark ? 0.08 : 0.12),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: data.sy(102).clamp(92.0, 110.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: data.sr(88),
                      height: data.sr(62),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Image.asset(
                      imageAsset,
                      width: data.sr(104).clamp(94.0, 110.0),
                      height: data.sr(104).clamp(94.0, 110.0),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ],
                ),
              ),
              SizedBox(height: data.sy(5)),
              SizedBox(
                height: data.sy(35).clamp(32.0, 38.0),
                child: Center(
                  child: Text(
                    title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? AppColors.darkText : AppColors.text,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
              SizedBox(height: data.sy(4)),
              SizedBox(
                height: data.sy(29).clamp(26.0, 31.0),
                child: Text(
                  subtitle,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.mutedText,
                    fontSize: data.sp(10.5).clamp(9.5, 10.5),
                    height: 1.25,
                  ),
                ),
              ),
              SizedBox(height: data.sy(10)),
              Container(
                height: data.sy(32).clamp(30.0, 34.0),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: accent,
                  size: data.sr(18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Category Picker Bottom Sheet
// ===========================================================================

class _CategoryPickerSheet extends StatefulWidget {
  final bool isDark;

  const _CategoryPickerSheet({required this.isDark});

  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheetCtrl;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _sheetCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..forward();
  }

  @override
  void dispose() {
    _sheetCtrl.dispose();
    super.dispose();
  }

  void _pickCategory(int index) async {
    setState(() => _selectedIndex = index);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    final cat = _kBuildCategories[index];
    context.read<BuildBoardsCubit>().addBuildBoard(
      cat.name,
      'scratch',
      category: cat.name,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bgColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF16222A);
    final subtitleColor = isDark
        ? const Color(0xFFB7C8BF)
        : const Color(0xFF5F7380);
    final dividerColor = isDark
        ? const Color(0xFF2A2A2A)
        : const Color(0xFFF0F0F0);

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(
            CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOutCubic),
          ),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
              blurRadius: 40,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Drag pill ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF3A3A3A)
                        : const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // ── Header ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF5BB386), Color(0xFF2E7D63)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Choose a Category',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                              letterSpacing: -0.3,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'What area of your home are you building?',
                            style: TextStyle(
                              fontSize: 12,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A2A)
                              : const Color(0xFFF0F0F0),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: subtitleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Divider(color: dividerColor, height: 24),
              ),

              // ── Category grid ─────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _kBuildCategories.length,
                  itemBuilder: (context, index) {
                    final cat = _kBuildCategories[index];
                    final isSelected = _selectedIndex == index;
                    return _CategoryTile(
                      category: cat,
                      isDark: isDark,
                      isSelected: isSelected,
                      onTap: () => _pickCategory(index),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Category Tile
// ===========================================================================

class _CategoryTile extends StatefulWidget {
  final _BuildCategory category;
  final bool isDark;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.category,
    required this.isDark,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 0.93,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final isDark = widget.isDark;
    final isSelected = widget.isSelected;

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) async {
        await _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: cat.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected
                ? null
                : (isDark ? const Color(0xFF252525) : const Color(0xFFF8FAF9)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? cat.gradient.first.withValues(alpha: 0.6)
                  : (isDark
                        ? const Color(0xFF3A3A3A)
                        : const Color(0xFFE8EEE9)),
              width: isSelected ? 0 : 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: cat.depth.withValues(alpha: 0.40),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.15 : 0.04,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon sphere
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isSelected
                      ? RadialGradient(
                          center: const Alignment(-0.35, -0.35),
                          radius: 0.85,
                          colors: [
                            Colors.white.withValues(alpha: 0.40),
                            Colors.white.withValues(alpha: 0.10),
                          ],
                        )
                      : null,
                  color: isSelected
                      ? null
                      : (isDark ? const Color(0xFF303030) : Colors.white),
                  border: Border.all(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.3)
                        : cat.gradient.first.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? null
                      : [
                          BoxShadow(
                            color: cat.gradient.first.withValues(
                              alpha: isDark ? 0.15 : 0.12,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Icon(
                  cat.icon,
                  size: 22,
                  color: isSelected ? Colors.white : cat.gradient.first,
                ),
              ),

              const SizedBox(height: 8),

              // Label
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  cat.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                              ? const Color(0xFFCCDDD5)
                              : const Color(0xFF2A3A32)),
                    height: 1.2,
                    letterSpacing: 0.1,
                  ),
                ),
              ),

              // Selected check
              if (isSelected) ...[
                const SizedBox(height: 4),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// 3-D Option Button
// ===========================================================================

class _OptionButton3D extends StatefulWidget {
  final ResponsivePageData data;
  final IconData icon;
  final String label;
  final String subtitle;
  final List<Color> gradientColors;
  final Color depthColor;
  final VoidCallback onTap;

  const _OptionButton3D({
    required this.data,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.gradientColors,
    required this.depthColor,
    required this.onTap,
  });

  @override
  State<_OptionButton3D> createState() => _OptionButton3DState();
}

class _OptionButton3DState extends State<_OptionButton3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
    );
    _pressAnim = CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    const depthPx = 5.0;

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) async {
        await _pressCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (_, _) {
          final press = _pressAnim.value;
          final yOffset = press * depthPx;
          return SizedBox(
            height: null,
            child: Stack(
              children: [
                // ── Depth layer ───────────────────────────────────────
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.only(top: depthPx),
                    decoration: BoxDecoration(
                      color: widget.depthColor,
                      borderRadius: BorderRadius.circular(data.sr(20)),
                    ),
                  ),
                ),

                // ── Face layer ────────────────────────────────────────
                Transform.translate(
                  offset: Offset(0, yOffset),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(14),
                      vertical: data.sy(12),
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: widget.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(data.sr(20)),
                      boxShadow: [
                        BoxShadow(
                          color: widget.gradientColors.last.withValues(
                            alpha: 0.35 - press * 0.15,
                          ),
                          blurRadius: 18 - press * 8,
                          offset: Offset(0, 6 - press * 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── 3-D icon sphere ───────────────────────
                        Container(
                          width: data.sr(48),
                          height: data.sr(48),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: const Alignment(-0.35, -0.35),
                              radius: 0.85,
                              colors: [
                                Colors.white.withValues(alpha: 0.40),
                                Colors.white.withValues(alpha: 0.08),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.30),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.icon,
                            size: data.sr(24),
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: data.sy(12)),

                        // ── Label ─────────────────────────────────
                        Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: data.sp(14),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.25,
                            letterSpacing: -0.2,
                          ),
                        ),
                        SizedBox(height: data.sy(4)),

                        // ── Subtitle ──────────────────────────────
                        Text(
                          widget.subtitle,
                          style: TextStyle(
                            fontSize: data.sp(11),
                            color: Colors.white.withValues(alpha: 0.78),
                            height: 1.3,
                          ),
                        ),
                        SizedBox(height: data.sy(8)),

                        // ── Bottom row: chip ──────────────────────
                        Row(
                          children: [
                            const Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(10),
                                vertical: data.sy(6),
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(
                                  data.sr(20),
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Select',
                                    style: TextStyle(
                                      fontSize: data.sp(10),
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  SizedBox(width: data.sx(6)),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: data.sr(12),
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

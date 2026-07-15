import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/estimates/shared/presentation/support/saved_estimate_navigation.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_feature_access.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_profile_cubit.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_saved_preview_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum _HomeownerMyProfileTab { estimates, designs, assets }

class HomeownerMyProfilePage extends StatefulWidget {
  const HomeownerMyProfilePage({super.key, this.repository});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerProfileRepositoryContract? repository;

  @override
  State<HomeownerMyProfilePage> createState() => _HomeownerMyProfilePageState();
}

class _HomeownerMyProfilePageState extends State<HomeownerMyProfilePage> {
  _HomeownerMyProfileTab _tab = _HomeownerMyProfileTab.estimates;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    DesignWishlist.instance.savedDesignsListenable.addListener(_refreshAuxData);
    PurchasedAssetsStore.instance.assetsListenable.addListener(_refreshAuxData);
  }

  @override
  void dispose() {
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _refreshAuxData,
    );
    PurchasedAssetsStore.instance.assetsListenable.removeListener(
      _refreshAuxData,
    );
    _searchController.dispose();
    super.dispose();
  }

  void _refreshAuxData() {
    if (mounted) {
      setState(() {});
    }
  }

  HomeownerProfileData _resolvedProfile(HomeownerProfileData? profile) {
    return profile ??
        const HomeownerProfileData(
          name: 'User',
          phoneNumber: '+00 000 0000000',
          city: '',
        );
  }

  String _displayLocation(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return '-----';
    }
    if (normalized.toLowerCase().contains('pakistan')) {
      return normalized;
    }
    return '$normalized, Pakistan';
  }

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    final shell = tryReadHomeOwnerDashboardShellHost(context);
    if (shell != null) {
      shell.selectHomeOwnerMainTab(0);
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  String get _searchHint => switch (_tab) {
    _HomeownerMyProfileTab.estimates => 'Search estimates...',
    _HomeownerMyProfileTab.designs => 'Search designs...',
    _HomeownerMyProfileTab.assets => 'Search assets...',
  };

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeownerProfileCubit(
        widget.repository ?? HomeownerProfileRepository(),
      )..start(),
      child: ResponsivePage(
        designWidth: HomeownerMyProfilePage._designWidth,
        designHeight: HomeownerMyProfilePage._designHeight,
        backgroundColor: const Color(0xFFECF3F8),
        statusBarForegroundColor: Colors.black,
        builder: (context, data) {
          return BlocBuilder<HomeownerProfileCubit, HomeownerProfileState>(
            builder: (context, state) {
              final profile = _resolvedProfile(state.profile);
              final wishlistDesigns = DesignWishlist
                  .instance
                  .savedDesignsListenable
                  .value
                  .entries
                  .map(
                    (entry) => HomeOwnerSavedDesignItem(
                      designId: entry.key,
                      title: entry.value.title,
                      previewImageUrl: entry.value.previewImageUrl,
                      productId: entry.value.productId,
                    ),
                  )
                  .toList(growable: false);
              final purchasedAssets = PurchasedAssetsStore
                  .instance
                  .assetsListenable
                  .value
                  .values
                  .map(
                    (asset) => HomeOwnerSavedAssetItem(
                      productId: asset.productId,
                      title: asset.title,
                      subtitle: asset.subtitle,
                      previewImageUrl: asset.previewImageUrl,
                      remainingLabel: purchasedAssetTerm2RemainingLabel(asset),
                    ),
                  )
                  .toList(growable: false);
              final normalizedQuery = _searchQuery.trim().toLowerCase();
              final filteredDesigns = wishlistDesigns
                  .where((item) {
                    return item.title.toLowerCase().contains(normalizedQuery);
                  })
                  .toList(growable: false);
              final filteredAssets = purchasedAssets
                  .where((item) {
                    return item.title.toLowerCase().contains(normalizedQuery) ||
                        item.subtitle.toLowerCase().contains(normalizedQuery) ||
                        (item.remainingLabel ?? '').toLowerCase().contains(
                          normalizedQuery,
                        );
                  })
                  .toList(growable: false);

              return Scaffold(
                backgroundColor: const Color(0xFFECF3F8),
                body: LayoutBuilder(
                  builder: (context, constraints) {
                    final pageWidth = math.min(constraints.maxWidth, 430.0);
                    return Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: pageWidth,
                        child: Stack(
                          children: [
                            SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      data.sx(16),
                                      data.sy(59),
                                      data.sx(16),
                                      data.sy(18),
                                    ),
                                    child: _MyProfileHeaderBar(
                                      data: data,
                                      onBack: () => _goBack(context),
                                    ),
                                  ),
                                  _TopProfileSection(
                                    data: data,
                                    profile: profile,
                                    cityLabel: _displayLocation(profile.city),
                                    onAvatarTap: () => AppRouter.push(
                                      context,
                                      AppRouter.homeOwnerEditProfile,
                                    ),
                                    onEditTap: () => AppRouter.push(
                                      context,
                                      AppRouter.homeOwnerEditProfile,
                                    ),
                                  ),
                                  _SavedPanel(
                                    data: data,
                                    activeTab: _tab,
                                    searchController: _searchController,
                                    searchHint: _searchHint,
                                    onSearchChanged: (value) {
                                      setState(() => _searchQuery = value);
                                    },
                                    onTabChanged: (tab) {
                                      setState(() => _tab = tab);
                                    },
                                    estimateContent: _EstimateSection(
                                      data: data,
                                      normalizedQuery: normalizedQuery,
                                    ),
                                    designsContent: filteredDesigns.isEmpty
                                        ? _EmptyProfileTabState(
                                            data: data,
                                            message: normalizedQuery.isEmpty
                                                ? 'No saved designs yet'
                                                : 'No matching results',
                                          )
                                        : HomeOwnerSavedDesignGrid(
                                            data: data,
                                            items: filteredDesigns,
                                            onItemTap: (item) {
                                              final url = item.previewImageUrl
                                                  .trim();
                                              AppRouter.push(
                                                context,
                                                AppRouter
                                                    .homeOwnerInspirationProductDetails,
                                                arguments: {
                                                  'designId': item.designId,
                                                  'title': item.title,
                                                  'previewImageUrl': url.isEmpty
                                                      ? null
                                                      : url,
                                                  if (item.productId != null &&
                                                      item.productId!
                                                          .trim()
                                                          .isNotEmpty)
                                                    'productId': item.productId,
                                                  'hideProductActions': true,
                                                },
                                              );
                                            },
                                            onFavoriteTap: (item) {
                                              HomeownerInspirationFeatureAccess.toggleWishlist(
                                                designId: item.designId,
                                                title: item.title,
                                                previewImageUrl: item
                                                    .previewImageUrl
                                                    .trim(),
                                                productId: item.productId,
                                              );
                                            },
                                          ),
                                    assetsContent: filteredAssets.isEmpty
                                        ? _EmptyProfileTabState(
                                            data: data,
                                            message: normalizedQuery.isEmpty
                                                ? 'No saved assets yet'
                                                : 'No matching results',
                                          )
                                        : HomeOwnerSavedAssetGrid(
                                            data: data,
                                            items: filteredAssets,
                                            onItemTap: (item) {
                                              final url = item.previewImageUrl
                                                  .trim();
                                              AppRouter.push(
                                                context,
                                                AppRouter
                                                    .homeOwnerInspirationProductDetails,
                                                arguments: {
                                                  'designId': item.productId,
                                                  'title': item.title,
                                                  'previewImageUrl': url.isEmpty
                                                      ? null
                                                      : url,
                                                  'productId': item.productId,
                                                  'hideProductActions': true,
                                                },
                                              );
                                            },
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            if (state.loading && state.profile == null)
                              const Positioned.fill(
                                child: IgnorePointer(
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF4C8F70),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MyProfileHeaderBar extends StatelessWidget {
  const _MyProfileHeaderBar({required this.data, required this.onBack});

  final ResponsivePageData data;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(data.sr(18)),
          child: Container(
            width: data.sr(36),
            height: data.sr(36),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(data.sr(18)),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Color(0xFF11151D),
            ),
          ),
        ),
        const Spacer(),
        Text(
          'My Profile',
          style: TextStyle(
            color: const Color(0xFF11151D),
            fontSize: data.sp(24).clamp(20.0, 24.0),
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        SizedBox(width: data.sr(36), height: data.sr(36)),
      ],
    );
  }
}

class _TopProfileSection extends StatelessWidget {
  const _TopProfileSection({
    required this.data,
    required this.profile,
    required this.cityLabel,
    required this.onAvatarTap,
    required this.onEditTap,
  });

  final ResponsivePageData data;
  final HomeownerProfileData profile;
  final String cityLabel;
  final VoidCallback onAvatarTap;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final estimateCountStream = user == null
        ? HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates()
        : HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(user.uid);
    return Container(
      color: const Color(0xFFECF3F8),
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileAvatar(
            data: data,
            imageUrl: profile.photoUrl,
            initials: _initials(profile.name),
            onTap: onAvatarTap,
            onEdit: onEditTap,
          ),
          const SizedBox(height: 12),
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.home_work_outlined,
                  size: 14,
                  color: Color(0xFF4B8E6F),
                ),
                const SizedBox(width: 6),
                Text(
                  'Home Owner',
                  style: TextStyle(
                    color: const Color(0xFF11151D),
                    fontSize: data.sp(12.5).clamp(11.0, 12.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            profile.name,
            style: TextStyle(
              color: const Color(0xFF11151D),
              fontSize: data.sp(25).clamp(22.0, 25.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Profile completion',
                      style: TextStyle(
                        color: const Color(0xFF11151D),
                        fontSize: data.sp(13).clamp(12.0, 13.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      profile.city.trim().isEmpty ? '67%' : '100%',
                      style: TextStyle(
                        color: const Color(0xFF4B8E6F),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: profile.city.trim().isEmpty ? 0.67 : 1.0,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE3ECE7),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF4B8E6F),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  profile.city.trim().isEmpty
                      ? 'Add your city from Edit Profile to complete this page.'
                      : 'Your homeowner profile is ready.',
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(11.5).clamp(10.5, 11.5),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: StreamBuilder<List<SavedEstimate>>(
                  stream: estimateCountStream,
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return _StatCard(
                      data: data,
                      value: count.toString(),
                      label: 'Estimates',
                      icon: Icons.description_outlined,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  data: data,
                  value: profile.city.trim().isEmpty ? '0' : '1',
                  label: 'City',
                  icon: Icons.location_city_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                _DetailRow(
                  data: data,
                  icon: Icons.phone_outlined,
                  text: profile.phoneNumber,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  data: data,
                  icon: Icons.location_on_outlined,
                  text: cityLabel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedPanel extends StatelessWidget {
  const _SavedPanel({
    required this.data,
    required this.activeTab,
    required this.searchController,
    required this.searchHint,
    required this.onSearchChanged,
    required this.onTabChanged,
    required this.estimateContent,
    required this.designsContent,
    required this.assetsContent,
  });

  final ResponsivePageData data;
  final _HomeownerMyProfileTab activeTab;
  final TextEditingController searchController;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<_HomeownerMyProfileTab> onTabChanged;
  final Widget estimateContent;
  final Widget designsContent;
  final Widget assetsContent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF0F5F3),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        data.sx(12),
        data.sy(24),
        data.sx(12),
        math.max(24.0, MediaQuery.paddingOf(context).bottom + 14.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Saved Items',
            style: TextStyle(
              color: const Color(0xFF11151D),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(12)),
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE8E8E8),
              borderRadius: BorderRadius.circular(data.sr(14)),
            ),
            padding: EdgeInsets.all(data.sr(3)),
            child: Row(
              children: [
                _SegmentChip(
                  data: data,
                  label: 'My Estimates',
                  selected: activeTab == _HomeownerMyProfileTab.estimates,
                  onTap: () => onTabChanged(_HomeownerMyProfileTab.estimates),
                ),
                _SegmentChip(
                  data: data,
                  label: 'My Designs',
                  selected: activeTab == _HomeownerMyProfileTab.designs,
                  onTap: () => onTabChanged(_HomeownerMyProfileTab.designs),
                ),
                _SegmentChip(
                  data: data,
                  label: 'My Assets',
                  selected: activeTab == _HomeownerMyProfileTab.assets,
                  onTap: () => onTabChanged(_HomeownerMyProfileTab.assets),
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(10)),
          Container(
            height: data.sy(49).clamp(46.0, 52.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(data.sr(41)),
              border: Border.all(color: const Color(0xFFD7D7D7)),
            ),
            padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  color: const Color(0xFF8C95A3),
                  size: data.sr(20),
                ),
                SizedBox(width: data.sx(6)),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: searchHint,
                      hintStyle: TextStyle(
                        color: const Color(0xFF8C95A3),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: TextStyle(
                      color: const Color(0xFF3E3E3E),
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(14)),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: data.sy(300)),
            child: switch (activeTab) {
              _HomeownerMyProfileTab.estimates => estimateContent,
              _HomeownerMyProfileTab.designs => designsContent,
              _HomeownerMyProfileTab.assets => assetsContent,
            },
          ),
        ],
      ),
    );
  }
}

class _EstimateSection extends StatelessWidget {
  const _EstimateSection({required this.data, required this.normalizedQuery});

  final ResponsivePageData data;
  final String normalizedQuery;

  @override
  Widget build(BuildContext context) {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    if (user == null) {
      return StreamBuilder<List<SavedEstimate>>(
        stream: HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates(),
        builder: (context, snapshot) {
          final filtered = (snapshot.data ?? const <SavedEstimate>[])
              .where(
                (estimate) =>
                    estimate.title.toLowerCase().contains(normalizedQuery),
              )
              .toList(growable: false);
          if (filtered.isEmpty) {
            return _EmptyProfileTabState(
              data: data,
              message: normalizedQuery.isEmpty
                  ? 'No saved estimates on this device yet'
                  : 'No matching results',
            );
          }
          return _EstimateList(data: data, estimates: filtered);
        },
      );
    }
    return StreamBuilder<List<SavedEstimate>>(
      stream: HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(
        user.uid,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          HomeownerEstimateFeatureAccess.refreshSavedEstimatesForUser(user.uid);
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
          );
        }
        final filtered = (snapshot.data ?? const <SavedEstimate>[])
            .where(
              (estimate) =>
                  estimate.title.toLowerCase().contains(normalizedQuery),
            )
            .toList(growable: false);
        if (filtered.isEmpty) {
          return _EmptyProfileTabState(
            data: data,
            message: normalizedQuery.isEmpty
                ? 'No saved estimates yet'
                : 'No matching results',
          );
        }
        return _EstimateList(data: data, estimates: filtered);
      },
    );
  }
}

class _EstimateList extends StatelessWidget {
  const _EstimateList({required this.data, required this.estimates});

  final ResponsivePageData data;
  final List<SavedEstimate> estimates;

  Map<String, dynamic> _detailDoc(SavedEstimate estimate) {
    return Map<String, dynamic>.from(estimate.detailPayload);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: estimates.length,
      separatorBuilder: (_, _) => SizedBox(height: data.sy(12)),
      itemBuilder: (context, index) {
        final estimate = estimates[index];
        return _EstimateCard(
          data: data,
          title: estimate.title,
          dateText: estimate.dateText,
          folderIconId: estimate.folderIconId ?? EstimateFolderIcons.defaultId,
          onView: () {
            final doc = _detailDoc(estimate);
            AppRouter.push(
              context,
              savedEstimateDetailRoute(doc),
              arguments: savedEstimateOpenArguments(
                doc,
                firestoreDocId: estimate.remoteId,
              ),
            );
          },
        );
      },
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({
    required this.data,
    required this.title,
    required this.dateText,
    required this.folderIconId,
    required this.onView,
  });

  final ResponsivePageData data;
  final String title;
  final String dateText;
  final String folderIconId;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(data.sr(13)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Center(
              child: EstimateFolderIcons.iconWidgetForId(
                folderIconId,
                size: data.sr(22),
                color: AppColors.primaryGrStart,
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  dateText,
                  style: TextStyle(
                    color: const Color(0xFF6A7282),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onView,
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
              height: data.sy(30).clamp(28.0, 32.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(8)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white,
                    size: data.sr(14),
                  ),
                  SizedBox(width: data.sx(4)),
                  Text(
                    'View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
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

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.data,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: data.sy(42).clamp(38.0, 44.0),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(12)),
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(4)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF0A0A0A),
                    fontSize: data.sp(13).clamp(11.0, 13.0),
                    fontWeight: FontWeight.w500,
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

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.data,
    required this.imageUrl,
    required this.initials,
    required this.onTap,
    required this.onEdit,
  });

  final ResponsivePageData data;
  final String imageUrl;
  final String initials;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFF2F3F4),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x28000000),
                        blurRadius: 12,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: imageUrl.trim().isNotEmpty
                      ? FirestoreImage(
                          uri: imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          placeholder: _AvatarFallback(initials: initials),
                        )
                      : _AvatarFallback(initials: initials),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 3,
              child: InkWell(
                onTap: onEdit,
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(
                    Icons.edit_rounded,
                    size: 18,
                    color: Color(0xFF11151D),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.data,
    required this.value,
    required this.label,
    required this.icon,
  });

  final ResponsivePageData data;
  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.fromLTRB(13, 10, 12, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFE),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    color: const Color(0xFF11151D),
                    fontSize: data.sp(19).clamp(17.0, 19.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: const Color(0xFF4A5565)),
            ],
          ),
          const Spacer(),
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF7A8391),
              fontSize: data.sp(11).clamp(10.0, 11.0),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.data,
    required this.icon,
    required this.text,
  });

  final ResponsivePageData data;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 20,
          child: Icon(icon, size: 20, color: const Color(0xFF7E899A)),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(14.5).clamp(13.0, 14.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyProfileTabState extends StatelessWidget {
  const _EmptyProfileTabState({required this.data, required this.message});

  final ResponsivePageData data;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: data.sy(24)),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF8C95A3),
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  var value = 'U';
  if (parts.isNotEmpty) {
    value = parts.first.substring(0, 1).toUpperCase();
    if (parts.length > 1) {
      value += parts.last.substring(0, 1).toUpperCase();
    }
  }
  return value;
}

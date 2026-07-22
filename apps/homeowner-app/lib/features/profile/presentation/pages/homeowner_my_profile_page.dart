import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/features/checkout/data/services/homeowner_purchase_order_service.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_profile_cubit.dart';
import 'package:app/features/profile/presentation/widgets/profile_picture_helper.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/app/router/home_owner_saved_tab.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class HomeownerMyProfilePage extends StatefulWidget {
  const HomeownerMyProfilePage({super.key, this.repository});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerProfileRepositoryContract? repository;

  @override
  State<HomeownerMyProfilePage> createState() => _HomeownerMyProfilePageState();
}

class _HomeownerMyProfilePageState extends State<HomeownerMyProfilePage> {
  late final Stream<List<HomeownerPurchaseOrderStatus>> _purchaseOrders;

  @override
  void initState() {
    super.initState();
    _purchaseOrders = const HomeownerPurchaseOrderService().watchMyOrders();
    PurchasedAssetsStore.instance.ensureFirebaseSyncStarted();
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBackground = isDark
        ? AppColors.darkBackground
        : const Color(0xFFECF3F8);
    return BlocProvider(
      create: (_) => HomeownerProfileCubit(
        widget.repository ?? HomeownerProfileRepository(),
      )..start(),
      child: ResponsivePage(
        designWidth: HomeownerMyProfilePage._designWidth,
        designHeight: HomeownerMyProfilePage._designHeight,
        backgroundColor: pageBackground,
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
          return BlocBuilder<HomeownerProfileCubit, HomeownerProfileState>(
            builder: (context, state) {
              final profile = _resolvedProfile(state.profile);
              final designCount =
                  DesignWishlist.instance.savedDesignsListenable.value.length;
              final purchasedAssetValues =
                  PurchasedAssetsStore.instance.assetsListenable.value.values;
              final purchasedAssetTransactions =
                  purchasedAssetValues.toList(growable: false)..sort((a, b) {
                    final aMs = a.purchasedAtMs ?? 0;
                    final bMs = b.purchasedAtMs ?? 0;
                    return bMs.compareTo(aMs);
                  });

              return Scaffold(
                backgroundColor: pageBackground,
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
                                    designCount: designCount,
                                    assetCount: purchasedAssetValues.length,
                                    onAvatarTap: () => AppRouter.push(
                                      context,
                                      AppRouter.homeOwnerEditProfile,
                                    ),
                                    onEditTap: () => AppRouter.push(
                                      context,
                                      AppRouter.homeOwnerEditProfile,
                                    ),
                                  ),
                                  _TransactionHistorySection(
                                    data: data,
                                    transactions: purchasedAssetTransactions,
                                    pendingOrders: _purchaseOrders,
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
    final foregroundColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkText
        : const Color(0xFF1F1F39);
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'My Profile',
      foregroundColor: foregroundColor,
      onBack: onBack,
    );
  }
}

class _TopProfileSection extends StatelessWidget {
  const _TopProfileSection({
    required this.data,
    required this.profile,
    required this.cityLabel,
    required this.designCount,
    required this.assetCount,
    required this.onAvatarTap,
    required this.onEditTap,
  });

  final ResponsivePageData data;
  final HomeownerProfileData profile;
  final String cityLabel;
  final int designCount;
  final int assetCount;
  final VoidCallback onAvatarTap;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final estimateCountStream = user == null
        ? HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates()
        : HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(user.uid);
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF263D33), Color(0xFF15251E)],
                    )
                  : AppColors.primaryGrGradient,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryGrEnd.withValues(alpha: 0.25),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              children: [
                const Positioned(
                  right: -34,
                  top: -38,
                  child: _ProfileHeroOrb(size: 132),
                ),
                const Positioned(
                  left: -28,
                  bottom: -48,
                  child: _ProfileHeroOrb(size: 104),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                  child: Column(
                    children: [
                      _ProfileAvatar(
                        data: data,
                        imageUrl: profile.photoUrl,
                        initials: _initials(profile.name),
                        onTap: () {
                          ProfilePictureActionsDialog.show(
                            context,
                            photoUrl: profile.photoUrl,
                            placeholder: _AvatarFallback(
                              initials: _initials(profile.name),
                            ),
                            heroTag: 'profile_avatar_hero',
                            onSelectSource: (source) async {
                              final picked = await ImagePicker().pickImage(
                                source: source,
                                imageQuality: 85,
                              );
                              if (picked != null && context.mounted) {
                                context
                                    .read<HomeownerProfileCubit>()
                                    .updateProfileImage(picked.path);
                              }
                            },
                            onRemove: () {
                              context
                                  .read<HomeownerProfileCubit>()
                                  .updateProfileImage('DELETE');
                            },
                          );
                        },
                        onEdit: onAvatarTap,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        profile.name.trim().isEmpty
                            ? 'Homeowner'
                            : profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(24).clamp(21.0, 25.0),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.home_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'HOMEOWNER ACCOUNT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _HeroContactRow(
                        data: data,
                        phone: profile.phoneNumber.trim().isEmpty
                            ? 'Phone number not available'
                            : profile.phoneNumber,
                        location: cityLabel,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onEditTap,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryGrEnd,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text(
                            'Edit profile',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          // Stats Row
          Row(
            children: [
              Expanded(
                child: StreamBuilder<List<SavedEstimate>>(
                  stream: estimateCountStream,
                  builder: (context, snapshot) {
                    final count =
                        snapshot.data
                            ?.where((estimate) => !estimate.isBuildBoardOnly)
                            .length ??
                        0;
                    return _StatCard(
                      data: data,
                      value: count.toString(),
                      label: 'My Estimates',
                      icon: Icons.description_outlined,
                      onTap: () {
                        final shell = tryReadHomeOwnerDashboardShellHost(
                          context,
                        );
                        if (shell != null) {
                          shell.selectHomeOwnerMainTab(1);
                        } else {
                          AppRouter.push(context, AppRouter.homeOwnerEstimates);
                        }
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  data: data,
                  value: designCount.toString(),
                  label: 'My Designs',
                  icon: Icons.favorite_border_rounded,
                  onTap: () {
                    final shell = tryReadHomeOwnerDashboardShellHost(context);
                    if (shell != null) {
                      shell.showHomeOwnerSavedTab(HomeOwnerSavedTab.designs);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  data: data,
                  value: assetCount.toString(),
                  label: 'My Assets',
                  icon: Icons.inventory_2_outlined,
                  onTap: () {
                    // Navigate / Scroll to Transaction History
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionHistorySection extends StatelessWidget {
  const _TransactionHistorySection({
    required this.data,
    required this.transactions,
    required this.pendingOrders,
  });

  final ResponsivePageData data;
  final List<PurchasedAssetMeta> transactions;
  final Stream<List<HomeownerPurchaseOrderStatus>> pendingOrders;

  static final NumberFormat _pkrFormatter = NumberFormat('#,##0');
  static final DateFormat _dateFormatter = DateFormat('dd MMM yyyy');

  String _amountLabel(PurchasedAssetMeta asset) {
    final price = asset.unitPricePkr;
    if (price == null || price <= 0) {
      return 'PKR --';
    }
    return 'PKR ${_pkrFormatter.format(price)}';
  }

  String _dateLabel(PurchasedAssetMeta asset) {
    final ms = asset.purchasedAtMs;
    if (ms == null || ms <= 0) {
      return 'Date pending';
    }
    return _dateFormatter.format(DateTime.fromMillisecondsSinceEpoch(ms));
  }

  String _statusLabel(PurchasedAssetMeta asset) {
    if (asset.hasOutstandingArchitectureTerm2) {
      return 'Part paid';
    }
    return 'Paid';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = math.max(
      data.sy(18),
      data.homeOwnerShellNavOverlayHeight(context),
    );
    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Transaction History',
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF11151D),
                fontSize: data.sp(18).clamp(16.0, 18.0),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<HomeownerPurchaseOrderStatus>>(
            stream: pendingOrders,
            builder: (context, snapshot) {
              final orders = snapshot.data ?? const [];
              final visibleOrders = orders
                  .where((order) => order.status != 'approved')
                  .toList(growable: false);
              if (visibleOrders.isEmpty && transactions.isEmpty) {
                return TactileCard(
                  onTap: null,
                  color: isDark
                      ? AppColors.darkSurface.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.9),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder.withValues(alpha: 0.5)
                        : const Color(0xFFE5ECE8),
                    width: 1,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      snapshot.connectionState == ConnectionState.waiting
                          ? 'Loading transactions…'
                          : 'No asset purchases yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF8C95A3),
                        fontSize: data.sp(13.5).clamp(12.0, 13.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final order in visibleOrders) ...[
                    _TransactionHistoryCard(
                      data: data,
                      title: order.title,
                      subtitle:
                          'Architecture · Term ${order.architectureTermIndex}',
                      amount: order.totalDuePkr <= 0
                          ? 'PKR --'
                          : 'PKR ${_pkrFormatter.format(order.totalDuePkr)}',
                      date: order.submittedAt == null
                          ? 'Submitted'
                          : _dateFormatter.format(order.submittedAt!),
                      status: order.status == 'rejected'
                          ? 'Needs attention'
                          : 'Under review',
                      isPartial: true,
                    ),
                    const SizedBox(height: 12),
                  ],
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: transactions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final asset = transactions[index];
                      return _TransactionHistoryCard(
                        data: data,
                        title: asset.title,
                        subtitle: asset.subtitle.trim().isEmpty
                            ? asset.productId
                            : asset.subtitle,
                        amount: _amountLabel(asset),
                        date: _dateLabel(asset),
                        status: _statusLabel(asset),
                        isPartial: asset.hasOutstandingArchitectureTerm2,
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TransactionHistoryCard extends StatelessWidget {
  const _TransactionHistoryCard({
    required this.data,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.status,
    required this.isPartial,
  });

  final ResponsivePageData data;
  final String title;
  final String subtitle;
  final String amount;
  final String date;
  final String status;
  final bool isPartial;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isPartial
        ? const Color(0xFFC5A059)
        : const Color(0xFF4B8E6F);
    return TactileCard(
      onTap: () {
        // Optional receipt tap actions
      },
      color: isDark
          ? AppColors.darkSurface.withValues(alpha: 0.7)
          : Colors.white.withValues(alpha: 0.9),
      border: Border.all(
        color: isDark
            ? AppColors.darkBorder.withValues(alpha: 0.5)
            : const Color(0xFFE5ECE8),
        width: 1,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF4B8E6F).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Color(0xFF4B8E6F),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF11151D),
                    fontSize: data.sp(14).clamp(13.0, 14.5),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6A7282),
                    fontSize: data.sp(11.5).clamp(10.5, 11.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  date,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF8C95A3),
                    fontSize: data.sp(11).clamp(10.0, 11.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                amount,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF11151D),
                  fontSize: data.sp(13.5).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: data.sp(10.5).clamp(9.0, 10.5),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileHeroOrb extends StatelessWidget {
  const _ProfileHeroOrb({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.07),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
    );
  }
}

class _HeroContactRow extends StatelessWidget {
  const _HeroContactRow({
    required this.data,
    required this.phone,
    required this.location,
  });

  final ResponsivePageData data;
  final String phone;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          _HeroContactItem(data: data, icon: Icons.phone_outlined, text: phone),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.16),
            ),
          ),
          _HeroContactItem(
            data: data,
            icon: Icons.location_on_outlined,
            text: location,
          ),
        ],
      ),
    );
  }
}

class _HeroContactItem extends StatelessWidget {
  const _HeroContactItem({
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
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 17),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(13.5).clamp(12.0, 14.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avatarSize = data.sr(132).clamp(118.0, 138.0);
    return SizedBox(
      width: avatarSize,
      height: avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFC5A059),
                      Color(0xFF3F7F62),
                      Color(0xFFC5A059),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF3F7F62).withValues(alpha: 0.15),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? const Color(0xFF090E0C) : Colors.white,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Hero(
                      tag: 'profile_avatar_hero',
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
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Material(
              color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
              shape: const CircleBorder(),
              elevation: 4,
              child: InkWell(
                onTap: onEdit,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.edit_rounded,
                    size: 18,
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF11151D),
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
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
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
    this.onTap,
  });

  final ResponsivePageData data;
  final String value;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TactileCard(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.fromLTRB(13, 10, 12, 8),
      color: isDark
          ? AppColors.darkSurface.withValues(alpha: 0.7)
          : const Color(0xFFFBFDFE),
      border: Border.all(
        color: isDark
            ? AppColors.darkBorder.withValues(alpha: 0.5)
            : const Color(0xFFE5ECE8),
        width: 1,
      ),
      child: SizedBox(
        height: 48,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkText
                          : const Color(0xFF11151D),
                      fontSize: data.sp(18).clamp(16.0, 18.0),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  icon,
                  size: 18,
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF4A5565),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF7A8391),
                fontSize: data.sp(10.5).clamp(9.0, 10.5),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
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

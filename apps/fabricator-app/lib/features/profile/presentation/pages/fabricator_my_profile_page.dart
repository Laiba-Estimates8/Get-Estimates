import 'dart:math' as math;

import 'package:app/core/di/injector.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/profile/application/usecases/watch_fabricator_review_bundle_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_completion.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:app/features/profile/presentation/widgets/fabricator_profile_photo_widgets.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:app/features/stories/presentation/widgets/fabricator_active_story_avatar_ring.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

class FabricatorMyProfilePage extends StatelessWidget {
  const FabricatorMyProfilePage({
    super.key,
    this.profileOverride,
    this.onBack,
    this.showBack = true,
    this.showPastProjectsViewAll = true,
    this.additionalContent,
    this.isDesigner = false,
  });

  final FabricatorProfile? profileOverride;
  final VoidCallback? onBack;
  final bool showBack;
  final bool showPastProjectsViewAll;
  final Widget? additionalContent;
  final bool isDesigner;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return ProfilePage(
          data: data,
          profileOverride: profileOverride,
          onBack: onBack,
          showBack: showBack,
          showPastProjectsViewAll: showPastProjectsViewAll,
          additionalContent: additionalContent,
          isDesigner: isDesigner,
        );
      },
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.data,
    this.profileOverride,
    this.onBack,
    this.showBack = true,
    this.showPastProjectsViewAll = true,
    this.additionalContent,
    this.isDesigner = false,
    super.key,
  });

  final ResponsivePageData data;
  final FabricatorProfile? profileOverride;
  final VoidCallback? onBack;
  final bool showBack;
  final bool showPastProjectsViewAll;
  final Widget? additionalContent;
  final bool isDesigner;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const String _emptyValue = '-----';

  static const ProfileData _emptyProfile = ProfileData(
    name: _emptyValue,
    profession: _emptyValue,
    products: _emptyValue,
    rating: _emptyValue,
    totalSales: _emptyValue,
    views: _emptyValue,
    location: _emptyValue,
    phone: _emptyValue,
    email: _emptyValue,
    about: _emptyValue,
    profileImageUrl: '',
    completionPercentage: 0,
  );

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppPalette.greenRight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Future<void> _copyToClipboard(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    _showMessage('$label copied to clipboard');
  }

  ProfileData _profileDataFromRemote(
    FabricatorProfile? remoteProfile, {
    int? pastProjectsCount,
    bool hasPaidSubscription = false,
  }) {
    if (remoteProfile == null) {
      return _emptyProfile;
    }
    final completion = FabricatorProfileCompletion(
      hasAccount: remoteProfile.userId.trim().isNotEmpty,
      isVerified: remoteProfile.isVerified,
      pastProjectsCount: pastProjectsCount ?? 0,
      hasPaidSubscription: hasPaidSubscription,
    );
    final rawEmail = remoteProfile.email.trim();
    final rawAbout = remoteProfile.about.trim();
    final rawLocation = remoteProfile.city.trim();
    final rawPhone = remoteProfile.phoneNumber.trim();
    return ProfileData(
      name: _displayValue(remoteProfile.displayName),
      profession: remoteProfile.hasWorkCategory
          ? remoteProfile.displayWorkCategory
          : _emptyValue,
      products: pastProjectsCount == null
          ? _emptyValue
          : pastProjectsCount.toString(),
      rating: remoteProfile.primaryRatingCount > 0
          ? remoteProfile.primaryRatingAverage.toStringAsFixed(1)
          : _emptyValue,
      totalSales: _emptyValue,
      views: _emptyValue,
      location: _displayLocation(rawLocation),
      phone: _displayValue(rawPhone),
      email: _displayValue(rawEmail),
      about: _displayValue(rawAbout),
      profileImageUrl: remoteProfile.profileImageUrl,
      completionPercentage: completion.percentage,
    );
  }

  String _displayValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? _emptyValue : trimmed;
  }

  String _displayLocation(String value) {
    final normalized = _displayValue(value);
    if (normalized == _emptyValue) {
      return normalized;
    }
    if (normalized.toLowerCase().contains('pakistan')) {
      return normalized;
    }
    return '$normalized, Pakistan';
  }

  String _subscriptionBadgeTextFromViewData(
    FabricatorSubscriptionViewData? viewData,
  ) {
    final subscription = viewData?.subscription ?? const <String, dynamic>{};
    final status = (subscription['status'] ?? '').toString().trim();
    final directPlanLabel = (subscription['planLabel'] ?? '').toString().trim();
    if (status == 'trialing') {
      return 'Trial';
    }
    if (directPlanLabel.isNotEmpty) {
      return _baseSubscriptionLabel(directPlanLabel);
    }
    final planId = (subscription['planId'] ?? '').toString().trim();
    if (planId.isEmpty) {
      return '';
    }
    return _baseSubscriptionLabel(
      planId.replaceAll('_monthly', '').replaceAll('_yearly', ''),
    );
  }

  String _baseSubscriptionLabel(String value) {
    final normalized = value
        .replaceAll('Monthly', '')
        .replaceAll('Yearly', '')
        .replaceAll('_monthly', '')
        .replaceAll('_yearly', '')
        .replaceAll('_', ' ')
        .trim();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ProfileCubit>()..initialize()),
        BlocProvider(
          create: (_) => getIt<FabricatorPastProjectsCubit>()..initialize(),
        ),
        BlocProvider(
          create: (_) => getIt<FabricatorSubscriptionCubit>()..start(),
        ),
        BlocProvider(
          create: (_) => getIt<FabricatorActiveStoryCubit>()..start(),
        ),
      ],
      child: BlocListener<ProfileCubit, ProfileState>(
        listener: (context, state) {
          final error = state.error?.trim() ?? '';
          if (error.isNotEmpty) {
            _showMessage(error);
          }
        },
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            final projectsState = context
                .watch<FabricatorPastProjectsCubit>()
                .state;
            final subscriptionState = context
                .watch<FabricatorSubscriptionCubit>()
                .state;
            final activeStoryGroup = context
                .watch<FabricatorActiveStoryCubit>()
                .state
                .activeGroup;
            final profile = _profileDataFromRemote(
              widget.profileOverride ?? state.profile,
              pastProjectsCount: projectsState.loading
                  ? null
                  : projectsState.projects.length,
              hasPaidSubscription:
                  FabricatorProfileCompletion.isPaidSubscription(
                    subscriptionState.viewData?.subscription,
                  ),
            );
            final projects = projectsState.projects
                .take(3)
                .toList(growable: false);
            return Scaffold(
              backgroundColor: AppColors.pageBackground(context),
              body: LayoutBuilder(
                builder: (context, constraints) {
                  // The reference screen maps closely to a 375 logical-pixel design.
                  // A 430 px cap keeps the same mobile composition on tablets/web.
                  final pageWidth = math.min(constraints.maxWidth, 430.0);

                  return ColoredBox(
                    color: AppColors.pageBackground(context),
                    child: Align(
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
                                      widget.data.sx(16),
                                      widget.data.sy(59),
                                      widget.data.sx(16),
                                      widget.data.sy(20),
                                    ),
                                    child: widget.showBack
                                        ? FabricatorBackTitleHeaderRow(
                                            data: widget.data,
                                            title: 'My Profile',
                                            onBack: () {
                                              if (widget.onBack != null) {
                                                widget.onBack!();
                                                return;
                                              }
                                              if (context.canPop()) {
                                                context.pop();
                                                return;
                                              }
                                              context.goNamed(
                                                AppRouter.fabricatorInterface,
                                              );
                                            },
                                          )
                                        : Center(
                                            child: Text(
                                              'My Profile',
                                              style:
                                                  FabricatorBackTitleHeaderRow.titleStyle(
                                                    widget.data,
                                                  ),
                                            ),
                                          ),
                                  ),
                                  ProfileHeader(
                                    profile: profile,
                                    subscriptionBadgeText:
                                        _subscriptionBadgeTextFromViewData(
                                          subscriptionState.viewData,
                                        ),
                                    onAvatarTap: () {
                                      if (activeStoryGroup != null) {
                                        Navigator.of(context).push(
                                          PageRouteBuilder<void>(
                                            opaque: false,
                                            pageBuilder:
                                                (
                                                  _,
                                                  animation,
                                                  secondaryAnimation,
                                                ) => StoryViewerSheet(
                                                  repository:
                                                      getIt<
                                                        StoriesRepository
                                                      >(),
                                                  groups: <StoryGroup>[
                                                    activeStoryGroup,
                                                  ],
                                                  initialGroupIndex: 0,
                                                ),
                                          ),
                                        );
                                        return;
                                      }
                                      showFabricatorProfilePhotoViewer(
                                        context,
                                        title: 'Profile Photo',
                                        initials: profile.initials,
                                        imageUrl: profile.profileImageUrl,
                                        primaryActionLabel: 'Edit Profile',
                                        onPrimaryAction: () {
                                          context.pushNamed(
                                            AppRouter.fabricatorEditProfile,
                                            extra: {'professionalRole': widget.isDesigner ? 'architect' : 'fabricator'},
                                          );
                                        },
                                      );
                                    },
                                    onEdit: () {
                                      context.pushNamed(
                                        AppRouter.fabricatorEditProfile,
                                        extra: {'professionalRole': widget.isDesigner ? 'architect' : 'fabricator'},
                                      );
                                    },
                                  ),
                                  ProfileDetailsPanel(
                                    profile: profile,
                                    onShare: () => _copyToClipboard(
                                      'Profile link',
                                      state.profile?.resolvedPublicShareUrl ??
                                          'https://getestimates.pk/profile/fabricator/${state.profile?.resolvedPublicProfileSlug ?? ''}',
                                    ),
                                    onLocationTap: () => _copyToClipboard(
                                      'Location',
                                      profile.location,
                                    ),
                                    onPhoneTap: () => _copyToClipboard(
                                      'Phone number',
                                      profile.phone,
                                    ),
                                    onEmailTap: () => _copyToClipboard(
                                      'Email address',
                                      profile.email,
                                    ),
                                  ),
                                  if (widget.additionalContent != null)
                                    widget.additionalContent!,
                                  if (state.profile != null)
                                    ProfileReviewPanels(
                                      profile: state.profile!,
                                      onCopyShareLink: () => _copyToClipboard(
                                        'Profile link',
                                        state.profile!.resolvedPublicShareUrl,
                                      ),
                                      onPreviewPublicProfile: () {
                                        context.push(
                                          '/public/fabricator/${state.profile!.resolvedPublicProfileSlug}',
                                        );
                                      },
                                    ),
                                  PastProjectsPanel(
                                    projects: projects,
                                    loading: projectsState.loading,
                                    onViewAll: widget.showPastProjectsViewAll
                                        ? () {
                                            context.pushNamed(
                                              AppRouter.fabricatorPastProjects,
                                            );
                                          }
                                        : null,
                                    onViewProject: (project) {
                                      context.pushNamed(
                                        AppRouter.fabricatorPastProjectDetails,
                                        extra:
                                            FabricatorPastProjectRoutePayload(
                                              projectId: project.id,
                                              popRoute:
                                                  AppRouter.fabricatorMyProfile,
                                            ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            if (state.loading && state.profile == null)
                              const Positioned.fill(
                                child: IgnorePointer(
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: AppPalette.greenLeft,
                                    ),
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
            );
          },
        ),
      ),
    );
  }
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.profile,
    required this.subscriptionBadgeText,
    required this.onAvatarTap,
    required this.onEdit,
    super.key,
  });

  final ProfileData profile;
  final String subscriptionBadgeText;
  final VoidCallback onAvatarTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    const topSpace = 12.0;
    final isDark = AppColors.isDark(context);
    final textColor = AppColors.textFor(context);

    return Container(
      color: AppColors.pageBackground(context),
      padding: EdgeInsets.fromLTRB(15, topSpace, 15, 27),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(
            imageUrl: profile.profileImageUrl,
            initials: profile.initials,
            onTap: onAvatarTap,
            onEdit: onEdit,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ProfessionChip(text: profile.profession),
              if (subscriptionBadgeText.trim().isNotEmpty)
                SubscriptionBadge(text: subscriptionBadgeText),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            profile.name,
            style: GoogleFonts.poppins(
              color: textColor,
              fontSize: 25,
              height: 1.28,
              letterSpacing: -0.45,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ProfileCompletionCard(
            completionPercentage: profile.completionPercentage,
            onTap: onEdit,
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              StatCard(
                value: profile.products,
                label: 'Projects',
                icon: Icons.view_in_ar_outlined,
                iconColor: isDark ? AppColors.darkText : AppPalette.text,
              ),
              const SizedBox(width: 12),
              StatCard(
                value: profile.rating,
                label: 'Ratings',
                icon: Icons.star_rounded,
                iconColor: AppPalette.star,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.imageUrl,
    required this.initials,
    required this.onTap,
    required this.onEdit,
    super.key,
  });

  final String imageUrl;
  final String initials;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final hasActiveStory = context.select(
      (FabricatorActiveStoryCubit cubit) => cubit.state.hasActiveStory,
    );
    return Semantics(
      label: 'Profile photo. Double tap to preview.',
      button: true,
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onTap,
                    customBorder: const CircleBorder(),
                    child: FabricatorActiveStoryAvatarRing(
                      active: hasActiveStory,
                      size: 132,
                      ringWidth: 4,
                      avatarBuilder: (avatarSize) =>
                          FabricatorProfileAvatarImage(
                            initials: initials,
                            imageUrl: imageUrl,
                            size: avatarSize,
                            backgroundColor: AppColors.softSurfaceFor(context),
                            textColor: AppColors.mutedFor(context),
                            placeholderIconColor: AppColors.mutedFor(context),
                          ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: AppColors.surfaceFor(context),
                shape: const CircleBorder(),
                elevation: 3,
                shadowColor: const Color(0x33000000),
                child: InkWell(
                  onTap: onEdit,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.edit_rounded,
                      size: 18,
                      color: isDark
                          ? AppColors.darkText
                          : AppPalette.strongText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfessionChip extends StatelessWidget {
  const ProfessionChip({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: AppColors.darkBorder) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.assignment_rounded,
            size: 14,
            color: AppPalette.greenLeft,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.poppins(
              color: AppColors.textFor(context),
              fontSize: 12.5,
              height: 1,
              letterSpacing: -0.15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class SubscriptionBadge extends StatelessWidget {
  const SubscriptionBadge({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.workspace_premium_rounded,
            size: 14,
            color: AppPalette.greenLeft,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.poppins(
              color: AppPalette.strongText,
              fontSize: 12.5,
              height: 1,
              letterSpacing: -0.15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconColor,
    super.key,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      width: 114,
      height: 64,
      padding: const EdgeInsets.fromLTRB(13, 10, 12, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppPalette.statCard,
        borderRadius: BorderRadius.circular(18),
        border: isDark ? Border.all(color: AppColors.darkBorder) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    color: AppColors.textFor(context),
                    fontSize: 19,
                    height: 1.1,
                    letterSpacing: -0.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: iconColor),
            ],
          ),
          const Spacer(),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: AppColors.mutedFor(context),
              fontSize: 10.5,
              height: 1.1,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileDetailsPanel extends StatelessWidget {
  const ProfileDetailsPanel({
    required this.profile,
    required this.onShare,
    required this.onLocationTap,
    required this.onPhoneTap,
    required this.onEmailTap,
    this.firstMetricLabel = 'Total Sales',
    this.secondMetricLabel = 'Views',
    this.darkCard = false,
    super.key,
  });

  final ProfileData profile;
  final VoidCallback onShare;
  final VoidCallback onLocationTap;
  final VoidCallback onPhoneTap;
  final VoidCallback onEmailTap;
  final String firstMetricLabel;
  final String secondMetricLabel;
  final bool darkCard;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: darkCard
            ? const Color(0xFF224D3D)
            : AppColors.surfaceFor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: isDark
            ? Border(top: BorderSide(color: const Color(0x335DB184)))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 17),
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 29),
            child: _ProfileMetricsRow(
              sales: profile.totalSales,
              views: profile.views,
              salesLabel: firstMetricLabel,
              viewsLabel: secondMetricLabel,
              onShare: onShare,
              darkCard: darkCard,
            ),
          ),
          const SizedBox(height: 23),
          Padding(
            padding: const EdgeInsets.only(left: 22, right: 12),
            child: Column(
              children: [
                ContactRow(
                  icon: Icons.location_on_outlined,
                  text: profile.location,
                  onTap: onLocationTap,
                  darkCard: darkCard,
                ),
                const SizedBox(height: 5),
                ContactRow(
                  icon: Icons.phone_outlined,
                  text: profile.phone,
                  onTap: onPhoneTap,
                  darkCard: darkCard,
                ),
                const SizedBox(height: 5),
                ContactRow(
                  icon: Icons.mail_outline_rounded,
                  text: profile.email,
                  onTap: onEmailTap,
                  darkCard: darkCard,
                ),
              ],
            ),
          ),
          const SizedBox(height: 31),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'About',
              style: GoogleFonts.poppins(
                color: darkCard ? Colors.white : AppColors.textFor(context),
                fontSize: 16,
                height: 1.5,
                letterSpacing: -0.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 13),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              profile.about,
              style: GoogleFonts.poppins(
                color: darkCard
                    ? const Color(0xFFD8E9DF)
                    : AppColors.textFor(context),
                fontSize: 14.5,
                height: 1.52,
                letterSpacing: -0.12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class ProfileReviewPanels extends StatefulWidget {
  const ProfileReviewPanels({
    required this.profile,
    required this.onCopyShareLink,
    required this.onPreviewPublicProfile,
    super.key,
  });

  final FabricatorProfile profile;
  final VoidCallback onCopyShareLink;
  final VoidCallback onPreviewPublicProfile;

  @override
  State<ProfileReviewPanels> createState() => _ProfileReviewPanelsState();
}

class _ProfileReviewPanelsState extends State<ProfileReviewPanels> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceFor(context),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      child: StreamBuilder<Result<FabricatorReviewBundle>>(
        stream: getIt<WatchFabricatorReviewBundleUseCase>()(
          fabricatorId: widget.profile.userId,
        ),
        builder: (context, snapshot) {
          final bundle = snapshot.data?.when(
            success: (value) => value,
            failure: (_) => null,
          );
          final homeownerStats =
              bundle?.homeownerStats ??
              FabricatorReviewStats(
                averageRating: widget.profile.homeownerReviewAverageRating,
                reviewCount: widget.profile.homeownerReviewCount,
              );
          final publicStats =
              bundle?.publicStats ??
              FabricatorReviewStats(
                averageRating: widget.profile.publicReviewAverageRating,
                reviewCount: widget.profile.publicReviewCount,
              );
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting &&
              snapshot.data == null;
          final hasError =
              snapshot.hasError ||
              snapshot.data is ResultFailure<FabricatorReviewBundle>;
          final isHomeownerTab = _selectedTab == 0;
          final selectedStats = isHomeownerTab ? homeownerStats : publicStats;
          final selectedReviews = isHomeownerTab
              ? bundle?.homeownerReviews ?? const <FabricatorReviewItem>[]
              : bundle?.publicReviews ?? const <FabricatorReviewItem>[];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reviews',
                      style: GoogleFonts.poppins(
                        color: AppColors.textFor(context),
                        fontSize: 19,
                        letterSpacing: -0.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _ReviewCountPill(
                    count: homeownerStats.reviewCount + publicStats.reviewCount,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Homeowner feedback and public profile reviews are kept separate.',
                style: GoogleFonts.poppins(
                  color: AppColors.mutedFor(context),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              _ReviewSourceTabs(
                selectedIndex: _selectedTab,
                homeownerCount: homeownerStats.reviewCount,
                publicCount: publicStats.reviewCount,
                onSelected: (index) => setState(() => _selectedTab = index),
              ),
              const SizedBox(height: 14),
              if (isLoading)
                const SizedBox(
                  height: 180,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppPalette.greenLeft,
                    ),
                  ),
                )
              else
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  child: _ReviewTabContent(
                    key: ValueKey<int>(_selectedTab),
                    title: isHomeownerTab
                        ? 'Verified Homeowner Reviews'
                        : 'Public Profile Reviews',
                    description: isHomeownerTab
                        ? 'Feedback connected to real homeowner project relationships.'
                        : 'Feedback submitted from your public share profile.',
                    stats: selectedStats,
                    reviews: selectedReviews,
                    verifiedSource: isHomeownerTab,
                    errorMessage: hasError
                        ? 'Latest reviews could not be refreshed. Showing available profile totals.'
                        : null,
                    footer: isHomeownerTab
                        ? null
                        : _PublicReviewActions(
                            availabilityMessage:
                                bundle?.publicReviewAvailabilityMessage ??
                                (widget.profile.publicReviewsEnabled
                                    ? 'Public reviews are enabled for this profile.'
                                    : 'Public reviews are currently disabled for this profile.'),
                            onCopyShareLink: widget.onCopyShareLink,
                            onPreviewPublicProfile:
                                widget.onPreviewPublicProfile,
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewSourceTabs extends StatelessWidget {
  const _ReviewSourceTabs({
    required this.selectedIndex,
    required this.homeownerCount,
    required this.publicCount,
    required this.onSelected,
  });

  final int selectedIndex;
  final int homeownerCount;
  final int publicCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softSurfaceFor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ReviewSourceTab(
              label: 'Homeowners',
              count: homeownerCount,
              selected: selectedIndex == 0,
              onTap: () => onSelected(0),
            ),
          ),
          Expanded(
            child: _ReviewSourceTab(
              label: 'Public',
              count: publicCount,
              selected: selectedIndex == 1,
              onTap: () => onSelected(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewSourceTab extends StatelessWidget {
  const _ReviewSourceTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: selected ? AppColors.surfaceFor(context) : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: selected
                ? Border.all(
                    color: AppPalette.greenLeft.withValues(alpha: 0.22),
                  )
                : null,
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: selected
                        ? (isDark ? AppColors.darkText : AppPalette.greenRight)
                        : AppColors.mutedFor(context),
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? AppPalette.greenLeft.withValues(alpha: 0.12)
                      : AppColors.borderFor(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  style: GoogleFonts.poppins(
                    color: selected
                        ? (isDark ? AppColors.darkText : AppPalette.greenRight)
                        : AppColors.mutedFor(context),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewTabContent extends StatelessWidget {
  const _ReviewTabContent({
    required this.title,
    required this.description,
    required this.stats,
    required this.reviews,
    required this.verifiedSource,
    this.errorMessage,
    this.footer,
    super.key,
  });

  final String title;
  final String description;
  final FabricatorReviewStats stats;
  final List<FabricatorReviewItem> reviews;
  final bool verifiedSource;
  final String? errorMessage;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurfaceFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              color: AppColors.textFor(context),
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.poppins(
              color: AppColors.mutedFor(context),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          _ReviewRatingOverview(stats: stats, reviews: reviews),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            _ReviewNotice(message: errorMessage!),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Review details',
                  style: GoogleFonts.poppins(
                    color: AppColors.textFor(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                stats.countLabel,
                style: GoogleFonts.poppins(
                  color: AppColors.mutedFor(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            const _EmptyReviews()
          else
            for (final review in reviews) ...[
              _ProfileReviewTile(
                review: review,
                verifiedSource: verifiedSource,
              ),
              if (review != reviews.last) const SizedBox(height: 10),
            ],
          if (footer != null) ...[const SizedBox(height: 16), footer!],
        ],
      ),
    );
  }
}

class _ReviewRatingOverview extends StatelessWidget {
  const _ReviewRatingOverview({required this.stats, required this.reviews});

  final FabricatorReviewStats stats;
  final List<FabricatorReviewItem> reviews;

  @override
  Widget build(BuildContext context) {
    final distribution = List<int>.generate(5, (index) {
      final rating = 5 - index;
      return reviews.where((item) => item.rating.round() == rating).length;
    });
    final highestCount = distribution.fold<int>(0, math.max);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 82,
          child: Column(
            children: [
              Text(
                stats.hasReviews ? stats.averageRating.toStringAsFixed(1) : '—',
                style: GoogleFonts.poppins(
                  color: AppColors.textFor(context),
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 7),
              _ReviewStars(rating: stats.averageRating, size: 14),
              const SizedBox(height: 4),
              Text(
                stats.countLabel,
                style: GoogleFonts.poppins(
                  color: AppColors.mutedFor(context),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: List<Widget>.generate(5, (index) {
              final rating = 5 - index;
              final count = distribution[index];
              final progress = highestCount == 0 ? 0.0 : count / highestCount;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 12,
                      child: Text(
                        '$rating',
                        style: GoogleFonts.poppins(
                          color: AppColors.mutedFor(context),
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          value: progress,
                          backgroundColor: AppColors.borderFor(context),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFFFFB800),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _ProfileReviewTile extends StatelessWidget {
  const _ProfileReviewTile({
    required this.review,
    required this.verifiedSource,
  });

  final FabricatorReviewItem review;
  final bool verifiedSource;

  @override
  Widget build(BuildContext context) {
    final detailParts = <String>[
      if (review.projectTitle.trim().isNotEmpty) review.projectTitle.trim(),
      if (review.city.trim().isNotEmpty) review.city.trim(),
      if (review.submittedAt != null) _reviewDateLabel(review.submittedAt!),
    ];
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ReviewerAvatar(name: review.displayReviewerName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            review.displayReviewerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: AppColors.textFor(context),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (verifiedSource || review.verified) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            color: AppPalette.greenLeft,
                            size: 15,
                          ),
                        ],
                      ],
                    ),
                    if (detailParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detailParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: AppColors.mutedFor(context),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ReviewStars(rating: review.rating, size: 16),
          const SizedBox(height: 7),
          Text(
            review.displayReviewText,
            style: GoogleFonts.poppins(
              color: AppColors.textFor(context),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewStars extends StatelessWidget {
  const _ReviewStars({required this.rating, required this.size});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (index) {
        final position = index + 1;
        final icon = rating >= position
            ? Icons.star_rounded
            : rating >= position - 0.5
            ? Icons.star_half_rounded
            : Icons.star_border_rounded;
        return Icon(icon, size: size, color: const Color(0xFFFFB800));
      }),
    );
  }
}

class _ReviewerAvatar extends StatelessWidget {
  const _ReviewerAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'A' : name.trim()[0].toUpperCase();
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.isDark(context)
            ? AppPalette.greenLeft.withValues(alpha: 0.22)
            : const Color(0xFFE4F2EB),
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: GoogleFonts.poppins(
          color: AppPalette.greenRight,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReviewCountPill extends StatelessWidget {
  const _ReviewCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.isDark(context)
            ? AppPalette.greenLeft.withValues(alpha: 0.22)
            : const Color(0xFFE4F2EB),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        '$count total',
        style: GoogleFonts.poppins(
          color: AppPalette.greenRight,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.reviews_outlined,
            color: AppPalette.greenLeft,
            size: 27,
          ),
          const SizedBox(height: 8),
          Text(
            'No reviews published yet',
            style: GoogleFonts.poppins(
              color: AppColors.textFor(context),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewNotice extends StatelessWidget {
  const _ReviewNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.isDark(context)
            ? const Color(0xFF3B3421)
            : const Color(0xFFFFF7DF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFB7791F),
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                color: AppColors.isDark(context)
                    ? const Color(0xFFFFD77A)
                    : const Color(0xFF805B18),
                fontSize: 10.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicReviewActions extends StatelessWidget {
  const _PublicReviewActions({
    required this.availabilityMessage,
    required this.onCopyShareLink,
    required this.onPreviewPublicProfile,
  });

  final String availabilityMessage;
  final VoidCallback onCopyShareLink;
  final VoidCallback onPreviewPublicProfile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          availabilityMessage,
          style: GoogleFonts.poppins(
            color: AppPalette.muted,
            fontSize: 11,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onCopyShareLink,
                icon: const Icon(Icons.link_rounded, size: 17),
                label: const Text('Copy Link'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: FilledButton.icon(
                onPressed: onPreviewPublicProfile,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.greenLeft,
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('View Page'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _reviewDateLabel(DateTime value) {
  final now = DateTime.now();
  final date = value.toLocal();
  final difference = now.difference(date);
  if (difference.inDays == 0) return 'Today';
  if (difference.inDays == 1) return 'Yesterday';
  if (difference.inDays < 7) return '${difference.inDays} days ago';
  if (difference.inDays < 30) return '${difference.inDays ~/ 7} weeks ago';
  if (difference.inDays < 365) return '${difference.inDays ~/ 30} months ago';
  return '${difference.inDays ~/ 365} years ago';
}

class _ProfileMetricsRow extends StatelessWidget {
  const _ProfileMetricsRow({
    required this.sales,
    required this.views,
    required this.salesLabel,
    required this.viewsLabel,
    required this.onShare,
    this.darkCard = false,
  });

  final String sales;
  final String views;
  final String salesLabel;
  final String viewsLabel;
  final VoidCallback onShare;
  final bool darkCard;

  @override
  Widget build(BuildContext context) {
    const minimumRowWidth = 303.0;

    Widget row() {
      return Row(
        children: [
          CompactMetric(
            icon: Icons.trending_up_rounded,
            value: sales,
            label: salesLabel,
            darkCard: darkCard,
          ),
          const SizedBox(width: 9),
          CompactMetric(
            icon: Icons.visibility_outlined,
            value: views,
            label: viewsLabel,
            darkCard: darkCard,
          ),
          const Spacer(),
          ShareProfileButton(onPressed: onShare, darkCard: darkCard),
        ],
      );
    }

    return SizedBox(
      height: 38,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= minimumRowWidth) {
            return row();
          }

          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(width: minimumRowWidth, height: 38, child: row()),
          );
        },
      ),
    );
  }
}

class CompactMetric extends StatelessWidget {
  const CompactMetric({
    required this.icon,
    required this.value,
    required this.label,
    this.darkCard = false,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool darkCard;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return SizedBox(
      width: 96,
      height: 38,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: darkCard
                  ? const Color(0x335DB184)
                  : isDark
                  ? AppColors.darkSurfaceElevated
                  : AppPalette.softTile,
              borderRadius: BorderRadius.circular(8),
              border: darkCard
                  ? Border.all(color: const Color(0x335DB184))
                  : isDark
                  ? Border.all(color: AppColors.darkBorder)
                  : null,
            ),
            child: Icon(
              icon,
              size: 20,
              color: darkCard
                  ? const Color(0xFF9FD5B7)
                  : AppColors.textFor(context),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    color: darkCard ? Colors.white : AppColors.textFor(context),
                    fontSize: 13,
                    height: 1.15,
                    letterSpacing: -0.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    color: darkCard
                        ? const Color(0xFFD8E9DF)
                        : AppColors.mutedFor(context),
                    fontSize: 8.2,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShareProfileButton extends StatelessWidget {
  const ShareProfileButton({
    required this.onPressed,
    this.darkCard = false,
    super.key,
  });

  final VoidCallback onPressed;
  final bool darkCard;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Semantics(
      button: true,
      label: 'Share profile',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 102,
          height: 28,
          decoration: BoxDecoration(
            color: darkCard
                ? const Color(0x335DB184)
                : isDark
                ? AppPalette.greenLeft.withValues(alpha: 0.22)
                : AppPalette.shareMint,
            borderRadius: BorderRadius.circular(16),
            border: darkCard
                ? Border.all(color: const Color(0x665DB184))
                : isDark
                ? Border.all(
                    color: AppPalette.greenLeft.withValues(alpha: 0.32),
                  )
                : null,
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppPalette.greenGradient,
                  ),
                  child: const Icon(
                    Icons.open_in_new_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'Share Profile',
                  style: GoogleFonts.poppins(
                    color: darkCard
                        ? Colors.white
                        : isDark
                        ? AppColors.darkText
                        : AppPalette.text,
                    fontSize: 8.5,
                    height: 1,
                    letterSpacing: -0.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ContactRow extends StatelessWidget {
  const ContactRow({
    required this.icon,
    required this.text,
    required this.onTap,
    this.darkCard = false,
    super.key,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final bool darkCard;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 28,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: Icon(
                  icon,
                  size: 20,
                  color: darkCard
                      ? const Color(0xFF9FD5B7)
                      : isDark
                      ? AppColors.darkMutedText
                      : AppPalette.contactIcon,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: darkCard ? Colors.white : AppColors.textFor(context),
                    fontSize: 14.5,
                    height: 1.25,
                    letterSpacing: -0.15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PastProjectsPanel extends StatelessWidget {
  const PastProjectsPanel({
    required this.projects,
    required this.loading,
    required this.onViewAll,
    required this.onViewProject,
    super.key,
  });

  final List<FabricatorPastProject> projects;
  final bool loading;
  final VoidCallback? onViewAll;
  final ValueChanged<FabricatorPastProject> onViewProject;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isDark = AppColors.isDark(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppPalette.recentSection,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: isDark
            ? const Border(top: BorderSide(color: AppColors.darkBorder))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        24,
        12,
        math.max(24.0, bottomInset + 14.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Past Projects',
                  style: GoogleFonts.poppins(
                    color: AppColors.textFor(context),
                    fontSize: 18,
                    height: 1.4,
                    letterSpacing: -0.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (onViewAll != null)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onViewAll,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 1,
                        vertical: 3,
                      ),
                      child: Text(
                        'View All',
                        style: GoogleFonts.poppins(
                          color: AppColors.mutedFor(context),
                          fontSize: 13.5,
                          height: 1.3,
                          letterSpacing: -0.2,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 13),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(color: AppPalette.greenLeft),
              ),
            )
          else if (projects.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No past projects added yet.',
                style: GoogleFonts.poppins(
                  color: AppColors.mutedFor(context),
                  fontSize: 13,
                ),
              ),
            )
          else
            for (var index = 0; index < projects.length; index++) ...[
              PastProjectCard(
                project: projects[index],
                onView: () => onViewProject(projects[index]),
              ),
              if (index != projects.length - 1) const SizedBox(height: 13),
            ],
        ],
      ),
    );
  }
}

class PastProjectCard extends StatelessWidget {
  const PastProjectCard({
    required this.project,
    required this.onView,
    super.key,
  });

  final FabricatorPastProject project;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final title = _displayProjectValue(project.title);
    final price = _displayProjectValue(project.priceLabel);
    final completedOn = _displayProjectValue(project.completedOn);
    final summary = _displayProjectValue(project.summary);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.borderFor(context), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppPalette.softTile,
              borderRadius: BorderRadius.circular(12),
            ),
            child: PastProjectCoverImage(
              uri: project.coverImageUri,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 124,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: AppColors.textFor(context),
                            fontSize: 13.6,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        price,
                        style: GoogleFonts.poppins(
                          color: AppColors.textFor(context),
                          fontSize: 12.5,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    completedOn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: AppColors.mutedFor(context),
                      fontSize: 10,
                      height: 1.2,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: AppColors.textFor(context),
                        fontSize: 11.8,
                        height: 1.3,
                        letterSpacing: -0.12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${project.imageCount} images',
                          style: GoogleFonts.poppins(
                            color: AppColors.mutedFor(context),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      ViewProductButton(onPressed: onView, label: 'View'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _displayProjectValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '-----' : trimmed;
  }
}

class ViewProductButton extends StatelessWidget {
  const ViewProductButton({
    required this.onPressed,
    this.label = 'View',
    super.key,
  });

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'View past project',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 80,
          height: 29,
          decoration: BoxDecoration(
            gradient: AppPalette.greenGradient,
            borderRadius: BorderRadius.circular(8),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.visibility_outlined,
                  size: 15,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1,
                    letterSpacing: -0.15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileData {
  const ProfileData({
    required this.name,
    required this.profession,
    required this.products,
    required this.rating,
    required this.totalSales,
    required this.views,
    required this.location,
    required this.phone,
    required this.email,
    required this.about,
    required this.profileImageUrl,
    this.completionPercentage = 100,
  });

  final String name;
  final String profession;
  final String products;
  final String rating;
  final String totalSales;
  final String views;
  final String location;
  final String phone;
  final String email;
  final String about;
  final String profileImageUrl;
  final int completionPercentage;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    var value = '';
    if (parts.isNotEmpty) {
      value += parts.first[0].toUpperCase();
    }
    if (parts.length > 1) {
      value += parts.last[0].toUpperCase();
    }
    return value.isEmpty ? 'U' : value;
  }
}

class ProfileCompletionCard extends StatelessWidget {
  const ProfileCompletionCard({
    required this.completionPercentage,
    required this.onTap,
    super.key,
  });

  final int completionPercentage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = (completionPercentage.clamp(0, 100)) / 100;
    final isDark = AppColors.isDark(context);
    final helperText = completionPercentage >= 100
        ? 'Your profile is complete.'
        : 'Complete verification, add past projects, and get subscribed.';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceFor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Profile completion',
                    style: GoogleFonts.poppins(
                      color: AppColors.textFor(context),
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$completionPercentage%',
                    style: GoogleFonts.poppins(
                      color: AppPalette.greenLeft,
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: isDark
                      ? AppColors.darkSurfaceElevated
                      : const Color(0xFFE3ECE7),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppPalette.greenLeft,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                helperText,
                style: GoogleFonts.poppins(
                  color: AppColors.mutedFor(context),
                  fontSize: 11.5,
                  height: 1.35,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductItem {
  const ProductItem({
    required this.id,
    required this.date,
    required this.description,
    required this.price,
  });

  final String id;
  final String date;
  final String description;
  final String price;
}

class AppPalette {
  const AppPalette._();

  static const headerBackground = Color(0xFFECF3F8);
  static const white = Color(0xFFFFFFFF);
  static const statCard = Color(0xFFFBFDFE);
  static const softTile = Color(0xFFF2F3F4);
  static const shareMint = Color(0xFFDCFCE7);
  static const recentSection = Color(0xFFF0F5F3);
  static const cardBorder = Color(0xFFE5E7EB);

  static const strongText = Color(0xFF11151D);
  static const bodyText = Color(0xFF364153);
  static const text = Color(0xFF4A5565);
  static const muted = Color(0xFF7A8391);
  static const contactIcon = Color(0xFF7E899A);

  static const star = Color(0xFFF4BD01);
  static const greenLeft = Color(0xFF4B8E6F);
  static const greenRight = Color(0xFF3B7259);

  static const greenGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [greenLeft, greenRight],
  );
}

import 'dart:math' as math;

import 'package:app/core/di/injector.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/profile/application/usecases/watch_fabricator_review_bundle_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:app/features/profile/presentation/widgets/fabricator_profile_photo_widgets.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

class FabricatorMyProfilePage extends StatelessWidget {
  const FabricatorMyProfilePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppPalette.greenLeft,
        brightness: Brightness.light,
        surface: AppPalette.white,
      ),
    );

    return Theme(
      data: baseTheme.copyWith(
        scaffoldBackgroundColor: AppPalette.headerBackground,
        textTheme: GoogleFonts.poppinsTextTheme(baseTheme.textTheme).apply(
          bodyColor: AppPalette.text,
          displayColor: AppPalette.strongText,
        ),
        splashColor: AppPalette.greenLeft.withValues(alpha: 0.10),
        highlightColor: Colors.transparent,
      ),
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppPalette.headerBackground,
        statusBarForegroundColor: Colors.black,
        builder: (context, data) {
          return ProfilePage(data: data);
        },
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({required this.data, super.key});

  final ResponsivePageData data;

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
  }) {
    if (remoteProfile == null) {
      return _emptyProfile;
    }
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
      completionPercentage: remoteProfile.profileCompletionPercentage,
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
        .map((part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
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
            final profile = _profileDataFromRemote(
              state.profile,
              pastProjectsCount: projectsState.loading
                  ? null
                  : projectsState.projects.length,
            );
            final projects = projectsState.projects
                .take(3)
                .toList(growable: false);
            return Scaffold(
              body: LayoutBuilder(
                builder: (context, constraints) {
                  // The reference screen maps closely to a 375 logical-pixel design.
                  // A 430 px cap keeps the same mobile composition on tablets/web.
                  final pageWidth = math.min(constraints.maxWidth, 430.0);

                  return ColoredBox(
                    color: AppPalette.headerBackground,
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
                                    child: FabricatorBackTitleHeaderRow(
                                      data: widget.data,
                                      title: 'My Profile',
                                      onBack: () {
                                        if (context.canPop()) {
                                          context.pop();
                                          return;
                                        }
                                        context.goNamed(
                                          AppRouter.fabricatorInterface,
                                        );
                                      },
                                    ),
                                  ),
                                  ProfileHeader(
                                    profile: profile,
                                    subscriptionBadgeText:
                                        _subscriptionBadgeTextFromViewData(
                                          subscriptionState.viewData,
                                        ),
                                    onAvatarTap: () {
                                      showFabricatorProfilePhotoViewer(
                                        context,
                                        title: 'Profile Photo',
                                        initials: profile.initials,
                                        imageUrl: profile.profileImageUrl,
                                        primaryActionLabel: 'Edit Profile',
                                        onPrimaryAction: () {
                                          context.pushNamed(
                                            AppRouter.fabricatorEditProfile,
                                          );
                                        },
                                      );
                                    },
                                    onEdit: () {
                                      context.pushNamed(
                                        AppRouter.fabricatorEditProfile,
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
                                    onViewAll: () {
                                      context.pushNamed(
                                        AppRouter.fabricatorPastProjects,
                                      );
                                    },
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

    return Container(
      color: AppPalette.headerBackground,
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
              color: AppPalette.strongText,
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
                iconColor: AppPalette.text,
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
                    child: FabricatorProfileAvatarImage(
                      initials: initials,
                      imageUrl: imageUrl,
                      size: 132,
                      backgroundColor: AppPalette.softTile,
                      textColor: AppPalette.muted,
                      placeholderIconColor: AppPalette.muted,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: AppPalette.white,
                shape: const CircleBorder(),
                elevation: 3,
                shadowColor: const Color(0x33000000),
                child: InkWell(
                  onTap: onEdit,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.edit_rounded,
                      size: 18,
                      color: AppPalette.strongText,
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
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppPalette.white,
        borderRadius: BorderRadius.circular(16),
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
    return Container(
      width: 114,
      height: 64,
      padding: const EdgeInsets.fromLTRB(13, 10, 12, 8),
      decoration: BoxDecoration(
        color: AppPalette.statCard,
        borderRadius: BorderRadius.circular(18),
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
                    color: AppPalette.strongText,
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
              color: AppPalette.muted,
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
    super.key,
  });

  final ProfileData profile;
  final VoidCallback onShare;
  final VoidCallback onLocationTap;
  final VoidCallback onPhoneTap;
  final VoidCallback onEmailTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
              onShare: onShare,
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
                ),
                const SizedBox(height: 5),
                ContactRow(
                  icon: Icons.phone_outlined,
                  text: profile.phone,
                  onTap: onPhoneTap,
                ),
                const SizedBox(height: 5),
                ContactRow(
                  icon: Icons.mail_outline_rounded,
                  text: profile.email,
                  onTap: onEmailTap,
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
                color: AppPalette.text,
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
                color: AppPalette.bodyText,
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

class ProfileReviewPanels extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Container(
      color: AppPalette.white,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: StreamBuilder<Result<FabricatorReviewBundle>>(
        stream: getIt<WatchFabricatorReviewBundleUseCase>()(
          fabricatorId: profile.userId,
        ),
        builder: (context, snapshot) {
          final bundle = snapshot.data?.when(
            success: (value) => value,
            failure: (_) => null,
          );
          final homeownerStats = bundle?.homeownerStats ??
              FabricatorReviewStats(
                averageRating: profile.homeownerReviewAverageRating,
                reviewCount: profile.homeownerReviewCount,
              );
          final publicStats = bundle?.publicStats ??
              FabricatorReviewStats(
                averageRating: profile.publicReviewAverageRating,
                reviewCount: profile.publicReviewCount,
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ReviewPreviewCard(
                title: 'Homeowner Reviews',
                subtitle: 'Verified reviews from real homeowner projects.',
                stats: homeownerStats,
                reviews:
                    bundle?.homeownerReviews ?? const <FabricatorReviewItem>[],
                accentColor: AppPalette.greenLeft,
              ),
              const SizedBox(height: 12),
              _ReviewPreviewCard(
                title: 'Public Reviews',
                subtitle:
                    'Open public feedback shown separately from homeowner reviews.',
                stats: publicStats,
                reviews: bundle?.publicReviews ?? const <FabricatorReviewItem>[],
                accentColor: const Color(0xFF0F766E),
                footer: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      bundle?.publicReviewAvailabilityMessage ??
                          (profile.publicReviewsEnabled
                              ? 'Public reviews are enabled for this profile.'
                              : 'Public reviews are currently disabled for this profile.'),
                      style: GoogleFonts.poppins(
                        color: AppPalette.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onCopyShareLink,
                            child: const Text('Copy Share Link'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: onPreviewPublicProfile,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppPalette.greenLeft,
                            ),
                            child: const Text('Preview Page'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewPreviewCard extends StatelessWidget {
  const _ReviewPreviewCard({
    required this.title,
    required this.subtitle,
    required this.stats,
    required this.reviews,
    required this.accentColor,
    this.footer,
  });

  final String title;
  final String subtitle;
  final FabricatorReviewStats stats;
  final List<FabricatorReviewItem> reviews;
  final Color accentColor;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final previewItems = reviews.take(2).toList(growable: false);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              color: AppPalette.strongText,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.poppins(
              color: AppPalette.muted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${stats.averageLabel} · ${stats.countLabel}',
            style: GoogleFonts.poppins(
              color: accentColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (previewItems.isEmpty)
            Text(
              'No reviews published yet.',
              style: GoogleFonts.poppins(
                color: AppPalette.muted,
                fontSize: 12,
              ),
            )
          else
            for (final review in previewItems) ...[
              Text(
                review.displayReviewerName,
                style: GoogleFonts.poppins(
                  color: AppPalette.strongText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                review.displayReviewText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: AppPalette.text,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              if (review != previewItems.last) const SizedBox(height: 10),
            ],
          if (footer != null) ...[
            const SizedBox(height: 14),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _ProfileMetricsRow extends StatelessWidget {
  const _ProfileMetricsRow({
    required this.sales,
    required this.views,
    required this.onShare,
  });

  final String sales;
  final String views;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    const minimumRowWidth = 303.0;

    Widget row() {
      return Row(
        children: [
          CompactMetric(
            icon: Icons.trending_up_rounded,
            value: sales,
            label: 'Total Sales',
          ),
          const SizedBox(width: 9),
          CompactMetric(
            icon: Icons.visibility_outlined,
            value: views,
            label: 'Views',
          ),
          const Spacer(),
          ShareProfileButton(onPressed: onShare),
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
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 38,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppPalette.softTile,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: AppPalette.text),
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
                    color: AppPalette.text,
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
                    color: AppPalette.muted,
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
  const ShareProfileButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Share profile',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 102,
          height: 28,
          decoration: BoxDecoration(
            color: AppPalette.shareMint,
            borderRadius: BorderRadius.circular(16),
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
                    color: AppPalette.text,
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
    super.key,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                child: Icon(icon, size: 20, color: AppPalette.contactIcon),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: AppPalette.text,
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
  final VoidCallback onViewAll;
  final ValueChanged<FabricatorPastProject> onViewProject;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppPalette.recentSection,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: AppPalette.strongText,
                    fontSize: 18,
                    height: 1.4,
                    letterSpacing: -0.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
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
                        color: AppPalette.muted,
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
                  color: AppPalette.muted,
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
    final title = _displayProjectValue(project.title);
    final price = _displayProjectValue(project.priceLabel);
    final completedOn = _displayProjectValue(project.completedOn);
    final summary = _displayProjectValue(project.summary);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: AppPalette.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.cardBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppPalette.softTile,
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
                            color: AppPalette.text,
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
                          color: AppPalette.text,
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
                      color: AppPalette.muted,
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
                        color: AppPalette.bodyText,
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
                            color: AppPalette.muted,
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
    final helperText = completionPercentage >= 100
        ? 'Your profile is complete.'
        : 'Complete the missing details from Edit Profile.';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppPalette.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Profile completion',
                    style: GoogleFonts.poppins(
                      color: AppPalette.strongText,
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
                  backgroundColor: const Color(0xFFE3ECE7),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppPalette.greenLeft,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                helperText,
                style: GoogleFonts.poppins(
                  color: AppPalette.text,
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

import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/fabricator_public_past_project.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorProfilePage extends StatelessWidget {
  const FabricatorProfilePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static final HomeownerProfileRepository _repository =
      HomeownerProfileRepository();

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final vendorId = RouteArgs.string(args, 'vendorId') ?? '';
    final fallbackName = RouteArgs.string(args, 'vendorName') ?? 'Fabricator';
    final fallbackCompany = RouteArgs.string(args, 'companyName') ?? '';
    final fallbackAvatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';
    final fallbackBidProjectId = RouteArgs.string(args, 'bidProjectId') ?? '';
    final fabricatorProfileStream = _repository.watchFabricatorProfile(
      vendorId: vendorId,
      fallbackName: fallbackName,
      fallbackCompany: fallbackCompany,
      fallbackAvatarUrl: fallbackAvatarUrl,
      fallbackBidProjectId: fallbackBidProjectId,
    );
    final publicPastProjectsStream = _repository.watchFabricatorPastProjects(
      vendorId,
    );

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : const Color(0xFFF4F7FB),
      statusBarForegroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final contentWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.9,
          tabletWidthFactor: 0.68,
          minWidth: 320.0,
          maxWidth: 620.0,
        );
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalInset,
            data.sy(59),
            horizontalInset,
            data.sy(28) + data.bottomOffset,
          ),
          child: Column(
            children: [
              HomeOwnerBackTitleHeaderRow(
                data: data,
                title: 'Fabricator Profile',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              SizedBox(height: data.sy(20)),
              if (vendorId.isEmpty)
                _surfaceCard(
                  context,
                  data,
                  child: Text(
                    'This fabricator profile is unavailable right now.',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6A7282),
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                    ),
                  ),
                )
              else
                StreamBuilder<FabricatorProfileData?>(
                  stream: fabricatorProfileStream,
                  builder: (context, snap) {
                    final profile = snap.data;
                    final name = _firstNonEmpty([
                      profile?.name,
                      fallbackName,
                      'Fabricator',
                    ]);
                    final company = _firstNonEmpty([
                      profile?.company,
                      fallbackCompany,
                    ]);
                    final role = _firstNonEmpty([
                      profile?.role,
                      'Architect & Designer',
                    ]);
                    final city = _firstNonEmpty([profile?.city]);
                    final phone = _firstNonEmpty([profile?.phone]);
                    final email = _firstNonEmpty([profile?.email]);
                    final about = _firstNonEmpty([profile?.about]).trim();
                    final avatarUrl = _firstNonEmpty([
                      profile?.avatarUrl,
                      fallbackAvatarUrl,
                    ]);
                    final fabricatorReplyEnabled =
                        profile?.fabricatorReplyEnabled ?? false;
                    final subscriptionStatus =
                        profile?.subscriptionPublicStatus.trim() ?? '';
                    final ratingValue = profile?.ratingValue ?? 0;
                    return StreamBuilder<List<FabricatorPublicPastProject>>(
                      stream: publicPastProjectsStream,
                      builder: (context, projectsSnapshot) {
                        final publishedProjects =
                            projectsSnapshot.data ??
                            const <FabricatorPublicPastProject>[];
                        HomeownerLogger.debug(
                          'profile_fabricator_page_render',
                          <String, Object?>{
                            'feature': 'profile',
                            'route': '/role/home-owner/fabricators/profile',
                            'operation': 'HomeOwnerFabricatorProfilePage.build',
                            'uid': vendorId,
                            'profileLoaded': profile != null,
                            'projectsHasData': projectsSnapshot.hasData,
                            'projectsCount': publishedProjects.length,
                            'projectsHasError': projectsSnapshot.hasError,
                            'resolvedName': name,
                            'resolvedCompany': company,
                            'resolvedRole': role,
                            'resolvedAvatarPresent': avatarUrl
                                .trim()
                                .isNotEmpty,
                          },
                        );
                        final productsValue = projectsSnapshot.hasData
                            ? publishedProjects.length
                            : (profile?.productsValue ?? 0);

                        return Column(
                          children: [
                            _heroCard(
                              context,
                              data,
                              name: name,
                              company: company,
                              role: role,
                              avatarUrl: avatarUrl,
                              productsValue: productsValue,
                              ratingValue: ratingValue,
                              city: city,
                              phone: phone,
                              email: email,
                              about: about,
                              vendorId: vendorId,
                              fallbackName: name,
                              fallbackCompany: company,
                              fallbackAvatarUrl: avatarUrl,
                              fallbackBidProjectId: fallbackBidProjectId,
                              publishedProjects: publishedProjects,
                              fabricatorReplyEnabled: fabricatorReplyEnabled,
                              subscriptionStatus: subscriptionStatus,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _heroCard(
    BuildContext context,
    ResponsivePageData data, {
    required String name,
    required String company,
    required String role,
    required String avatarUrl,
    required int productsValue,
    required double ratingValue,
    required String city,
    required String phone,
    required String email,
    required String about,
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
    required String fallbackBidProjectId,
    required List<FabricatorPublicPastProject> publishedProjects,
    required bool fabricatorReplyEnabled,
    required String subscriptionStatus,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final companyText = company.trim();
    final aboutText = about.trim();
    final productsText = productsValue > 0 ? '$productsValue' : '-----';
    final ratingText = ratingValue > 0
        ? ratingValue.toStringAsFixed(1)
        : '-----';
    final cityText = _displayLocation(city);
    final phoneText = phone.trim().isNotEmpty ? phone.trim() : '-----';
    final emailText = email.trim().isNotEmpty ? email.trim() : '-----';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(16),
        data.sx(16),
        data.sy(18),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : const Color(0xFFEAF3F9),
        borderRadius: BorderRadius.circular(data.sr(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatarCircle(data, avatarUrl, name, size: data.sr(86)),
          SizedBox(height: data.sy(8)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(10),
              vertical: data.sy(4),
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.circular(data.sr(999)),
            ),
            child: Text(
              role,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF4A5565),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            name,
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontSize: data.sp(28).clamp(22.0, 28.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (companyText.isNotEmpty) ...[
            SizedBox(height: data.sy(6)),
            Text(
              companyText,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF4A5565),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          SizedBox(height: data.sy(14)),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  context,
                  data,
                  value: productsText,
                  label: 'Projects',
                  trailing: Icons.widgets_outlined,
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: _statCard(
                  context,
                  data,
                  value: ratingText,
                  label: 'Ratings',
                  trailing: Icons.star_rounded,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(14)),
          _surfaceCard(
            context,
            data,
            padding: EdgeInsets.all(data.sx(12)),
            child: Column(
              children: [
                _detailRow(
                  context,
                  data,
                  icon: Icons.location_on_outlined,
                  text: cityText,
                ),
                _detailRow(
                  context,
                  data,
                  icon: Icons.phone_outlined,
                  text: phoneText,
                ),
                _detailRow(
                  context,
                  data,
                  icon: Icons.mail_outline,
                  text: emailText,
                  removeBottomPadding: true,
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(18)),
          Text(
            'About',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            aboutText.isNotEmpty ? aboutText : '-----',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF364153),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              height: 1.5,
            ),
          ),
          SizedBox(height: data.sy(18)),
          _messageActionCard(
            context,
            data,
            vendorId: vendorId,
            vendorName: fallbackName,
            companyName: fallbackCompany,
            avatarUrl: fallbackAvatarUrl,
            fabricatorReplyEnabled: fabricatorReplyEnabled,
            subscriptionStatus: subscriptionStatus,
          ),
          if (publishedProjects.isNotEmpty) ...[
            SizedBox(height: data.sy(20)),
            Text(
              'Past Projects',
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF101828),
                fontSize: data.sp(18).clamp(16.0, 18.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(12)),
            ...publishedProjects.map(
              (project) => Padding(
                padding: EdgeInsets.only(bottom: data.sy(12)),
                child: _pastProjectCard(
                  context,
                  data,
                  project,
                  vendorId: vendorId,
                  vendorName: fallbackName,
                  companyName: fallbackCompany,
                  avatarUrl: fallbackAvatarUrl,
                  bidProjectId: fallbackBidProjectId,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _messageActionCard(
    BuildContext context,
    ResponsivePageData data, {
    required String vendorId,
    required String vendorName,
    required String companyName,
    required String avatarUrl,
    required bool fabricatorReplyEnabled,
    required String subscriptionStatus,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusNote = fabricatorReplyEnabled
        ? 'Replies are currently available.'
        : subscriptionStatus == 'needs_admin_review'
        ? 'This fabricator needs an admin subscription review before replies can unlock.'
        : 'You can still send the first message. Replies may stay locked until the fabricator activates their subscription.';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(14)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(data.sr(18)),
        border: Border.all(
          color: fabricatorReplyEnabled
              ? const Color(0xFFBFDCCA)
              : const Color(0xFFF6C453),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact this fabricator',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontSize: data.sp(15).clamp(14.0, 15.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            statusNote,
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF5C6677),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              height: 1.4,
            ),
          ),
          SizedBox(height: data.sy(12)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: vendorId.trim().isEmpty
                  ? null
                  : () {
                      AppRouter.push(
                        context,
                        AppRouter.homeOwnerFabricatorPublicChat,
                        arguments: <String, dynamic>{
                          'vendorId': vendorId,
                          'vendorName': vendorName,
                          'companyName': companyName,
                          'avatarUrl': avatarUrl,
                          'source': 'public_profile',
                        },
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGrStart,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: data.sy(12)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(data.sr(14)),
                ),
              ),
              child: Text(
                'Message Fabricator',
                style: TextStyle(
                  fontSize: data.sp(13).clamp(12.0, 13.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(
    BuildContext context,
    ResponsivePageData data, {
    required String value,
    required String label,
    required IconData trailing,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(data.sx(14)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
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
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF101828),
                    fontSize: data.sp(20).clamp(18.0, 20.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                trailing,
                color: trailing == Icons.star_rounded
                    ? const Color(0xFFF4B400)
                    : const Color(0xFF98A2B3),
                size: data.sr(16),
              ),
            ],
          ),
          SizedBox(height: data.sy(4)),
          Text(
            label,
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _surfaceCard(
    BuildContext context,
    ResponsivePageData data, {
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(data.sx(16)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
      ),
      child: child,
    );
  }

  Widget _pastProjectCard(
    BuildContext context,
    ResponsivePageData data,
    FabricatorPublicPastProject project, {
    required String vendorId,
    required String vendorName,
    required String companyName,
    required String avatarUrl,
    required String bidProjectId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryText = project.summary.trim().isNotEmpty
        ? project.summary.trim()
        : project.description.trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(data.sr(18)),
        onTap: () {
          AppRouter.push(
            context,
            AppRouter.homeOwnerFabricatorPastProjectDetails,
            arguments: <String, dynamic>{
              'vendorId': vendorId,
              'vendorName': vendorName,
              'companyName': companyName,
              'avatarUrl': avatarUrl,
              'bidProjectId': bidProjectId,
              'projectId': project.id,
              'title': project.title,
              'summary': project.summary,
              'description': project.description,
              'locationLabel': project.locationLabel,
              'startedOn': project.startedOn,
              'completedOn': project.completedOn,
              'priceLabel': project.priceLabel,
              'imageUris': project.imageUris,
              'tags': project.tags,
            },
          );
        },
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(data.sx(12)),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(data.sr(14)),
                child: SizedBox(
                  width: data.sx(104).clamp(96.0, 110.0),
                  height: data.sy(94).clamp(88.0, 100.0),
                  child: project.coverImageUri.trim().isNotEmpty
                      ? FirestoreImage(
                          uri: project.coverImageUri,
                          fit: BoxFit.cover,
                        )
                      : Image.asset(
                          'assets/images/placeholder_image.png',
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : const Color(0xFF101828),
                        fontSize: data.sp(14).clamp(13.0, 15.0),
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (summaryText.isNotEmpty) ...[
                      SizedBox(height: data.sy(6)),
                      Text(
                        summaryText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF5C6677),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          height: 1.35,
                        ),
                      ),
                    ],
                    SizedBox(height: data.sy(8)),
                    if (project.locationLabel.trim().isNotEmpty)
                      _pastProjectMetaRow(
                        data,
                        icon: Icons.location_on_outlined,
                        text: project.locationLabel,
                      ),
                    if (project.completedOn.trim().isNotEmpty)
                      _pastProjectMetaRow(
                        data,
                        icon: Icons.event_available_outlined,
                        text: project.completedOn,
                      ),
                    if (project.priceLabel.trim().isNotEmpty)
                      _pastProjectMetaRow(
                        data,
                        icon: Icons.payments_outlined,
                        text: project.priceLabel,
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF98A2B3),
                size: data.sr(22),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pastProjectMetaRow(
    ResponsivePageData data, {
    required IconData icon,
    required String text,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: data.sy(4)),
      child: Row(
        children: [
          Icon(icon, size: data.sr(14), color: const Color(0xFF4C8F70)),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF6A7282),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    ResponsivePageData data, {
    required IconData icon,
    required String text,
    bool removeBottomPadding = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: removeBottomPadding ? 0 : data.sy(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryGrStart, size: data.sr(18)),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF364153),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarCircle(
    ResponsivePageData data,
    String avatarUrl,
    String name, {
    required double size,
  }) {
    final initials = _initialsFor(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFDDB06A), width: 2.5),
      ),
      child: ClipOval(
        child: avatarUrl.isNotEmpty
            ? FirestoreImage(
                uri: avatarUrl,
                fit: BoxFit.cover,
                width: size,
                height: size,
                placeholder: _avatarFallback(size, initials),
              )
            : _avatarFallback(size, initials),
      ),
    );
  }

  Widget _avatarFallback(double size, String initials) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.28,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final list = parts.toList();
    if (list.isEmpty) return 'F';
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }

  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final text = (value ?? '').trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _displayLocation(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '-----';
    }
    if (trimmed.toLowerCase().contains('pakistan')) {
      return trimmed;
    }
    return '$trimmed, Pakistan';
  }
}

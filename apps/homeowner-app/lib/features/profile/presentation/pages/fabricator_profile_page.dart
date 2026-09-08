import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/fabricator_public_past_project.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/animated_story_ring.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

class FabricatorProfilePage extends StatelessWidget {
  const FabricatorProfilePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static final HomeownerProfileRepository _repository =
      HomeownerProfileRepository();
  static final StoriesRepository _storiesRepository =
      FirebaseStoriesRepository();

  void _handleBack(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final vendorId = RouteArgs.string(args, 'vendorId') ?? '';
    final fallbackName = RouteArgs.string(args, 'vendorName') ?? 'Fabricator';
    final fallbackCompany = RouteArgs.string(args, 'companyName') ?? '';
    final fallbackAvatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';
    final fallbackBidProjectId = RouteArgs.string(args, 'bidProjectId') ?? '';
    final openStoryOnLoad =
        RouteArgs.boolValue(args, 'openStoryOnLoad') ?? false;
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

    final canPop = Navigator.of(context).canPop();
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        AppRouter.go(context, AppRouter.homeOwnerInterface);
      },
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : const Color(0xFFF4F7FB),
        statusBarForegroundColor:
            Theme.of(context).brightness == Brightness.dark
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
                  onBack: () => _handleBack(context),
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
                      const role = 'Fabricator';
                      final city = _firstNonEmpty([profile?.city]);
                      final about = _firstNonEmpty([profile?.about]).trim();
                      final avatarUrl = _firstNonEmpty([
                        profile?.avatarUrl,
                        fallbackAvatarUrl,
                      ]);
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
                              'operation':
                                  'HomeOwnerFabricatorProfilePage.build',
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
                                isVerified:
                                    !snap.hasError &&
                                    profile?.isVerified == true,
                                avatarUrl: avatarUrl,
                                productsValue: productsValue,
                                ratingValue: ratingValue,
                                city: city,
                                about: about,
                                vendorId: vendorId,
                                fallbackName: name,
                                fallbackCompany: company,
                                fallbackAvatarUrl: avatarUrl,
                                fallbackBidProjectId: fallbackBidProjectId,
                                publishedProjects: publishedProjects,
                                openStoryOnLoad: openStoryOnLoad,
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
      ),
    );
  }

  Widget _heroCard(
    BuildContext context,
    ResponsivePageData data, {
    required String name,
    required String company,
    required String role,
    required bool isVerified,
    required String avatarUrl,
    required int productsValue,
    required double ratingValue,
    required String city,
    required String about,
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
    required String fallbackBidProjectId,
    required List<FabricatorPublicPastProject> publishedProjects,
    required bool openStoryOnLoad,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final companyText = company.trim();
    final aboutText = about.trim();
    final productsText = productsValue > 0 ? '$productsValue' : '-----';
    final displayRating = ratingValue > 0 ? ratingValue.clamp(0.0, 5.0) : 4.5;
    final cityText = _displayLocation(city);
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
          _FabricatorStoryAvatar(
            repository: _storiesRepository,
            vendorId: vendorId,
            name: name,
            side: data.sr(86),
            idleAvatar: _avatarCircle(data, avatarUrl, name, size: data.sr(86)),
            activeAvatar: _avatarCircle(
              data,
              avatarUrl,
              name,
              size: data.sr(78),
              borderWidth: 0,
            ),
            openStoryOnLoad: openStoryOnLoad,
          ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: data.sx(6),
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : const Color(0xFF101828),
                        fontSize: data.sp(28).clamp(22.0, 28.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isVerified)
                      Tooltip(
                        message: 'Verified Fabricator',
                        child: Semantics(
                          label: 'Verified Fabricator',
                          child: Icon(
                            Icons.verified,
                            color: const Color(0xFF4F9672),
                            size: data.sr(22).clamp(19.0, 23.0),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Message fabricator',
                onPressed: vendorId.trim().isEmpty
                    ? null
                    : () => _openFabricatorChat(
                        context,
                        vendorId: vendorId,
                        vendorName: fallbackName,
                        companyName: fallbackCompany,
                        avatarUrl: fallbackAvatarUrl,
                      ),
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                color: AppColors.primaryGrStart,
                iconSize: data.sr(24).clamp(21.0, 26.0),
                visualDensity: VisualDensity.compact,
              ),
            ],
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
                child: _ratingCard(context, data, rating: displayRating),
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
          if (publishedProjects.isNotEmpty) ...[
            SizedBox(height: data.sy(20)),
            Text(
              'Portfolio',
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

  void _openFabricatorChat(
    BuildContext context, {
    required String vendorId,
    required String vendorName,
    required String companyName,
    required String avatarUrl,
  }) {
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
  }

  Widget _ratingCard(
    BuildContext context,
    ResponsivePageData data, {
    required double rating,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final starSize = data.sr(13).clamp(11.0, 14.0);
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
              Text(
                rating.toStringAsFixed(1),
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF101828),
                  fontSize: data.sp(20).clamp(18.0, 20.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: data.sx(6).clamp(4.0, 7.0)),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: List.generate(5, (index) {
                    final difference = rating - index;
                    final icon = difference >= 1
                        ? Icons.star_rounded
                        : difference >= 0.5
                        ? Icons.star_half_rounded
                        : Icons.star_border_rounded;
                    return Icon(
                      icon,
                      color: const Color(0xFFF4B400),
                      size: starSize,
                    );
                  }),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(4)),
          Text(
            'Ratings',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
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
    double borderWidth = 2.5,
  }) {
    final initials = _initialsFor(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFDDB06A), width: borderWidth),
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

class _FabricatorStoryAvatar extends StatefulWidget {
  const _FabricatorStoryAvatar({
    required this.repository,
    required this.vendorId,
    required this.name,
    required this.side,
    required this.idleAvatar,
    required this.activeAvatar,
    this.openStoryOnLoad = false,
  });

  final StoriesRepository repository;
  final String vendorId;
  final String name;
  final double side;
  final Widget idleAvatar;
  final Widget activeAvatar;
  final bool openStoryOnLoad;

  @override
  State<_FabricatorStoryAvatar> createState() => _FabricatorStoryAvatarState();
}

class _FabricatorStoryAvatarState extends State<_FabricatorStoryAvatar> {
  late Stream<List<StoryGroup>> _storyFeed;
  bool _didOpenStory = false;

  @override
  void initState() {
    super.initState();
    _storyFeed = widget.repository.watchStoryFeed();
  }

  @override
  void didUpdateWidget(covariant _FabricatorStoryAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.vendorId != widget.vendorId) {
      _storyFeed = widget.repository.watchStoryFeed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StoryGroup>>(
      stream: _storyFeed,
      builder: (context, snapshot) {
        StoryGroup? activeGroup;
        for (final group in snapshot.data ?? const <StoryGroup>[]) {
          if (group.ownerId == widget.vendorId &&
              group.ownerType == StoryOwnerType.fabricator &&
              group.hasActiveStories) {
            activeGroup = group;
            break;
          }
        }
        if (activeGroup == null) return widget.idleAvatar;
        final group = activeGroup;
        if (widget.openStoryOnLoad && !_didOpenStory) {
          _didOpenStory = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).push(
              PageRouteBuilder<void>(
                opaque: false,
                pageBuilder: (_, animation, secondaryAnimation) =>
                    StoryViewerSheet(
                      repository: widget.repository,
                      groups: <StoryGroup>[group],
                      initialGroupIndex: 0,
                    ),
              ),
            );
          });
        }
        return Semantics(
          button: true,
          label: 'View ${widget.name} story',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    opaque: false,
                    pageBuilder: (_, animation, secondaryAnimation) =>
                        StoryViewerSheet(
                          repository: widget.repository,
                          groups: <StoryGroup>[group],
                          initialGroupIndex: 0,
                        ),
                  ),
                );
              },
              child: AnimatedStoryRing(
                side: widget.side,
                radius: widget.side / 2,
                child: ClipOval(child: widget.activeAvatar),
              ),
            ),
          ),
        );
      },
    );
  }
}

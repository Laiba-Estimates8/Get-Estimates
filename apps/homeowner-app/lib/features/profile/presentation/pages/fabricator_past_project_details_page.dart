import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:flutter/material.dart';

class FabricatorPastProjectDetailsPage extends StatefulWidget {
  const FabricatorPastProjectDetailsPage({super.key});

  @override
  State<FabricatorPastProjectDetailsPage> createState() =>
      _FabricatorPastProjectDetailsPageState();
}

class _FabricatorPastProjectDetailsPageState
    extends State<FabricatorPastProjectDetailsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _brandLogoPngAsset = 'assets/images/Asset_1_94px_backup.png';

  late final Map<String, dynamic> _args;
  late final String _vendorId;
  late final String _vendorName;
  late final String _companyName;
  late final String _avatarUrl;
  late final String _projectId;
  late final String _title;
  late final String _summary;
  late final String _description;
  late final String _locationLabel;
  late final String _startedOn;
  late final String _completedOn;
  late final String _priceLabel;
  late final List<String> _imageUris;
  late final List<String> _tags;

  bool _readMoreExpanded = false;
  final PageController _imagePageController = PageController();
  int _activeImageIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _args = RouteArgs.fromContext(context);
    _vendorId = RouteArgs.string(_args, 'vendorId') ?? '';
    _vendorName = RouteArgs.string(_args, 'vendorName') ?? 'Fabricator';
    _companyName = RouteArgs.string(_args, 'companyName') ?? '';
    _avatarUrl = RouteArgs.string(_args, 'avatarUrl') ?? '';
    _projectId = RouteArgs.string(_args, 'projectId') ?? '';
    _title = RouteArgs.string(_args, 'title') ?? 'Past Project';
    _summary = RouteArgs.string(_args, 'summary') ?? '';
    _description = RouteArgs.string(_args, 'description') ?? '';
    _locationLabel = RouteArgs.string(_args, 'locationLabel') ?? '';
    _startedOn = RouteArgs.string(_args, 'startedOn') ?? '';
    _completedOn = RouteArgs.string(_args, 'completedOn') ?? '';
    _priceLabel = RouteArgs.string(_args, 'priceLabel') ?? '';
    _imageUris = (RouteArgs.list(_args, 'imageUris') ?? const [])
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    _tags = (RouteArgs.list(_args, 'tags') ?? const [])
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  List<String> get _galleryImages => _imageUris.isNotEmpty
      ? _imageUris
      : const ['assets/images/placeholder_image.png'];

  String get _ctaLabel =>
      _canMessageFabricator ? 'Message Fabricator' : 'Back to Profile';

  bool get _canMessageFabricator => _vendorId.trim().isNotEmpty;

  void _openFullScreenGallery() {
    HomeOwnerFullScreenImageGallery.open(
      context,
      images: _galleryImages,
      initialIndex: _activeImageIndex,
      title: _title,
    );
  }

  void _handlePrimaryAction() {
    if (_canMessageFabricator) {
      AppRouter.push(
        context,
        AppRouter.homeOwnerFabricatorPublicChat,
        arguments: <String, dynamic>{
          'vendorId': _vendorId,
          'vendorName': _vendorName,
          'companyName': _companyName,
          'avatarUrl': _avatarUrl,
          'source': 'past_project_details',
          'sourceProjectId': _projectId,
        },
      );
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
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
        final useTabletLayout = data.width >= 860;
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final stickyHeight = data.sy(86).clamp(78.0, 94.0) + bottomInset;
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(bottom: stickyHeight + data.sy(16)),
              child: Column(
                children: [
                  _buildHero(context, data),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      useTabletLayout
                          ? data.sx(30)
                          : homeOwnerTabletInset(data),
                      data.sy(8),
                      useTabletLayout
                          ? data.sx(30)
                          : homeOwnerTabletInset(data),
                      0,
                    ),
                    child: _buildDetailsCard(context, data),
                  ),
                ],
              ),
            ),
            Positioned(
              left: useTabletLayout ? data.sx(30) : homeOwnerTabletInset(data),
              right: useTabletLayout ? data.sx(30) : homeOwnerTabletInset(data),
              bottom: bottomInset + data.sy(12),
              child: _buildStickyActionStrip(context, data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHero(BuildContext context, ResponsivePageData data) {
    final logicalHeight = data.sy(410).clamp(360.0, 470.0);
    return SizedBox(
      height: logicalHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: _openFullScreenGallery,
            child: ColoredBox(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkSurface
                  : const Color(0xFFF0F5F3),
              child: PageView.builder(
                controller: _imagePageController,
                itemCount: _galleryImages.length,
                onPageChanged: (index) {
                  setState(() => _activeImageIndex = index);
                },
                itemBuilder: (context, index) {
                  return HomeOwnerSummaryImageTile(
                    uri: _galleryImages[index],
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    fallbackAsset: 'assets/images/placeholder_image.png',
                  );
                },
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xD9000000), Color(0x00000000)],
                    stops: [0.0, 0.35],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: data.sy(59),
            left: homeOwnerTabletInset(data),
            right: homeOwnerTabletInset(data),
            child: HomeOwnerBackTitleHeaderRow(
              data: data,
              title: '',
              foregroundColor: Colors.white,
              onBack: () => Navigator.of(context).maybePop(),
            ),
          ),
          if (_galleryImages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: data.sy(10).clamp(8.0, 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_galleryImages.length, (index) {
                  final active = index == _activeImageIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.symmetric(horizontal: data.sx(2)),
                    width: active ? data.sx(16).clamp(12.0, 16.0) : data.sx(6),
                    height: data.sy(6),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : const Color.fromRGBO(255, 255, 255, 0.5),
                      borderRadius: BorderRadius.circular(data.sr(6)),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryText = _summary.trim();
    final descriptionText = _description.trim();
    final fullText = [
      if (summaryText.isNotEmpty) summaryText,
      if (descriptionText.isNotEmpty && descriptionText != summaryText)
        descriptionText,
    ].join('\n\n');
    final visibleText = fullText.isNotEmpty ? fullText : 'No details';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        homeOwnerTabletInset(data),
        data.sy(20),
        homeOwnerTabletInset(data),
        data.sy(18),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
        boxShadow: isDark ? null : AppColors.summaryPrimaryCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _title,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF22141E),
                    fontSize: data.sp(20).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
              ),
              if (_projectId.trim().isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(10),
                    vertical: data.sy(6),
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFF0F5F3),
                    borderRadius: BorderRadius.circular(data.sr(999)),
                  ),
                  child: Text(
                    'Showcase',
                    style: TextStyle(
                      color: AppColors.primaryGrStart,
                      fontSize: data.sp(11).clamp(10.0, 11.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (_companyName.trim().isNotEmpty ||
              _vendorName.trim().isNotEmpty) ...[
            SizedBox(height: data.sy(8)),
            Text(
              _companyName.trim().isNotEmpty ? _companyName : _vendorName,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF4A5565),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_tags.isNotEmpty) ...[
            SizedBox(height: data.sy(10)),
            Wrap(
              spacing: data.sx(8),
              runSpacing: data.sy(6),
              children: _tags.map((tag) => _TagChip(label: tag)).toList(),
            ),
          ],
          SizedBox(height: data.sy(14)),
          _surfaceCard(
            context,
            data,
            padding: EdgeInsets.all(data.sx(12)),
            child: Column(
              children: [
                if (_locationLabel.trim().isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.location_on_outlined,
                    text: _locationLabel,
                  ),
                if (_startedOn.trim().isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.event_outlined,
                    text: 'Started: $_startedOn',
                  ),
                if (_completedOn.trim().isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.event_available_outlined,
                    text: 'Completed: $_completedOn',
                  ),
                _detailRow(
                  context,
                  data,
                  icon: Icons.payments_outlined,
                  text: _priceLabel.trim().isNotEmpty ? _priceLabel : '-----',
                  removeBottomPadding: true,
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(18)),
          Text(
            'Project Details',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            visibleText,
            maxLines: _readMoreExpanded ? null : 4,
            overflow: _readMoreExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF364153),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (visibleText != 'No details') ...[
            SizedBox(height: data.sy(6)),
            InkWell(
              onTap: () {
                setState(() => _readMoreExpanded = !_readMoreExpanded);
              },
              child: Text(
                _readMoreExpanded ? 'Read Less' : 'Read More',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF4A5565),
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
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
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(data.sr(18)),
      ),
      child: child,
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

  Widget _buildStickyActionStrip(
    BuildContext context,
    ResponsivePageData data,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        data.sx(14),
        data.sy(10),
        data.sx(14),
        data.sy(10),
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(22)),
        boxShadow: AppColors.summaryPrimaryCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildBrandLogoInCircle(data),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'Get Estimates',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkText
                          : const Color(0xFF22141E),
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: data.sx(6)),
                Icon(
                  Icons.verified,
                  size: data.sr(20).clamp(18.0, 22.0),
                  color: AppColors.primaryGrStart,
                ),
                const Spacer(),
                _buildCompactGradientPill(
                  data,
                  label: _ctaLabel,
                  onTap: _handlePrimaryAction,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandLogoInCircle(ResponsivePageData data) {
    final size = data.sr(40).clamp(36.0, 44.0);
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFE8EEEC),
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.all(data.sr(6)),
          child: Image.asset(
            _brandLogoPngAsset,
            fit: BoxFit.contain,
            alignment: Alignment.center,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }

  Widget _buildCompactGradientPill(
    ResponsivePageData data, {
    required String label,
    required VoidCallback onTap,
  }) {
    final radius = data.sr(24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(8),
          ),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGrGradient,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(12).clamp(11.0, 13.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isDark ? AppColors.darkMutedText : const Color(0xFF646464),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

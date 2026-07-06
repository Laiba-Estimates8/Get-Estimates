import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class HomeOwnerFabricatorProfilePage extends StatelessWidget {
  const HomeOwnerFabricatorProfilePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final vendorId = RouteArgs.string(args, 'vendorId') ?? '';
    final fallbackName = RouteArgs.string(args, 'vendorName') ?? 'Fabricator';
    final fallbackCompany = RouteArgs.string(args, 'companyName') ?? '';
    final fallbackAvatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';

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
                title: 'My Profile',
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
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('fabricators')
                      .doc(vendorId)
                      .snapshots(),
                  builder: (context, snap) {
                    final m = snap.data?.data() ?? const <String, dynamic>{};
                    final name = _firstNonEmpty([
                      m['fullName'],
                      m['name'],
                      m['displayName'],
                      fallbackName,
                    ], fallback: 'Fabricator');
                    final company = _firstNonEmpty([
                      m['companyName'],
                      m['businessName'],
                      m['vendorCompany'],
                      fallbackCompany,
                    ]);
                    final role = _firstNonEmpty([
                      m['profession'],
                      m['trade'],
                      m['roleLabel'],
                    ], fallback: 'Architect & Designer');
                    final city = _firstNonEmpty([
                      m['city'],
                      m['location'],
                      m['address'],
                    ]);
                    final phone = _firstNonEmpty([
                      m['phoneNumber'],
                      m['phone'],
                    ]);
                    final email = _firstNonEmpty([m['email']]);
                    final about = _firstNonEmpty(
                      [m['bio'], m['about'], m['description']],
                      fallback:
                          'Professional fabricator available for residential and commercial projects, with a focus on quality finishing and practical site solutions.',
                    );
                    final avatarUrl = _firstNonEmpty([
                      resolveFirestoreImageUri(m),
                      m['photoURL'],
                      m['profileImageUrl'],
                      m['profileImage'],
                      m['avatarUrl'],
                      fallbackAvatarUrl,
                    ]);
                    final ratingValue = _numFromAny(
                      m['rating'] ?? m['ratings'] ?? m['averageRating'],
                    );
                    final jobsValue = _intFromAny(
                      m['completedProjects'] ??
                          m['completedJobs'] ??
                          m['jobsCompleted'] ??
                          m['totalSales'],
                    );
                    final productsValue = _intFromAny(
                      m['productsCount'] ?? m['totalProducts'] ?? m['products'],
                    );
                    final totalViewsValue = _intFromAny(
                      m['totalViews'] ?? m['views'] ?? m['profileViews'],
                    );
                    final recentProducts = _recentProductsFor(name, company);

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
                          jobsValue: jobsValue,
                          totalViewsValue: totalViewsValue,
                          city: city,
                          phone: phone,
                          email: email,
                          about: about,
                        ),
                        SizedBox(height: data.sy(18)),
                        _recentProductsCard(context, data, recentProducts),
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  static String _firstNonEmpty(List<dynamic> values, {String fallback = ''}) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return fallback;
  }

  static double _numFromAny(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }

  static int _intFromAny(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  List<_RecentProductRow> _recentProductsFor(String name, String company) {
    final productPrefix = company.isNotEmpty ? company : name;
    return [
      _RecentProductRow(
        code: '#007',
        dateText: 'Jun 19, 2024',
        subtitle: '$productPrefix - Double Glazed',
        priceText: 'PKR 1250',
      ),
      _RecentProductRow(
        code: '#006',
        dateText: 'Jun 12, 2024',
        subtitle: '$productPrefix - Sliding Glass',
        priceText: 'PKR 850',
      ),
      _RecentProductRow(
        code: '#005',
        dateText: 'Jun 10, 2024',
        subtitle: '$productPrefix - Premium Frame',
        priceText: 'PKR 2100',
      ),
    ];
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
    required int jobsValue,
    required int totalViewsValue,
    required String city,
    required String phone,
    required String email,
    required String about,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          SizedBox(height: data.sy(14)),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  context,
                  data,
                  value: productsValue > 0 ? '$productsValue' : '240',
                  label: 'Products',
                  trailing: Icons.widgets_outlined,
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: _statCard(
                  context,
                  data,
                  value: ratingValue > 0
                      ? ratingValue.toStringAsFixed(1)
                      : '4.9',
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
                Row(
                  children: [
                    Expanded(
                      child: _miniMetricCard(
                        context,
                        data,
                        icon: Icons.trending_up_rounded,
                        value: jobsValue > 0 ? '$jobsValue' : '988',
                        label: 'Total sales',
                      ),
                    ),
                    SizedBox(width: data.sx(10)),
                    Expanded(
                      child: _miniMetricCard(
                        context,
                        data,
                        icon: Icons.remove_red_eye_outlined,
                        value: totalViewsValue > 0
                            ? _compactValue(totalViewsValue)
                            : '3.5k',
                        label: 'Views',
                      ),
                    ),
                    SizedBox(width: data.sx(10)),
                    Expanded(
                      child: _miniMetricPill(
                        data,
                        icon: Icons.verified_outlined,
                        label: 'Show Profile',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(14)),
                if (city.isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.location_on_outlined,
                    text: city,
                  ),
                if (phone.isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.phone_outlined,
                    text: phone,
                  ),
                if (email.isNotEmpty)
                  _detailRow(
                    context,
                    data,
                    icon: Icons.mail_outline,
                    text: email,
                    removeBottomPadding: true,
                  ),
                if (city.isEmpty && phone.isEmpty && email.isEmpty)
                  Text(
                    'No public contact details available.',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6A7282),
                      fontSize: data.sp(13).clamp(12.0, 13.0),
                    ),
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
            about,
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF364153),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentProductsCard(
    BuildContext context,
    ResponsivePageData data,
    List<_RecentProductRow> products,
  ) {
    return _surfaceCard(
      context,
      data,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Product',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkText
                        : const Color(0xFF101828),
                    fontSize: data.sp(18).clamp(16.0, 18.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'View All',
                style: TextStyle(
                  color: const Color(0xFF6A7282),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          for (var i = 0; i < products.length; i++) ...[
            _recentProductRow(context, data, products[i]),
            if (i != products.length - 1) SizedBox(height: data.sy(10)),
          ],
        ],
      ),
    );
  }

  Widget _recentProductRow(
    BuildContext context,
    ResponsivePageData data,
    _RecentProductRow row,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(12),
        vertical: data.sy(12),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(data.sr(14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.code,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF101828),
                    fontSize: data.sp(18).clamp(16.0, 18.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  row.dateText,
                  style: TextStyle(
                    color: const Color(0xFF98A2B3),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: data.sy(6)),
                Text(
                  row.subtitle,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6A7282),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: data.sx(12)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.priceText,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF101828),
                  fontSize: data.sp(18).clamp(16.0, 18.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: data.sy(8)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(6),
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                  ),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.remove_red_eye_outlined,
                      size: data.sr(14),
                      color: Colors.white,
                    ),
                    SizedBox(width: data.sx(5)),
                    Text(
                      'View',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(11).clamp(10.0, 11.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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

  Widget _miniMetricCard(
    BuildContext context,
    ResponsivePageData data, {
    required IconData icon,
    required String value,
    required String label,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(10),
        vertical: data.sy(10),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(data.sr(12)),
      ),
      child: Row(
        children: [
          Icon(icon, size: data.sr(16), color: const Color(0xFF4C8F70)),
          SizedBox(width: data.sx(8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF101828),
                    fontSize: data.sp(13).clamp(12.0, 13.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6A7282),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniMetricPill(
    ResponsivePageData data, {
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(10),
        vertical: data.sy(12),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EE),
        borderRadius: BorderRadius.circular(data.sr(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: data.sr(15), color: const Color(0xFF4C8F70)),
          SizedBox(width: data.sx(6)),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF3F7F62),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w700,
              ),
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

  static String _compactValue(int value) {
    if (value >= 1000) {
      final compact = value / 1000;
      return compact % 1 == 0
          ? '${compact.toStringAsFixed(0)}k'
          : '${compact.toStringAsFixed(1)}k';
    }
    return '$value';
  }

  static String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final list = parts.toList();
    if (list.isEmpty) return 'F';
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class _RecentProductRow {
  const _RecentProductRow({
    required this.code,
    required this.dateText,
    required this.subtitle,
    required this.priceText,
  });

  final String code;
  final String dateText;
  final String subtitle;
  final String priceText;
}

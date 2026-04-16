import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/data/services/material_pricing_service.dart';
import 'package:app/data/services/window_estimate_material_pricing.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Open = live listing (not closed/cancelled, [expiresAt] in the future).
bool isHomeOwnerBidProjectListingOpen(Map<String, dynamic> d) {
  final status = (d['status'] ?? 'Live').toString().toLowerCase();
  if (status == 'closed' || status == 'cancelled') return false;
  final exp = d['expiresAt'];
  if (exp is! Timestamp) return false;
  return exp.toDate().isAfter(DateTime.now());
}

IconData _folderIconForBidProject(Map<String, dynamic> d) {
  final raw = d['estimatePayload'];
  if (raw is! Map) {
    return EstimateFolderIcons.iconForId(null);
  }
  final id = EstimateFolderIcons.resolvedIdFromFirestoreMap(
    Map<String, dynamic>.from(raw),
  );
  return EstimateFolderIcons.iconForId(id);
}

String _detailLineFromBidProject(Map<String, dynamic> d) {
  final scope = (d['scope'] ?? '').toString();
  final raw = d['estimatePayload'];
  final payload = raw is Map
      ? Map<String, dynamic>.from(raw)
      : <String, dynamic>{};
  switch (scope) {
    case 'windows':
      final we = payload['windowEstimates'];
      if (we is List) return '${we.length} windows';
      final wn = payload['windowNames'];
      if (wn is List) return '${wn.length} windows';
      return 'Windows estimate';
    case 'wardrobe_panels_aluminum':
      final n = payload['panelCount'];
      if (n is int) return '$n panels';
      return 'Aluminum panels';
    case 'main_gate':
      return 'Main gate';
    case 'safety_grills':
      return 'Safety grills';
    default:
      final s = scope.replaceAll('_', ' ').trim();
      return s.isEmpty ? 'Project' : s;
  }
}

String _postedAgo(Timestamp? ts) {
  if (ts == null) return '—';
  final t = ts.toDate();
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 14) return '${diff.inDays} days ago';
  return DateFormat.yMMMd().format(t);
}

String _formatRemainingTimeValue(DateTime end) {
  final now = DateTime.now();
  if (!end.isAfter(now)) return 'Ended';
  final d = end.difference(now);
  final days = d.inDays;
  final h = d.inHours.remainder(24);
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  final hh = h.toString().padLeft(2, '0');
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  final hms = '$hh: $mm: $ss';
  if (days > 0) {
    final dayWord = days == 1 ? 'day' : 'days';
    return '$days $dayWord $hms';
  }
  return hms;
}

Color _bidClosingCountdownColor(DateTime end) {
  if (!end.isAfter(DateTime.now())) return const Color(0xFF6A7282);
  final hoursLeft = end.difference(DateTime.now()).inHours;
  if (hoursLeft < 24) return const Color(0xFFC2410C);
  return const Color(0xFF374151);
}

int _bidProjectFirestoreBudgetPkr(Map<String, dynamic> d) {
  final v = d['estimatedAmountByApp'];
  if (v is int) return v;
  if (v is num) return v.round();
  return 0;
}

List<Map<String, dynamic>> _windowEstimatesFromPayload(
  Map<String, dynamic> payload,
) {
  final we = payload['windowEstimates'];
  final out = <Map<String, dynamic>>[];
  if (we is List) {
    for (final e in we) {
      if (e is Map) out.add(Map<String, dynamic>.from(e));
    }
  }
  return out;
}

/// Same windows budget rule as [HomeOwnerMarketplaceWindowsBidCard] / bids page.
class _BidProjectBudgetLabel extends StatelessWidget {
  const _BidProjectBudgetLabel({
    required this.data,
    required this.projectData,
    required this.budgetFormatter,
  });

  final ResponsivePageData data;
  final Map<String, dynamic> projectData;
  final NumberFormat budgetFormatter;

  @override
  Widget build(BuildContext context) {
    final scope = (projectData['scope'] ?? '').toString();
    final rawPayload = projectData['estimatePayload'];
    final payload = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : <String, dynamic>{};
    final fallback = _bidProjectFirestoreBudgetPkr(projectData);

    final textStyle = TextStyle(
      color: const Color(0xFF3F7F62),
      fontSize: data.sp(16).clamp(14.0, 18.0),
      fontWeight: FontWeight.w600,
    );

    if (scope != 'windows') {
      final text = fallback > 0
          ? 'Budget: Rs ${budgetFormatter.format(fallback)}'
          : 'Budget: —';
      return Text(
        text,
        textAlign: TextAlign.center,
        style: textStyle,
      );
    }

    final materialType =
        (payload['materialType'] ?? 'Aluminum').toString().trim();
    final estimates = _windowEstimatesFromPayload(payload);

    return StreamBuilder<MaterialPricingDoc>(
      stream: MaterialPricingService.watch(),
      builder: (context, snap) {
        final doc = snap.data ?? MaterialPricingDoc.defaults();
        final brandKey =
            WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
          materialType,
          estimates,
        );
        final selectedTotal = brandKey != null && estimates.isNotEmpty
            ? WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
                doc: doc,
                materialType: materialType,
                windowEstimates: estimates,
                brandKey: brandKey,
              )
            : null;
        final amount = selectedTotal ??
            (fallback > 0 ? fallback.toDouble() : null);
        final text = amount != null
            ? 'Budget: Rs ${budgetFormatter.format(amount.round())}'
            : 'Budget: —';
        return Text(
          text,
          textAlign: TextAlign.center,
          style: textStyle,
        );
      },
    );
  }
}

Widget _homeOwnerProjectStatsMetric(
  ResponsivePageData data, {
  required String label,
  required String value,
  IconData? icon,
  Color? valueColor,
}) {
  final vc = valueColor ?? const Color(0xFF374151);
  return Column(
    children: [
      Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: const Color(0xFF6A7282),
          fontSize: data.sp(12).clamp(10.0, 12.0),
          fontWeight: FontWeight.w500,
        ),
      ),
      SizedBox(height: data.sy(2)),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: const Color(0xFF4A5565), size: data.sr(16)),
            SizedBox(width: data.sx(4)),
          ],
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: vc,
                fontSize: data.sp(16).clamp(13.0, 16.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _ProjectRemainingTimeBanner extends StatefulWidget {
  const _ProjectRemainingTimeBanner({
    required this.data,
    required this.expiresAt,
  });

  final ResponsivePageData data;
  final Timestamp expiresAt;

  @override
  State<_ProjectRemainingTimeBanner> createState() =>
      _ProjectRemainingTimeBannerState();
}

class _ProjectRemainingTimeBannerState extends State<_ProjectRemainingTimeBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final end = widget.expiresAt.toDate();
      if (!end.isAfter(DateTime.now())) {
        _timer?.cancel();
        _timer = null;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final end = widget.expiresAt.toDate();
    final valueText = _formatRemainingTimeValue(end);
    final valueColor = _bidClosingCountdownColor(end);
    final d = widget.data;
    final labelStyle = TextStyle(
      color: const Color(0xFF4A5565),
      fontSize: d.sp(13).clamp(11.0, 13.0),
      fontWeight: FontWeight.w500,
      height: 1.25,
    );
    final valueStyle = TextStyle(
      color: valueColor,
      fontSize: d.sp(13).clamp(11.0, 13.0),
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: d.sx(10),
        vertical: d.sy(8),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5EF),
        borderRadius: BorderRadius.circular(d.sr(10)),
        border: Border.all(
          color: const Color(0xFF4C8F70).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.timer_outlined,
            color: const Color(0xFF3F7F62),
            size: d.sr(18),
          ),
          SizedBox(width: d.sx(8)),
          Text('Remaining time', style: labelStyle),
          SizedBox(width: d.sx(8)),
          Expanded(
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }
}

/// My Projects card / View Bid header — same layout as marketplace project row.
class HomeOwnerBidProjectSummaryCard extends StatelessWidget {
  const HomeOwnerBidProjectSummaryCard({
    super.key,
    required this.data,
    required this.doc,
    required this.budgetFormatter,
    required this.showClosedTab,
    this.showViewBidButton = true,
  });

  final ResponsivePageData data;
  final DocumentSnapshot<Map<String, dynamic>> doc;
  final NumberFormat budgetFormatter;
  final bool showClosedTab;
  final bool showViewBidButton;

  @override
  Widget build(BuildContext context) {
    final d = doc.data() ?? {};
    final title = (d['projectTitle'] ?? 'Project').toString();
    final detail = _detailLineFromBidProject(d);
    final isOpen = isHomeOwnerBidProjectListingOpen(d);
    final statusLabel =
        showClosedTab ? 'Closed' : (isOpen ? 'Open' : 'Closed');
    final created = d['createdAt'] as Timestamp?;
    final expiresAt = d['expiresAt'] as Timestamp?;

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(data.sr(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isOpen && !showClosedTab && expiresAt != null) ...[
            _ProjectRemainingTimeBanner(
              data: data,
              expiresAt: expiresAt,
            ),
            SizedBox(height: data.sy(10)),
          ],
          Row(
            children: [
              Container(
                width: data.sr(48),
                height: data.sr(48),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F5F3),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Icon(
                  _folderIconForBidProject(d),
                  color: const Color(0xFF4C8F70),
                  size: data.sr(22),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          Row(
            children: [
              Container(
                height: data.sy(24).clamp(22.0, 26.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF4C8F70)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Center(
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: const Color(0xFF4C8F70),
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(8)),
              Container(
                height: data.sy(24).clamp(22.0, 26.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFD1D5DB)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Center(
                  child: Text(
                    detail,
                    style: TextStyle(
                      color: const Color(0xFF1F1F39),
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(8),
              vertical: data.sy(10),
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: doc.reference.collection('responses').snapshots(),
              builder: (context, rSnap) {
                final n = rSnap.data?.docs.length ?? 0;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _homeOwnerProjectStatsMetric(
                        data,
                        label: 'Responses',
                        value: '$n',
                        icon: Icons.chat_bubble_outline,
                      ),
                    ),
                    Expanded(
                      child: _homeOwnerProjectStatsMetric(
                        data,
                        label: 'Views',
                        value: '—',
                        icon: Icons.remove_red_eye_outlined,
                      ),
                    ),
                    Expanded(
                      child: _homeOwnerProjectStatsMetric(
                        data,
                        label: 'Posted',
                        value: _postedAgo(created),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(height: data.sy(12)),
          Align(
            alignment: Alignment.center,
            child: _BidProjectBudgetLabel(
              data: data,
              projectData: d,
              budgetFormatter: budgetFormatter,
            ),
          ),
          if (showViewBidButton) ...[
            SizedBox(height: data.sy(12)),
            SizedBox(
              width: double.infinity,
              height: data.sy(44).clamp(40.0, 46.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(data.sr(8)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(8)),
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRouter.homeOwnerProjectBids,
                    arguments: {'bidProjectId': doc.id},
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.remove_red_eye_outlined,
                          color: Colors.white,
                          size: data.sr(16),
                        ),
                        SizedBox(width: data.sx(8)),
                        Text(
                          'View Bid',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: data.sp(26).clamp(14.0, 16.0),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:math' show min;
import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/bid_projects/data/services/marketplace_bid_service.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/features/bid_projects/presentation/widgets/home_owner_marketplace_estimate_price_card.dart'
    show bidProjectEstimatedAmountPkr;
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Open = live listing (not closed/cancelled, no accepted bid, [expiresAt] in the future).
bool isHomeOwnerBidProjectListingOpen(Map<String, dynamic> d) {
  final accepted = (d['acceptedResponseId'] ?? '').toString().trim();
  if (accepted.isNotEmpty) return false;
  final status = (d['status'] ?? 'Live').toString().toLowerCase();
  if (status == 'closed' || status == 'cancelled') return false;
  final exp = d['expiresAt'];
  if (exp is! Timestamp) return false;
  return exp.toDate().isAfter(DateTime.now());
}

bool bidProjectHasAcceptedBid(Map<String, dynamic> d) {
  final id = (d['acceptedResponseId'] ?? '').toString().trim();
  return id.isNotEmpty;
}

/// Listing window ended without the homeowner accepting a fabricator bid.
bool bidProjectExpiredWithoutAcceptance(Map<String, dynamic> d) {
  if (bidProjectHasAcceptedBid(d)) return false;
  final exp = d['expiresAt'];
  if (exp is! Timestamp) return false;
  return !exp.toDate().isAfter(DateTime.now());
}

Widget _folderIconWidgetForBid(Map<String, dynamic> d, {required double size}) {
  final raw = d['estimatePayload'];
  final id = raw is Map
      ? EstimateFolderIcons.resolvedIdFromFirestoreMap(
          Map<String, dynamic>.from(raw),
        )
      : null;
  return EstimateFolderIcons.iconWidgetForId(
    id,
    size: size,
    color: AppColors.primaryGrStart,
  );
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
    case 'ceilings':
      return 'Ceilings';
    case 'railings_grills':
    case 'safety_grills':
      return 'Railings & Grills';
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

/// Synthetic listing “views”: +2 per tick, tick length10–15 min (stable per doc id),
/// capped at [syntheticViewCap] on the document (42–58) or a deterministic fallback.
int bidProjectSyntheticDisplayViews(Map<String, dynamic> d, String docId) {
  final created = d['createdAt'];
  if (created is! Timestamp) return 0;
  final cap = _syntheticViewCapFromDoc(d, docId);
  final periodMin = 10 + (docId.hashCode.abs() % 6);
  final minutes = DateTime.now().difference(created.toDate()).inMinutes;
  if (minutes < 0) return 0;
  final ticks = minutes ~/ periodMin;
  return min(cap, ticks * 2);
}

int _syntheticViewCapFromDoc(Map<String, dynamic> d, String docId) {
  final raw = d['syntheticViewCap'];
  if (raw is int) return raw.clamp(42, 58);
  if (raw is num) return raw.round().clamp(42, 58);
  return 42 + (docId.hashCode.abs() % 17);
}

Future<void> showAcceptedBidProposalDialog({
  required BuildContext context,
  required ResponsivePageData data,
  required Map<String, dynamic> projectData,
}) async {
  final pkrFmt = NumberFormat('#,##0', 'en_PK');
  final name = (projectData['acceptedVendorName'] ?? 'Fabricator')
      .toString()
      .trim();
  final company = (projectData['acceptedCompanyName'] ?? '').toString().trim();
  final quoteRaw = projectData['acceptedQuotationAmount'];
  final quote = quoteRaw is int
      ? quoteRaw
      : quoteRaw is num
      ? quoteRaw.round()
      : int.tryParse('$quoteRaw') ?? 0;
  final proposal = (projectData['acceptedProposalText'] ?? '')
      .toString()
      .trim();
  final body = proposal.isNotEmpty
      ? proposal
      : 'No proposal text was stored for this acceptance.';

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, anim1, anim2) {
      return GestureDetector(
        onTap: () => Navigator.of(ctx).pop(),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            color: Colors.black.withValues(alpha: 0.28),
            alignment: Alignment.center,
            child: GestureDetector(
              onTap: () {},
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: data.sx(20)),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(data.sr(16)),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(data.sx(20)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: const Color(0xFF4C8F70),
                                size: data.sr(26),
                              ),
                              SizedBox(width: data.sx(10)),
                              Expanded(
                                child: Text(
                                  'Accepted proposal',
                                  style: TextStyle(
                                    color: const Color(0xFF101828),
                                    fontSize: data.sp(18).clamp(16.0, 18.0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: data.sy(14)),
                          Text(
                            name,
                            style: TextStyle(
                              color: const Color(0xFF4A5565),
                              fontSize: data.sp(16).clamp(14.0, 16.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (company.isNotEmpty && company != '—') ...[
                            SizedBox(height: data.sy(4)),
                            Text(
                              company,
                              style: TextStyle(
                                color: const Color(0xFF6A7282),
                                fontSize: data.sp(14).clamp(12.0, 14.0),
                              ),
                            ),
                          ],
                          SizedBox(height: data.sy(10)),
                          Text(
                            'Quoted: PKR ${pkrFmt.format(quote)}',
                            style: TextStyle(
                              color: const Color(0xFF3F7F62),
                              fontSize: data.sp(15).clamp(13.0, 15.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: data.sy(14)),
                          Text(
                            'Proposal',
                            style: TextStyle(
                              color: const Color(0xFF6A7282),
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: data.sy(8)),
                          Text(
                            body,
                            textAlign: TextAlign.justify,
                            style: TextStyle(
                              color: const Color(0xFF364153),
                              fontSize: data.sp(14).clamp(12.0, 14.0),
                              height: 1.45,
                            ),
                          ),
                          SizedBox(height: data.sy(18)),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Close'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      return FadeTransition(opacity: anim, child: child);
    },
  );
}

Future<void> _relistExpiredProjectToMarketplace({
  required BuildContext context,
  required Map<String, dynamic> d,
}) async {
  final scope = (d['scope'] ?? '').toString().trim();
  final designId = (d['designId'] ?? '').toString().trim();
  final projectTitle = (d['projectTitle'] ?? 'Project').toString().trim();
  final rawPayload = d['estimatePayload'];
  final payload = rawPayload is Map
      ? Map<String, dynamic>.from(rawPayload)
      : <String, dynamic>{};
  final amtRaw = d['estimatedAmountByApp'];
  final estimatedAmountByApp = amtRaw is int
      ? amtRaw
      : amtRaw is num
      ? amtRaw.round()
      : int.tryParse('$amtRaw') ?? 0;

  if (scope.isEmpty || designId.isEmpty) {
    await AppMessagePopup.show(
      context,
      message: 'Cannot post: this listing is missing estimate data.',
    );
    return;
  }

  final hasActive = await MarketplaceBidService().hasActiveListingForDesign(
    designId,
  );
  if (!context.mounted) return;
  if (hasActive) {
    await AppMessagePopup.show(
      context,
      message:
          'You already have an active listing for this estimate in the marketplace.',
    );
    return;
  }

  if (!context.mounted) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
        ),
      ),
    ),
  );

  try {
    await MarketplaceBidService().postBidProject(
      scope: scope,
      projectTitle: projectTitle.isNotEmpty ? projectTitle : 'Project',
      designId: designId,
      estimatedAmountByApp: estimatedAmountByApp,
      estimatePayload: payload,
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
    await AppMessagePopup.show(
      context,
      message: 'Posted to Marketplace for another 7 days.',
    );
  } catch (e) {
    if (!context.mounted) return;
    Navigator.of(context).pop();
    await AppMessagePopup.show(
      context,
      message: 'Could not post: $e',
      isError: true,
    );
  }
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

int _bidProjectFirestoreBudgetPkr(Map<String, dynamic> d) =>
    bidProjectEstimatedAmountPkr(d);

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
      return Text(text, textAlign: TextAlign.center, style: textStyle);
    }

    final materialType = (payload['materialType'] ?? 'Aluminum')
        .toString()
        .trim();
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
        final amount =
            selectedTotal ?? (fallback > 0 ? fallback.toDouble() : null);
        final text = amount != null
            ? 'Budget: Rs ${budgetFormatter.format(amount.round())}'
            : 'Budget: —';
        return Text(text, textAlign: TextAlign.center, style: textStyle);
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
  return Builder(
    builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final vc =
          valueColor ?? (isDark ? Colors.white : const Color(0xFF374151));
      final labelColor = isDark ? Colors.white : const Color(0xFF6A7282);
      final iconColor = isDark ? Colors.white : const Color(0xFF4A5565);
      return Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: labelColor,
              fontSize: data.sp(12).clamp(10.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(2)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: iconColor, size: data.sr(16)),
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
    },
  );
}

/// Rebuilds periodically so synthetic view counts update without leaving the screen.
class _SyntheticViewsMetric extends StatefulWidget {
  const _SyntheticViewsMetric({
    required this.data,
    required this.projectData,
    required this.docId,
  });

  final ResponsivePageData data;
  final Map<String, dynamic> projectData;
  final String docId;

  @override
  State<_SyntheticViewsMetric> createState() => _SyntheticViewsMetricState();
}

class _SyntheticViewsMetricState extends State<_SyntheticViewsMetric> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = bidProjectSyntheticDisplayViews(widget.projectData, widget.docId);
    return _homeOwnerProjectStatsMetric(
      widget.data,
      label: 'Views',
      value: '$v',
      icon: Icons.remove_red_eye_outlined,
    );
  }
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

class _ProjectRemainingTimeBannerState
    extends State<_ProjectRemainingTimeBanner> {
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
      padding: EdgeInsets.symmetric(horizontal: d.sx(10), vertical: d.sy(8)),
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
    this.doc,
    this.projectData,
    this.projectId,
    this.bidCountOverride,
    required this.budgetFormatter,
    required this.showClosedTab,
    this.showViewBidButton = true,
  }) : assert(
         doc != null || (projectData != null && projectId != null),
         'Provide either doc or projectData + projectId.',
       );

  final ResponsivePageData data;
  final DocumentSnapshot<Map<String, dynamic>>? doc;
  final Map<String, dynamic>? projectData;
  final String? projectId;
  final int? bidCountOverride;
  final NumberFormat budgetFormatter;
  final bool showClosedTab;
  final bool showViewBidButton;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final darkCardInset = const Color(0xFF2F2F2F);
    final darkCard = const Color(0xFF3A3A3A);
    final d = doc?.data() ?? projectData ?? <String, dynamic>{};
    final effectiveProjectId = doc?.id ?? projectId ?? '';
    final rawTitle = (d['projectTitle'] ?? '').toString().trim();
    final detail = _detailLineFromBidProject(d);
    final title = rawTitle.isNotEmpty ? rawTitle : detail;
    final isOpen = isHomeOwnerBidProjectListingOpen(d);
    final statusLabel = showClosedTab ? 'Closed' : (isOpen ? 'Open' : 'Closed');
    final created = d['createdAt'] as Timestamp?;
    final expiresAt = d['expiresAt'] as Timestamp?;
    final hasAccepted = bidProjectHasAcceptedBid(d);
    final expiredNoAccept = bidProjectExpiredWithoutAcceptance(d);

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(data.sr(12)),
      decoration: BoxDecoration(
        color: isDark ? darkCard : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isDark ? const Color(0xFF454545) : const Color(0xFFE5E7EB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isOpen && !showClosedTab && expiresAt != null) ...[
            _ProjectRemainingTimeBanner(data: data, expiresAt: expiresAt),
            SizedBox(height: data.sy(10)),
          ],
          Row(
            children: [
              Container(
                width: data.sr(48),
                height: data.sr(48),
                decoration: BoxDecoration(
                  color: isDark ? darkCardInset : const Color(0xFFF0F5F3),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Center(
                  child: _folderIconWidgetForBid(d, size: data.sr(22)),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF4A5565),
                    fontSize: data.sp(16).clamp(14.0, 16.0),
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
                      color: isDark
                          ? AppColors.darkText
                          : const Color(0xFF1F1F39),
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
              color: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: doc?.reference.collection('responses').snapshots(),
              builder: (context, rSnap) {
                final n = doc != null
                    ? (rSnap.data?.docs.length ?? 0)
                    : (bidCountOverride ?? 0);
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
                      child: _SyntheticViewsMetric(
                        data: data,
                        projectData: d,
                        docId: effectiveProjectId,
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
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(data.sr(8)),
                    onTap: () {
                      if (hasAccepted) {
                        showAcceptedBidProposalDialog(
                          context: context,
                          data: data,
                          projectData: d,
                        );
                        return;
                      }
                      if (expiredNoAccept) {
                        _relistExpiredProjectToMarketplace(
                          context: context,
                          d: d,
                        );
                        return;
                      }
                      Navigator.of(context).pushNamed(
                        AppRouter.homeOwnerProjectBids,
                        arguments: {'bidProjectId': effectiveProjectId},
                      );
                    },
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hasAccepted
                                ? Icons.description_outlined
                                : expiredNoAccept
                                ? Icons.storefront_outlined
                                : Icons.remove_red_eye_outlined,
                            color: Colors.white,
                            size: data.sr(16),
                          ),
                          SizedBox(width: data.sx(8)),
                          Text(
                            hasAccepted
                                ? 'View Accepted Bid'
                                : expiredNoAccept
                                ? 'Post in Marketplace'
                                : 'View Bid',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: data.sp(15).clamp(14.0, 15.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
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

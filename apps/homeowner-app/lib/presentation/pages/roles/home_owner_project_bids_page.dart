import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_marketplace_estimate_price_card.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

int _bidResponseInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  return int.tryParse('$v') ?? 0;
}

Future<void> _commitHomeownerBidAcceptance({
  required BuildContext context,
  required String bidProjectId,
  required _BidData bid,
}) async {
  if (bid.responseDocId.isEmpty || bid.vendorId.isEmpty) return;
  try {
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final ref =
          FirebaseFirestore.instance.collection('bid_projects').doc(bidProjectId);
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw StateError('Project not found.');
      }
      final cur = (snap.data()?['acceptedResponseId'] ?? '').toString().trim();
      if (cur.isNotEmpty) {
        throw StateError('already_accepted');
      }
      tx.update(ref, {
        'status': 'Closed',
        'acceptedResponseId': bid.responseDocId,
        'acceptedAt': FieldValue.serverTimestamp(),
        'acceptedVendorId': bid.vendorId,
        'acceptedVendorName': bid.bidderName,
        'acceptedCompanyName': bid.companyName,
        'acceptedQuotationAmount': bid.quotationAmount,
        'acceptedProposalText': bid.proposal,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    if (context.mounted) {
      await AppMessagePopup.show(
        context,
        message: 'Bid accepted. This listing is now closed.',
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    final msg = e is StateError && e.message == 'already_accepted'
        ? 'A bid was already accepted for this project.'
        : 'Could not accept bid: $e';
    await AppMessagePopup.show(context, message: msg, isError: true);
  }
}

Future<void> _commitHomeownerBidRejection({
  required BuildContext context,
  required String bidProjectId,
  required _BidData bid,
}) async {
  if (bid.responseDocId.isEmpty) return;
  try {
    await FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(bidProjectId)
        .collection('responses')
        .doc(bid.responseDocId)
        .set({
      'homeownerDecision': 'rejected',
      'homeownerDecisionAt': FieldValue.serverTimestamp(),
      'homeownerDecisionVendorId': bid.vendorId,
    }, SetOptions(merge: true));
    if (context.mounted) {
      await AppMessagePopup.show(
        context,
        message: 'Bid rejected. You can continue reviewing other proposals.',
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    await AppMessagePopup.show(
      context,
      message: 'Could not reject bid: $e',
      isError: true,
    );
  }
}

String _bidSubmittedLabel(dynamic createdAt) {
  if (createdAt is! Timestamp) return 'Submitted';
  final t = createdAt.toDate();
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'Submitted just now';
  if (diff.inHours < 1) return 'Submitted ${diff.inMinutes} min ago';
  if (diff.inHours < 24) return 'Submitted ${diff.inHours} hr ago';
  if (diff.inDays < 14) return 'Submitted ${diff.inDays} days ago';
  return 'Submitted on ${DateFormat.yMMMd().format(t)}';
}

String _bidStatusPillLabel(dynamic createdAt) {
  if (createdAt is! Timestamp) return 'New';
  final t = createdAt.toDate();
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat.MMMd().format(t);
}

class HomeOwnerProjectBidsPage extends StatelessWidget {
  const HomeOwnerProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static final _pkrFmt = NumberFormat('#,##0', 'en_PK');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        final contentWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.92,
          tabletWidthFactor: 0.58,
          minWidth: 320.0,
          maxWidth: 500.0,
        );
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );
        final bidProjectId =
            RouteArgs.string(RouteArgs.fromContext(context), 'bidProjectId');
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
          main: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalInset,
              data.sy(59),
              horizontalInset,
              0,
            ),
            child: Column(
              children: [
                _buildTopBar(context, data),
                SizedBox(height: data.sy(16)),
                Expanded(
                  child: _buildBody(context, data, bidProjectId),
                ),
              ],
            ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.projects,
            useViewPaddingBottomInset: true,
            onTabSelected: (i) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, i),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ResponsivePageData data,
    String? bidProjectId,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (bidProjectId == null || bidProjectId.isEmpty) {
      return Center(
        child: Text(
          'Open a project from My Projects to view bids.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Center(
        child: Text(
          'Sign in to view bids on your marketplace listings.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(bidProjectId)
          .snapshots(),
      builder: (context, projectSnap) {
        if (projectSnap.hasError) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(data.sx(16)),
              child: Text(
                'Could not load this project.\n${projectSnap.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (projectSnap.connectionState == ConnectionState.waiting &&
            !projectSnap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF4C8F70),
            ),
          );
        }
        final doc = projectSnap.data;
        if (doc == null || !doc.exists) {
          return Center(
            child: Text(
              'This listing could not be found.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }
        final d = doc.data() ?? {};
        final ownerId = d['homeownerId']?.toString();
        if (ownerId != null && ownerId.isNotEmpty && ownerId != uid) {
          return Center(
            child: Text(
              'You do not have access to this project.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        final scope = (d['scope'] ?? '').toString();
        final payload = bidProjectEstimatePayload(d);
        final amountPkr = bidProjectEstimatedAmountPkr(d);
        final designId = (d['designId'] ?? '').toString();
        final homeownerId = (d['homeownerId'] ?? uid).toString();
        final acceptedResponseId =
            (d['acceptedResponseId'] ?? '').toString().trim();

        return ListView(
          physics: const ClampingScrollPhysics(),
          padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
            context,
            data,
          ).add(EdgeInsets.only(bottom: data.sy(20))),
          children: [
            HomeOwnerMarketplaceEstimatePriceCard(
              data: data,
              scope: scope,
              estimatePayload: payload,
              estimatedAmountByApp: amountPkr,
              designId: designId,
              homeownerId: homeownerId,
            ),
            SizedBox(height: data.sy(16)),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('bid_projects')
                  .doc(bidProjectId)
                  .collection('responses')
                  .snapshots(),
              builder: (context, rSnap) {
                if (rSnap.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReceivedBidsHeader(context, data, 0),
                      SizedBox(height: data.sy(12)),
                      Text(
                        'Could not load bids.\n${rSnap.error}',
                        style: TextStyle(
                          color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
                          fontSize: data.sp(13).clamp(12.0, 13.0),
                        ),
                      ),
                      SizedBox(height: data.sy(16)),
                      _buildNoteCard(context, data),
                    ],
                  );
                }
                if (rSnap.connectionState == ConnectionState.waiting &&
                    rSnap.data == null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReceivedBidsHeader(context, data, 0),
                      SizedBox(height: data.sy(24)),
                      const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4C8F70),
                        ),
                      ),
                      SizedBox(height: data.sy(16)),
                      _buildNoteCard(context, data),
                    ],
                  );
                }
                final docs =
                    List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                  rSnap.data?.docs ?? [],
                );
                docs.sort((a, b) {
                  final at = a.data()['createdAt'];
                  final bt = b.data()['createdAt'];
                  if (at is Timestamp && bt is Timestamp) {
                    return bt.compareTo(at);
                  }
                  return 0;
                });
                final n = docs.length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildReceivedBidsHeader(context, data, n),
                    SizedBox(height: data.sy(12)),
                    if (n == 0)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: data.sy(16)),
                        child: Text(
                          'No fabricator bids yet. When vendors submit proposals '
                          'on your listing, they will appear here.',
                          textAlign: TextAlign.left,
                          style: TextStyle(
                            color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
                            fontSize: data.sp(14).clamp(12.0, 14.0),
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      )
                    else
                      ...[
                        for (var i = 0; i < docs.length; i++) ...[
                          _buildBidCard(
                            context,
                            data,
                            bidProjectId,
                            acceptedResponseId,
                            _BidData.fromFirestore(docs[i], _pkrFmt),
                          ),
                          if (i != docs.length - 1)
                            SizedBox(height: data.sy(12)),
                        ],
                      ],
                    SizedBox(height: data.sy(16)),
                    _buildNoteCard(context, data),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Proposals & Bids',
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildReceivedBidsHeader(
    BuildContext context,
    ResponsivePageData data,
    int responseCount,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = responseCount == 1 ? '1 bid' : '$responseCount bids';
    return Row(
      children: [
        Text(
          'Received Bids',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF101828),
            fontSize: data.sp(20).clamp(18.0, 20.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        const Spacer(),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(8),
            vertical: data.sy(2),
          ),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : const Color(0x1A7A8391),
            borderRadius: BorderRadius.circular(data.sr(8)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBidCard(
    BuildContext context,
    ResponsivePageData data,
    String bidProjectId,
    String acceptedResponseId,
    _BidData bid,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isThisAccepted =
        acceptedResponseId.isNotEmpty && acceptedResponseId == bid.responseDocId;
    final anyAccepted = acceptedResponseId.isNotEmpty;
    final isRejected = bid.isRejected;
    final statusLabel = isThisAccepted
        ? 'Accepted'
        : isRejected
            ? 'Rejected'
            : bid.submittedShortText;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(20)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.1),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _openFabricatorProfile(context, bid),
                        borderRadius: BorderRadius.circular(data.sr(999)),
                        child: _buildFabricatorAvatar(data, bid),
                      ),
                    ),
                    SizedBox(width: data.sx(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  bid.bidderName,
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkText
                                        : const Color(0xFF101828),
                                    fontSize: data.sp(16).clamp(14.0, 16.0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (bid.showVerifiedBadge) ...[
                                SizedBox(width: data.sx(6)),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF00A63E),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: data.sy(4)),
                          Text(
                            bid.companyName,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : const Color(0xFF4A5565),
                              fontSize: data.sp(14).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          SizedBox(height: data.sy(8)),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _openFabricatorProfile(context, bid),
                              borderRadius: BorderRadius.circular(data.sr(999)),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: data.sx(2),
                                  vertical: data.sy(2),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'View Profile',
                                      style: TextStyle(
                                        color: AppColors.primaryGrStart,
                                        fontSize:
                                            data.sp(12).clamp(11.0, 12.0),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: data.sx(4)),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: data.sr(14),
                                      color: AppColors.primaryGrStart,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: data.sx(12)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _statusPill(
                    context: context,
                    data: data,
                    label: statusLabel,
                    isAccepted: isThisAccepted,
                    isRejected: isRejected,
                  ),
                  SizedBox(height: data.sy(10)),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        if (bid.vendorId.isEmpty) {
                          AppMessagePopup.show(
                            context,
                            message:
                                'Chat is unavailable for this bid (missing vendor).',
                          );
                          return;
                        }
                        Navigator.of(context).pushNamed(
                          AppRouter.homeOwnerBidVendorChat,
                          arguments: {
                            'bidProjectId': bidProjectId,
                            'vendorId': bid.vendorId,
                            'peerTitle': bid.bidderName,
                          },
                        );
                      },
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(data.sr(11)),
                        topRight: Radius.circular(data.sr(111)),
                        bottomLeft: Radius.circular(data.sr(111)),
                        bottomRight: Radius.circular(data.sr(111)),
                      ),
                      child: Ink(
                        width: data.sr(47),
                        height: data.sr(47),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(data.sr(11)),
                            topRight: Radius.circular(data.sr(111)),
                            bottomLeft: Radius.circular(data.sr(111)),
                            bottomRight: Radius.circular(data.sr(111)),
                          ),
                        ),
                        child: Center(
                          child: EmbeddedSvgPicture.asset(
                            'assets/images/ChatIcon.svg',
                            width: data.sr(24),
                            height: data.sr(24),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(16)),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _miniMetric(
                        context,
                        data,
                        label: 'Customer Budget',
                        value: bid.yourBudget,
                        valueColor: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(width: data.sx(16)),
                    Expanded(
                      child: _miniMetric(
                        context,
                        data,
                        label: 'Your Quote',
                        value: bid.quotedPrice,
                        valueColor: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(10)),
                Divider(
                  height: 1,
                  color: isDark
                      ? AppColors.darkBorder
                      : Colors.black.withValues(alpha: 0.1),
                ),
                SizedBox(height: data.sy(10)),
                Row(
                  children: [
                    Text(
                      'Difference:',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF4A5565),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      bid.differenceText,
                      style: TextStyle(
                        color: bid.differenceColor,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(12)),
          Text(
            'Proposal:',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF4A5565),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(13)),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.circular(data.sr(10)),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : const Color(0xFFF3F4F6),
              ),
            ),
            child: Text(
              bid.proposal,
              textAlign: TextAlign.justify,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF364153),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Divider(
            height: 1,
            color: isDark
                ? AppColors.darkBorder
                : const Color(0xFFF3F4F6),
            thickness: 0.8,
          ),
          SizedBox(height: data.sy(10)),
          Text(
            bid.submittedText,
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(10)),
          if (isThisAccepted)
            Container(
              width: double.infinity,
              height: data.sy(40).clamp(38.0, 42.0),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5EF),
                borderRadius: BorderRadius.circular(data.sr(8)),
                border: Border.all(color: const Color(0xFF4C8F70)),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: const Color(0xFF4C8F70),
                      size: data.sr(18),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      'Accepted',
                      style: TextStyle(
                        color: const Color(0xFF3F7F62),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (isRejected)
            Container(
              width: double.infinity,
              height: data.sy(40).clamp(38.0, 42.0),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F1),
                borderRadius: BorderRadius.circular(data.sr(8)),
                border: Border.all(color: const Color(0xFFD92D20)),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cancel_outlined,
                      color: const Color(0xFFD92D20),
                      size: data.sr(18),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      'Rejected',
                      style: TextStyle(
                        color: const Color(0xFFB42318),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (!anyAccepted)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: data.sy(40).clamp(38.0, 42.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.circular(data.sr(8)),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(data.sr(8)),
                          onTap: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Accept this bid?'),
                                content: const Text(
                                  'Your marketplace listing will close and other '
                                  'fabricators will no longer be able to bid.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Accept'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true && context.mounted) {
                              await _commitHomeownerBidAcceptance(
                                context: context,
                                bidProjectId: bidProjectId,
                                bid: bid,
                              );
                            }
                          },
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: Colors.white,
                                  size: data.sr(16),
                                ),
                                SizedBox(width: data.sx(8)),
                                Text(
                                  'Accept Bid',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize:
                                        data.sp(14).clamp(12.0, 14.0),
                                    fontWeight: FontWeight.w500,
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
                SizedBox(width: data.sx(10)),
                Expanded(
                  child: SizedBox(
                    height: data.sy(40).clamp(38.0, 42.0),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFD92D20)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                      ),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reject this bid?'),
                            content: const Text(
                              'This bid will be marked as rejected on your list. '
                              'You can still review and accept other proposals.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Reject'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true && context.mounted) {
                          await _commitHomeownerBidRejection(
                            context: context,
                            bidProjectId: bidProjectId,
                            bid: bid,
                          );
                        }
                      },
                      child: Text(
                        'Reject Bid',
                        style: TextStyle(
                          color: const Color(0xFFD92D20),
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _statusPill({
    required BuildContext context,
    required ResponsivePageData data,
    required String label,
    required bool isAccepted,
    required bool isRejected,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipColor = isAccepted
        ? const Color(0xFF4C8F70)
        : isRejected
            ? const Color(0xFFD92D20)
            : const Color(0xFFE17100);
    final chipBg = isAccepted
        ? const Color(0x1A4C8F70)
        : isRejected
            ? const Color(0x1AD92D20)
            : const Color(0x19E17100);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(10),
        vertical: data.sy(3),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : chipBg,
        borderRadius: BorderRadius.circular(data.sr(10)),
        border: Border.all(color: chipColor, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: chipColor,
          fontSize: data.sp(11).clamp(10.0, 12.0),
          fontWeight: FontWeight.w600,
          height: 14 / 11,
        ),
      ),
    );
  }

  Widget _buildFabricatorAvatar(ResponsivePageData data, _BidData bid) {
    return _BidFabricatorAvatar(data: data, bid: bid);
  }

  Widget _avatarFallback(String initials) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _openFabricatorProfile(BuildContext context, _BidData bid) {
    Navigator.of(context).pushNamed(
      AppRouter.homeOwnerFabricatorProfile,
      arguments: {
        'vendorId': bid.vendorId,
        'vendorName': bid.bidderName,
        'companyName': bid.companyName,
        'avatarUrl': bid.avatarUrl,
      },
    );
  }

  String _initialsForName(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final list = parts.toList();
    if (list.isEmpty) return 'F';
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }

  Widget _miniMetric(
    BuildContext context,
    ResponsivePageData data, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: data.sp(16).clamp(14.0, 16.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildNoteCard(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(24)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFF4C8F70), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ).createShader(bounds),
            child: Text(
              'Note:',
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: data.sy(6)),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ).createShader(bounds),
            child: Text(
              'Review each bid carefully. Consider both price and fabricator '
              'rating/experience. Contact fabricators directly if you need '
              'more information before accepting.',
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BidData {
  _BidData({
    required this.responseDocId,
    required this.quotationAmount,
    required this.vendorId,
    required this.bidderName,
    required this.companyName,
    required this.avatarUrl,
    required this.yourBudget,
    required this.quotedPrice,
    required this.differenceText,
    required this.differenceColor,
    required this.proposal,
    required this.submittedText,
    required this.submittedShortText,
    required this.showVerifiedBadge,
    required this.isRejected,
  });

  factory _BidData.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    NumberFormat pkrFmt,
  ) {
    final m = doc.data();
    final vendorId = (m['vendorId'] ?? '').toString().trim();
    final vendorName = (m['vendorName'] ?? '').toString().trim();
    final name = vendorName.isNotEmpty ? vendorName : 'Fabricator';
    final company = (m['companyName'] ??
            m['businessName'] ??
            m['vendorCompany'] ??
            '')
        .toString()
        .trim();
    final companyLine = company.isNotEmpty ? company : '—';
    final avatarUrl = (m['photoUrl'] ??
            m['photoURL'] ??
            m['profileImageUrl'] ??
            m['profileImage'] ??
            m['avatarUrl'] ??
            m['imageUrl'] ??
            '')
        .toString()
        .trim();

    final customerBudget = _bidResponseInt(m['customerBudget']);
    final quote = _bidResponseInt(m['quotationAmount']);

    final savedDiff = m['differenceValue'];
    final savedPct = m['differencePercent'];
    final diffVal = savedDiff is num
        ? savedDiff.round()
        : (quote - customerBudget);
    final diffPct = savedPct is num
        ? savedPct.toDouble()
        : (customerBudget == 0
            ? 0.0
            : (diffVal / customerBudget) * 100);

    final underOrAtBudget = quote <= customerBudget;
    final diffColor =
        underOrAtBudget ? const Color(0xFF00A63E) : const Color(0xFFC2410C);

    final diffText =
        '${pkrFmt.format(diffVal)} PKR (${diffPct.toStringAsFixed(1)}%)';

    final rawProposal = (m['proposalText'] ?? '').toString().trim();
    final proposalText = rawProposal.isNotEmpty
        ? rawProposal
        : 'No proposal description was provided.';

    final verified = m['verifiedFabricator'] == true ||
        m['isVerified'] == true ||
        m['verified'] == true;
    final isRejected =
        (m['homeownerDecision'] ?? '').toString().trim().toLowerCase() ==
            'rejected';

    return _BidData(
      responseDocId: doc.id,
      quotationAmount: quote,
      vendorId: vendorId,
      bidderName: name,
      companyName: companyLine,
      avatarUrl: avatarUrl,
      yourBudget: 'PKR ${pkrFmt.format(customerBudget)}',
      quotedPrice: 'PKR ${pkrFmt.format(quote)}',
      differenceText: diffText,
      differenceColor: diffColor,
      proposal: proposalText,
      submittedText: _bidSubmittedLabel(m['createdAt']),
      submittedShortText: _bidStatusPillLabel(m['createdAt']),
      showVerifiedBadge: verified,
      isRejected: isRejected,
    );
  }

  final String responseDocId;
  final int quotationAmount;
  final String vendorId;
  final String bidderName;
  final String companyName;
  final String avatarUrl;
  final String yourBudget;
  final String quotedPrice;
  final String differenceText;
  final Color differenceColor;
  final String proposal;
  final String submittedText;
  final String submittedShortText;
  final bool showVerifiedBadge;
  final bool isRejected;
}

class _BidFabricatorAvatar extends StatelessWidget {
  const _BidFabricatorAvatar({
    required this.data,
    required this.bid,
  });

  final ResponsivePageData data;
  final _BidData bid;

  @override
  Widget build(BuildContext context) {
    final directUri = bid.avatarUrl.trim();
    if (directUri.isNotEmpty) {
      return _avatarShell(
        data,
        child: FirestoreImage(
          uri: directUri,
          fit: BoxFit.cover,
          width: data.sr(54),
          height: data.sr(54),
          placeholder: _avatarFallback(_initialsForName(bid.bidderName)),
        ),
      );
    }
    if (bid.vendorId.isEmpty) {
      return _avatarShell(
        data,
        child: _avatarFallback(_initialsForName(bid.bidderName)),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('fabricators')
          .doc(bid.vendorId)
          .snapshots(),
      builder: (context, snap) {
        final uri = resolveFirestoreImageUri(snap.data?.data())?.trim() ?? '';
        return _avatarShell(
          data,
          child: uri.isNotEmpty
              ? FirestoreImage(
                  uri: uri,
                  fit: BoxFit.cover,
                  width: data.sr(54),
                  height: data.sr(54),
                  placeholder: _avatarFallback(_initialsForName(bid.bidderName)),
                )
              : _avatarFallback(_initialsForName(bid.bidderName)),
        );
      },
    );
  }

  Widget _avatarShell(ResponsivePageData data, {required Widget child}) {
    return Container(
      width: data.sr(54),
      height: data.sr(54),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF4C8F70), width: 1.5),
      ),
      child: ClipOval(child: child),
    );
  }

  Widget _avatarFallback(String initials) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _initialsForName(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final list = parts.toList();
    if (list.isEmpty) return 'F';
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }
}





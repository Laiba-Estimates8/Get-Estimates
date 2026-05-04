import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_marketplace_estimate_price_card.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bid accepted. This listing is now closed.')),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    final msg = e is StateError && e.message == 'already_accepted'
        ? 'A bid was already accepted for this project.'
        : 'Could not accept bid: $e';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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

class HomeOwnerProjectBidsPage extends StatelessWidget {
  const HomeOwnerProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  /// Match [HomeOwnerBottomNav] outer height (nav strip + system bottom inset).
  /// Using this for the content stack avoids a tall empty band above the bar
  /// that [stackedHomeOwnerNavShellBottomPad] adds for scroll padding on shell tabs.
  static double _navOverlayHeight(BuildContext context, ResponsivePageData data) {
    return data.homeOwnerShellNavOverlayHeight(context);
  }

  static final _pkrFmt = NumberFormat('#,##0', 'en_PK');

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        final bidProjectId =
            RouteArgs.string(RouteArgs.fromContext(context), 'bidProjectId');
        return Stack(
          children: [
            Positioned(
              left: data.sx(16),
              right: data.sx(16),
              top: data.sy(59),
              bottom: _navOverlayHeight(context, data),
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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Material(
                type: MaterialType.transparency,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.projects,
                  useViewPaddingBottomInset: true,
                  onTabSelected: (i) =>
                      HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ResponsivePageData data,
    String? bidProjectId,
  ) {
    if (bidProjectId == null || bidProjectId.isEmpty) {
      return Center(
        child: Text(
          'Open a project from My Projects to view bids.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF8C95A3),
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
            color: const Color(0xFF8C95A3),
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
                color: const Color(0xFF8C95A3),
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
                color: const Color(0xFF8C95A3),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        final scope = (d['scope'] ?? '').toString();
        final payload = bidProjectEstimatePayload(d);
        final amountPkr = bidProjectEstimatedAmountPkr(d);
        final acceptedResponseId =
            (d['acceptedResponseId'] ?? '').toString().trim();

        return ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(bottom: data.sy(20)),
          children: [
            HomeOwnerMarketplaceEstimatePriceCard(
              data: data,
              scope: scope,
              estimatePayload: payload,
              estimatedAmountByApp: amountPkr,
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
                      _buildReceivedBidsHeader(data, 0),
                      SizedBox(height: data.sy(12)),
                      Text(
                        'Could not load bids.\n${rSnap.error}',
                        style: TextStyle(
                          color: const Color(0xFF8C95A3),
                          fontSize: data.sp(13).clamp(12.0, 13.0),
                        ),
                      ),
                      SizedBox(height: data.sy(16)),
                      _buildNoteCard(data),
                    ],
                  );
                }
                if (rSnap.connectionState == ConnectionState.waiting &&
                    rSnap.data == null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReceivedBidsHeader(data, 0),
                      SizedBox(height: data.sy(24)),
                      const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4C8F70),
                        ),
                      ),
                      SizedBox(height: data.sy(16)),
                      _buildNoteCard(data),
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
                    _buildReceivedBidsHeader(data, n),
                    SizedBox(height: data.sy(12)),
                    if (n == 0)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: data.sy(16)),
                        child: Text(
                          'No fabricator bids yet. When vendors submit proposals '
                          'on your listing, they will appear here.',
                          textAlign: TextAlign.left,
                          style: TextStyle(
                            color: const Color(0xFF8C95A3),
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
                    _buildNoteCard(data),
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
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF1F1F39)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: const Color(0xFF1F1F39),
              ),
            ),
          ),
          SizedBox(width: data.sx(10)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Proposals & Bids',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: const Color(0xFF0A0A0A),
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    fontWeight: FontWeight.w600,
                    height: 24 / 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceivedBidsHeader(ResponsivePageData data, int responseCount) {
    final label = responseCount == 1 ? '1 bid' : '$responseCount bids';
    return Row(
      children: [
        Text(
          'Received Bids',
          style: TextStyle(
            color: const Color(0xFF101828),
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
            color: const Color(0x1A7A8391),
            borderRadius: BorderRadius.circular(data.sr(8)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: const Color(0xFF4A5565),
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
    final isThisAccepted =
        acceptedResponseId.isNotEmpty && acceptedResponseId == bid.responseDocId;
    final anyAccepted = acceptedResponseId.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(20)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.1),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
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
                              color: const Color(0xFF101828),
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
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (bid.vendorId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Chat is unavailable for this bid (missing vendor).',
                          ),
                        ),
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
          SizedBox(height: data.sy(16)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(16)),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _miniMetric(
                        data,
                        label: 'Your Budget',
                        value: bid.yourBudget,
                        valueColor: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(width: data.sx(16)),
                    Expanded(
                      child: _miniMetric(
                        data,
                        label: 'Quoted Price',
                        value: bid.quotedPrice,
                        valueColor: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(10)),
                Divider(height: 1, color: Colors.black.withValues(alpha: 0.1)),
                SizedBox(height: data.sy(10)),
                Row(
                  children: [
                    Text(
                      'Difference:',
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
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
              color: const Color(0xFF4A5565),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(13)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(data.sr(10)),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Text(
              bid.proposal,
              textAlign: TextAlign.justify,
              style: TextStyle(
                color: const Color(0xFF364153),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            bid.submittedText,
            style: TextStyle(
              color: const Color(0xFF6A7282),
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
          else if (!anyAccepted)
            SizedBox(
              width: double.infinity,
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
                              fontSize: data.sp(14).clamp(12.0, 14.0),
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
        ],
      ),
    );
  }

  Widget _miniMetric(
    ResponsivePageData data, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF6A7282),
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

  Widget _buildNoteCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(24)),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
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
    required this.yourBudget,
    required this.quotedPrice,
    required this.differenceText,
    required this.differenceColor,
    required this.proposal,
    required this.submittedText,
    required this.showVerifiedBadge,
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

    return _BidData(
      responseDocId: doc.id,
      quotationAmount: quote,
      vendorId: vendorId,
      bidderName: name,
      companyName: companyLine,
      yourBudget: 'PKR ${pkrFmt.format(customerBudget)}',
      quotedPrice: 'PKR ${pkrFmt.format(quote)}',
      differenceText: diffText,
      differenceColor: diffColor,
      proposal: proposalText,
      submittedText: _bidSubmittedLabel(m['createdAt']),
      showVerifiedBadge: verified,
    );
  }

  final String responseDocId;
  final int quotationAmount;
  final String vendorId;
  final String bidderName;
  final String companyName;
  final String yourBudget;
  final String quotedPrice;
  final String differenceText;
  final Color differenceColor;
  final String proposal;
  final String submittedText;
  final bool showVerifiedBadge;
}

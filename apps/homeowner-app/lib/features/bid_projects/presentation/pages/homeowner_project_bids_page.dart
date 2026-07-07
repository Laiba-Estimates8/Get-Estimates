import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/usecases/accept_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/reject_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_project_view_usecase.dart';
import 'package:app/features/bid_projects/presentation/cubit/homeowner_bid_project_bids_cubit.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/features/bid_projects/presentation/widgets/home_owner_marketplace_estimate_price_card.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeOwnerProjectBidsPage extends StatelessWidget {
  const HomeOwnerProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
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
        final bidProjectId = RouteArgs.string(
          RouteArgs.fromContext(context),
          'bidProjectId',
        );
        return BlocProvider(
          create: (_) {
            final cubit = HomeownerBidProjectBidsCubit(
              WatchBidProjectViewUseCase(
                FirestoreHomeownerBidProjectsRepository.instance,
              ),
              AcceptBidUseCase(
                FirestoreHomeownerBidProjectsRepository.instance,
              ),
              RejectBidUseCase(
                FirestoreHomeownerBidProjectsRepository.instance,
              ),
            );
            if (bidProjectId != null && bidProjectId.isNotEmpty) {
              cubit.start(bidProjectId);
            }
            return cubit;
          },
          child: HomeOwnerStackedRouteWithBottomChrome(
            data: data,
            backdrop: isDark
                ? AppColors.darkBackground
                : const Color(0xFFF0F5F3),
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
                  Expanded(child: _buildBody(context, data, bidProjectId)),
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

    return BlocConsumer<
      HomeownerBidProjectBidsCubit,
      HomeownerBidProjectBidsState
    >(
      listener: (context, state) async {
        final message = state.flashMessage;
        if (message != null && message.isNotEmpty) {
          await AppMessagePopup.show(context, message: message);
          if (context.mounted) {
            context
                .read<HomeownerBidProjectBidsCubit>()
                .clearTransientMessages();
          }
          return;
        }
        final error = state.error;
        if (error != null && error.isNotEmpty) {
          await AppMessagePopup.show(context, message: error, isError: true);
          if (context.mounted) {
            context
                .read<HomeownerBidProjectBidsCubit>()
                .clearTransientMessages();
          }
        }
      },
      builder: (context, state) {
        if (state.loading && state.view == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
          );
        }
        if (state.view == null) {
          return Center(
            child: Text(
              state.error?.isNotEmpty == true
                  ? 'Could not load this project.'
                  : 'This listing could not be found.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8C95A3),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        final view = state.view!;
        if (view.project.homeownerId.isNotEmpty &&
            view.project.homeownerId != uid) {
          return Center(
            child: Text(
              'You do not have access to this project.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8C95A3),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        final project = view.project;
        final responses = view.responses;
        final payload = bidProjectEstimatePayload(project.projectData);

        return ListView(
          physics: const ClampingScrollPhysics(),
          padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
            context,
            data,
          ).add(EdgeInsets.only(bottom: data.sy(20))),
          children: [
            HomeOwnerMarketplaceEstimatePriceCard(
              data: data,
              scope: project.scope,
              estimatePayload: payload,
              estimatedAmountByApp: project.estimatedAmountPkr,
              designId: project.designId,
              homeownerId: project.homeownerId,
            ),
            SizedBox(height: data.sy(16)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildReceivedBidsHeader(context, data, responses.length),
                SizedBox(height: data.sy(12)),
                if (responses.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: data.sy(16)),
                    child: Text(
                      'No fabricator bids yet. When vendors submit proposals on your listing, they will appear here.',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF8C95A3),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  )
                else ...[
                  for (var i = 0; i < responses.length; i++) ...[
                    _buildBidCard(
                      context,
                      data,
                      bidProjectId,
                      project.acceptedResponseId,
                      _BidData.fromEntity(responses[i]),
                      isMutating: state.mutating,
                    ),
                    if (i != responses.length - 1)
                      SizedBox(height: data.sy(12)),
                  ],
                ],
                SizedBox(height: data.sy(16)),
                _buildNoteCard(context, data),
              ],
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
    _BidData bid, {
    required bool isMutating,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isThisAccepted =
        acceptedResponseId.isNotEmpty &&
        acceptedResponseId == bid.responseDocId;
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
                                        fontSize: data.sp(12).clamp(11.0, 12.0),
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
            color: isDark ? AppColors.darkBorder : const Color(0xFFF3F4F6),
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
                          onTap: isMutating
                              ? null
                              : () async {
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
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: const Text('Accept'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true && context.mounted) {
                                    await context
                                        .read<HomeownerBidProjectBidsCubit>()
                                        .acceptBid(
                                          bidProjectId: bidProjectId,
                                          response: bid.source,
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
                      onPressed: isMutating
                          ? null
                          : () async {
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
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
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
                                await context
                                    .read<HomeownerBidProjectBidsCubit>()
                                    .rejectBid(
                                      bidProjectId: bidProjectId,
                                      response: bid.source,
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
    required this.source,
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

  factory _BidData.fromEntity(HomeownerBidResponse response) {
    return _BidData(
      source: response,
      responseDocId: response.responseDocId,
      quotationAmount: response.quotationAmount,
      vendorId: response.vendorId,
      bidderName: response.bidderName,
      companyName: response.companyName,
      avatarUrl: response.avatarUrl,
      yourBudget: response.customerBudgetLabel,
      quotedPrice: response.quotedPriceLabel,
      differenceText: response.differenceText,
      differenceColor: Color(response.differenceColorValue),
      proposal: response.proposal,
      submittedText: response.submittedText,
      submittedShortText: response.submittedShortText,
      showVerifiedBadge: response.showVerifiedBadge,
      isRejected: response.isRejected,
    );
  }

  final HomeownerBidResponse source;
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
  const _BidFabricatorAvatar({required this.data, required this.bid});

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
                  placeholder: _avatarFallback(
                    _initialsForName(bid.bidderName),
                  ),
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

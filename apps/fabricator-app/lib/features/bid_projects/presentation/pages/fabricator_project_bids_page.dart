import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/presentation/navigation/open_bid_chat.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

void _openSubmitBidFromListing(
  BuildContext context,
  FabricatorBidProjectListing l,
) {
  context.pushNamed(
    AppRouter.fabricatorSubmitBid,
    extra: SubmitBidRoutePayload(
      projectId: l.bidProjectId,
      customerBudget: l.customerBudgetPkr,
      projectTitle: l.title.replaceAll('\n', ' ').trim(),
    ),
  );
}

String _normalizeListingLabel(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return value.trim();
  return cleaned
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

class FabricatorProjectBidsPage extends StatelessWidget {
  const FabricatorProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return BlocProvider(
      create: (_) => getIt<FabricatorBidFeedCubit>()..start(),
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
          return FabricatorStackedRouteWithBottomChrome(
            backdrop: AppColors.pageBackground(context),
            main: Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(14)),
                  _buildSearchBar(context, data),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child:
                        BlocBuilder<
                          FabricatorBidFeedCubit,
                          FabricatorBidFeedState
                        >(
                          builder: (context, state) {
                            if (state.loading && state.listings.isEmpty) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (state.error != null && state.listings.isEmpty) {
                              return Center(
                                child: Text(
                                  'Could not load listings.\n${state.error}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.mutedFor(context),
                                    fontSize: data.sp(14).clamp(13.0, 14.0),
                                  ),
                                ),
                              );
                            }
                            final listings = state.listings;
                            if (listings.isEmpty) {
                              return _BidsEmptyState(data: data);
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${listings.length} live customer requests',
                                  style: TextStyle(
                                    color: AppColors.mutedFor(context),
                                    fontSize: data.sp(14).clamp(13.0, 14.0),
                                    fontWeight: FontWeight.w400,
                                    height: 20 / 14,
                                  ),
                                ),
                                SizedBox(height: data.sy(14)),
                                Expanded(
                                  child: ListView.separated(
                                    physics: const ClampingScrollPhysics(),
                                    padding:
                                        FabricatorStackedNavLayout.scrollBottomOnly(
                                          context,
                                          data,
                                        ).add(
                                          EdgeInsets.only(bottom: data.sy(12)),
                                        ),
                                    itemCount: listings.length,
                                    separatorBuilder: (_, index) =>
                                        SizedBox(height: data.sy(14)),
                                    itemBuilder: (context, index) {
                                      return _BiddableEstimateCard(
                                        data: data,
                                        listing: listings[index],
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                  ),
                ],
              ),
            ),
            bottom: FabricatorBottomNav(
              data: data,
              activeTab: FabricatorNavTab.bids,
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return Row(children: [
      Expanded(child: FabricatorBackTitleHeaderRow(
        data: data,
        title: 'Bid on Estimates',
        onBack: () => context.goNamed(AppRouter.fabricatorInterface),
      )),
      IconButton(
        tooltip: 'Refresh listings',
        onPressed: () => context.read<FabricatorBidFeedCubit>().start(),
        icon: const Icon(Icons.refresh_rounded),
      ),
    ]);
  }

  Widget _buildSearchBar(BuildContext context, ResponsivePageData data) {
    return Container(
      height: data.sy(49).clamp(47.0, 51.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: data.sr(20).clamp(18.0, 20.0),
            color: AppColors.mutedFor(context),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: Text(
              'Search estimates...',
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Icon(
            Icons.tune_rounded,
            size: data.sr(20).clamp(18.0, 20.0),
            color: AppColors.mutedFor(context),
          ),
        ],
      ),
    );
  }
}

class _BidsEmptyState extends StatelessWidget {
  const _BidsEmptyState({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(data.sr(22)),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: BorderRadius.circular(data.sr(18)),
          border: Border.all(color: AppColors.borderFor(context), width: 0.8),
          boxShadow: [
            BoxShadow(
              color: AppColors.isDark(context)
                  ? const Color(0x14000000)
                  : const Color(0x0A0F172A),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: data.sr(54),
              height: data.sr(54),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(16)),
              ),
              child: Icon(
                Icons.gavel_rounded,
                color: Colors.white,
                size: data.sr(28),
              ),
            ),
            SizedBox(height: data.sy(14)),
            Text(
              'No estimates available for bidding',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: data.sp(18).clamp(16.0, 18.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(8)),
            Text(
              'Fresh customer estimate requests will appear here with the same premium card style as your projects screen.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BiddableEstimateCard extends StatelessWidget {
  const _BiddableEstimateCard({required this.data, required this.listing});

  final ResponsivePageData data;
  final FabricatorBidProjectListing listing;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.surfaceFor(context);
    final border = AppColors.borderFor(context);
    final primaryText = isDark ? AppColors.darkText : const Color(0xFF4A5565);
    final secondaryText = AppColors.mutedFor(context);
    final bodyText = isDark ? AppColors.darkText : const Color(0xFF364153);
    final divider = isDark ? AppColors.darkBorder : const Color(0xFFF3F4F6);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sr(16)),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: border, width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: data.sp(16).clamp(15.0, 16.0),
                        fontWeight: FontWeight.w600,
                        height: 24 / 16,
                      ),
                    ),
                    SizedBox(height: data.sy(2)),
                    Text(
                      listing.customerName,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w400,
                        height: 20 / 14,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _openSubmitBidFromListing(context, listing),
                borderRadius: BorderRadius.circular(data.sr(8)),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(9),
                    vertical: data.sy(3),
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(data.sr(8)),
                    border: Border.all(
                      color: const Color(0xFFE17100),
                      width: 0.7,
                    ),
                  ),
                  child: Text(
                    listing.daysLeftText,
                    style: TextStyle(
                      color: const Color(0xFFE17100),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                      fontWeight: FontWeight.w500,
                      height: 16 / 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: data.sr(16),
                      color: secondaryText,
                    ),
                    SizedBox(width: data.sx(8)),
                    Flexible(
                      child: Text(
                        _normalizeListingLabel(listing.windowsText),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: bodyText,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.straighten_rounded,
                      size: data.sr(16),
                      color: secondaryText,
                    ),
                    SizedBox(width: data.sx(8)),
                    Flexible(
                      child: Text(
                        listing.sizeText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: bodyText,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < listing.tags.length; i++) ...[
                  _TagChip(data: data, text: listing.tags[i]),
                  if (i != listing.tags.length - 1) SizedBox(width: data.sx(8)),
                ],
              ],
            ),
          ),
          SizedBox(height: data.sy(10)),
          Divider(height: 1, color: divider, thickness: 0.8),
          SizedBox(height: data.sy(10)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Budget',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      listing.budgetText,
                      style: TextStyle(
                        color: const Color(0xFF00A63E),
                        fontSize: data.sp(30).clamp(20.0, 22.0),
                        fontWeight: FontWeight.w600,
                        height: 28 / 20,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: data.sr(12),
                        color: secondaryText,
                      ),
                      SizedBox(width: data.sx(4)),
                      Text(
                        listing.postedAgoText,
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: data.sy(6)),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openSubmitBidFromListing(context, listing),
                      borderRadius: BorderRadius.circular(data.sr(8)),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(14),
                            vertical: data.sy(6),
                          ),
                          child: Text(
                            'Bid Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                              fontWeight: FontWeight.w600,
                              height: 16 / 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: data.sx(12)),
                  InkWell(
                    onTap: () {
                      openBidProjectChat(
                        context,
                        bidProjectId: listing.bidProjectId,
                        vendorId: listing.vendorId,
                        peerTitle: listing.customerName,
                      );
                    },
                    borderRadius: BorderRadius.circular(data.sr(111)),
                    child: Container(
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
                        child: SvgPicture.asset(
                          'assets/images/ChatIcon.svg',
                          width: data.sr(24),
                          height: data.sr(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.data, required this.text});

  final ResponsivePageData data;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(21).clamp(20.0, 22.0),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(9),
        vertical: data.sy(2),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(8)),
      ),
      child: Center(
        child: Text(
          _normalizeListingLabel(text),
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w500,
            height: 16 / 12,
          ),
        ),
      ),
    );
  }
}

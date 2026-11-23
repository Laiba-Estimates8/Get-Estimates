import 'fabricator_glass_panel.dart';

import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cubit/fabricator_projects_cubit.dart';
import '../navigation/fabricator_shell_project_navigation.dart';

class FabricatorHomeSectionTitle extends StatelessWidget {
  const FabricatorHomeSectionTitle({
    super.key,
    required this.title,
    required this.onViewAll,
  });
  final String title;
  final VoidCallback onViewAll;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textFor(context),
          ),
        ),
      ),
      TextButton(
        onPressed: onViewAll,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.mutedFor(context),
        ),
        child: const Text('View all', style: TextStyle(fontSize: 12)),
      ),
    ],
  );
}

class FabricatorHomeActions extends StatelessWidget {
  const FabricatorHomeActions({
    super.key,
    required this.onFindLeads,
    required this.onCalculate,
    required this.onGallery,
  });
  final VoidCallback onFindLeads, onCalculate, onGallery;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _action(context, 'fabricator_leads_3d.png', 'Find leads', onFindLeads),
      _action(
        context,
        'fabricator_calculator_3d.png',
        'Calculate',
        onCalculate,
      ),
      _action(
        context,
        'inspiration_gallery_button_icon.svg',
        'Inspiration',
        onGallery,
      ),
    ],
  );
  Widget _action(
    BuildContext context,
    String imageName,
    String label,
    VoidCallback onTap,
  ) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: FabricatorGlassPanel(
        radius: 18,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 5),
            child: Column(
              children: [
                if (imageName.endsWith('.svg'))
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGrGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SvgPicture.asset(
                      'assets/images/$imageName',
                      excludeFromSemantics: true,
                    ),
                  )
                else
                  Image.asset(
                    'assets/images/$imageName',
                    width: 56,
                    height: 56,
                    cacheWidth: 168,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                const SizedBox(height: 9),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textFor(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class FabricatorHomeProjects extends StatelessWidget {
  const FabricatorHomeProjects({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<FabricatorProjectsCubit, FabricatorProjectsState>(
    builder: (context, state) {
      final projects = state.activeProjects
          .where((p) => !p.isSavedProject)
          .take(4)
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FabricatorHomeSectionTitle(
            title: 'Current jobs',
            onViewAll: () async {
              final result = await FabricatorAuthGate.requireAuth(
                context,
                intent: const FabricatorAuthIntent(
                  routeName: AppRouter.fabricatorProjects,
                ),
                title: 'Log in to view projects',
                message: 'Enter your phone number to view saved and active projects.',
              );
              if (!context.mounted ||
                  result != FabricatorAuthRequirementResult.granted) {
                return;
              }
              context.goNamed(AppRouter.fabricatorProjects);
            },
          ),
          if (state.loading && projects.isEmpty)
            const _HomeNotice(message: 'Loading your jobs…', loading: true)
          else if (state.error != null)
            _HomeNotice(
              message: 'Could not refresh jobs',
              onRetry: () => context.read<FabricatorProjectsCubit>().start(),
            )
          else if (projects.isEmpty)
            const _HomeNotice(message: 'Your accepted bids will appear here.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final project in projects)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SizedBox(
                        width: 256,
                        child: FabricatorGlassPanel(
                          radius: 20,
                          tone: FabricatorGlassTone.green,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                project.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.darkText,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    color: AppColors.darkText,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  const Expanded(
                                    child: Text(
                                      'Accepted',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Open project chat',
                                    onPressed: () =>
                                        openFabricatorShellProjectChat(
                                          context,
                                          project: project,
                                          currentUserId: state.currentUserId,
                                        ),
                                    icon: const Icon(
                                      Icons.chat_bubble_outline,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => context.pushNamed(
                                    AppRouter.fabricatorViewSubmittedBid,
                                    extra: SubmitBidRoutePayload(
                                      projectId: project.projectId,
                                      customerBudget: project.customerBudgetPkr,
                                      projectTitle: project.title,
                                      readOnly: true,
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.centerLeft,
                                  ),
                                  child: const Text(
                                    'View bid →',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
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
      );
    },
  );
}

class FabricatorHomeEnquiries extends StatelessWidget {
  const FabricatorHomeEnquiries({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<FabricatorBidFeedCubit, FabricatorBidFeedState>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FabricatorHomeSectionTitle(
              title: 'Available enquiries',
              onViewAll: () =>
                  context.pushNamed(AppRouter.fabricatorProjectBids),
            ),
            if (state.loading && state.listings.isEmpty)
              const _HomeNotice(message: 'Loading enquiries…', loading: true)
            else if (state.error != null)
              _HomeNotice(
                message: 'Could not refresh enquiries',
                onRetry: () => context.read<FabricatorBidFeedCubit>().start(),
              )
            else if (state.listings.isEmpty)
              const _HomeNotice(
                message: 'No open enquiries right now. Check back soon.',
              )
            else
              for (final listing in state.listings.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FabricatorGlassPanel(
                    radius: 16,
                    child: InkWell(
                      onTap: () => context.pushNamed(
                        AppRouter.fabricatorSubmitBid,
                        extra: SubmitBidRoutePayload(
                          projectId: listing.bidProjectId,
                          customerBudget: listing.customerBudgetPkr,
                          projectTitle: listing.title,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceFor(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.request_quote_outlined,
                                color: AppColors.primaryGrStart,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    listing.title.replaceAll('\n', ' '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textFor(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    listing.customerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.mutedFor(context),
                                    ),
                                  ),
                                  if (listing.postedAgoText.isNotEmpty)
                                    Text(
                                      listing.postedAgoText,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.mutedFor(context),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.mutedFor(context),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      );
}

class _HomeNotice extends StatelessWidget {
  const _HomeNotice({
    required this.message,
    this.loading = false,
    this.onRetry,
  });
  final String message;
  final bool loading;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => FabricatorGlassPanel(
    padding: const EdgeInsets.all(18),
    radius: 16,
    child: Column(
      children: [
        if (loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryGrStart,
              ),
            ),
          ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.mutedFor(context)),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/shared/widgets/pending_sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class FabricatorPastProjectsPage extends StatelessWidget {
  const FabricatorPastProjectsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<FabricatorPastProjectsCubit>()..initialize(),
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: AppColors.textFor(context),
        builder: (context, data) {
          return Scaffold(
            backgroundColor: AppColors.pageBackground(context),
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(14),
                  data.sx(16),
                  data.sy(16),
                ),
                child: Column(
                  children: [
                    FabricatorBackTitleHeaderRow(
                      data: data,
                      title: 'Past Projects',
                      foregroundColor: AppColors.textFor(context),
                      onBack: () {
                        if (context.canPop()) {
                          context.pop();
                        }
                      },
                    ),
                    SizedBox(height: data.sy(16)),
                    const PendingSyncBanner(
                      operationType: 'past_project_publish',
                    ),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(data.sx(14)),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceFor(context),
                        borderRadius: BorderRadius.circular(data.sr(18)),
                        border: Border.all(color: AppColors.borderFor(context)),
                      ),
                      child: Text(
                        'Drag projects to arrange the order shown on your profile.',
                        style: GoogleFonts.poppins(
                          color: AppColors.mutedFor(context),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          height: 1.4,
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(14)),
                    Expanded(
                      child:
                          BlocBuilder<
                            FabricatorPastProjectsCubit,
                            FabricatorPastProjectsState
                          >(
                            builder: (context, state) {
                              if (state.loading) {
                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF4C8F70),
                                  ),
                                );
                              }
                              final projects = state.projects;
                              if (projects.isEmpty) {
                                return Center(
                                  child: Text(
                                    'No past projects yet.',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.mutedFor(context),
                                      fontSize: data.sp(14).clamp(12.0, 14.0),
                                    ),
                                  ),
                                );
                              }
                              return ReorderableListView.builder(
                                itemCount: projects.length,
                                buildDefaultDragHandles: false,
                                onReorderItem: (oldIndex, newIndex) {
                                  final reordered =
                                      List<FabricatorPastProject>.from(
                                        projects,
                                      );
                                  final item = reordered.removeAt(oldIndex);
                                  reordered.insert(newIndex, item);
                                  context
                                      .read<FabricatorPastProjectsCubit>()
                                      .reorderProjects(
                                        reordered
                                            .map((project) => project.id)
                                            .toList(growable: false),
                                      );
                                },
                                itemBuilder: (context, index) {
                                  final project = projects[index];
                                  return _PastProjectManageCard(
                                    key: ValueKey(project.id),
                                    project: project,
                                    data: data,
                                    onView: () {
                                      context.pushNamed(
                                        AppRouter.fabricatorPastProjectDetails,
                                        extra:
                                            FabricatorPastProjectRoutePayload(
                                              projectId: project.id,
                                              popRoute: AppRouter
                                                  .fabricatorPastProjects,
                                            ),
                                      );
                                    },
                                    onEdit: () {
                                      context.pushNamed(
                                        AppRouter.fabricatorEditPastProject,
                                        extra:
                                            FabricatorPastProjectRoutePayload(
                                              projectId: project.id,
                                              popRoute: AppRouter
                                                  .fabricatorPastProjects,
                                            ),
                                      );
                                    },
                                    dragHandle: ReorderableDragStartListener(
                                      index: index,
                                      child: Icon(
                                        Icons.drag_indicator_rounded,
                                        color: AppColors.mutedFor(context),
                                        size: data.sr(24),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                    ),
                  ],
                ),
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              backgroundColor: AppColors.primaryGrStart,
              onPressed: () {
                context.pushNamed(AppRouter.fabricatorEditPastProject);
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(
                'Add Project',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PastProjectManageCard extends StatelessWidget {
  const _PastProjectManageCard({
    required super.key,
    required this.project,
    required this.data,
    required this.onView,
    required this.onEdit,
    required this.dragHandle,
  });

  final FabricatorPastProject project;
  final ResponsivePageData data;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final Widget dragHandle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: data.sy(14)),
      padding: EdgeInsets.all(data.sx(12)),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(18)),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: data.sx(98).clamp(90.0, 104.0),
            height: data.sy(92).clamp(88.0, 98.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.elevatedSurfaceFor(context),
                borderRadius: BorderRadius.circular(data.sr(14)),
              ),
              child: PastProjectCoverImage(
                uri: project.coverImageUri,
                borderRadius: BorderRadius.circular(data.sr(14)),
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
                  style: GoogleFonts.poppins(
                    color: AppColors.textFor(context),
                    fontSize: data.sp(14).clamp(13.0, 15.0),
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: data.sy(6)),
                Text(
                  project.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: AppColors.mutedFor(context),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    height: 1.35,
                  ),
                ),
                SizedBox(height: data.sy(8)),
                Wrap(
                  spacing: data.sx(8),
                  runSpacing: data.sy(6),
                  children: [
                    if (project.startedOn.trim().isNotEmpty)
                      _pill(context, 'Started ${project.startedOn}'),
                    if (project.completedOn.trim().isNotEmpty)
                      _pill(context, 'Completed ${project.completedOn}'),
                    _pill(context, 'Estimated ${project.priceLabel}'),
                    _pill(context, '${project.imageCount} images'),
                  ],
                ),
                SizedBox(height: data.sy(10)),
                Row(
                  children: [
                    _actionButton(
                      context: context,
                      label: 'View',
                      onTap: onView,
                      filled: true,
                    ),
                    SizedBox(width: data.sx(8)),
                    _actionButton(
                      context: context,
                      label: 'Edit',
                      onTap: onEdit,
                    ),
                    const Spacer(),
                    dragHandle,
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurfaceFor(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          color: AppColors.mutedFor(context),
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _actionButton({
    required BuildContext context,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: filled
                ? const Color(0xFF4C8F70)
                : AppColors.surfaceFor(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: filled
                  ? const Color(0xFF4C8F70)
                  : AppColors.borderFor(context),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              color: filled ? Colors.white : AppColors.textFor(context),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

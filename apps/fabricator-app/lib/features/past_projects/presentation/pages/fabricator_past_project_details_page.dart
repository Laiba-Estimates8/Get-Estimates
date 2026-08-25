import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class FabricatorPastProjectDetailsPage extends StatelessWidget {
  const FabricatorPastProjectDetailsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final payload = FabricatorPastProjectRoutePayload.fromObject(
      GoRouterState.of(context).extra,
    );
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
                      FabricatorPastProject? project;
                      for (final item in state.projects) {
                        if (item.id == payload.projectId) {
                          project = item;
                          break;
                        }
                      }
                      if (project == null) {
                        return Center(
                          child: Text(
                            'Past project not found.',
                            style: GoogleFonts.poppins(
                              color: AppColors.mutedFor(context),
                            ),
                          ),
                        );
                      }
                      return _DetailsBody(
                        project: project,
                        data: data,
                        payload: payload,
                      );
                    },
                  ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailsBody extends StatefulWidget {
  const _DetailsBody({
    required this.project,
    required this.data,
    required this.payload,
  });

  final FabricatorPastProject project;
  final ResponsivePageData data;
  final FabricatorPastProjectRoutePayload payload;

  @override
  State<_DetailsBody> createState() => _DetailsBodyState();
}

class _DetailsBodyState extends State<_DetailsBody> {
  int _selectedImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final imageUris = project.imageUris;
    final coverUri = imageUris.isEmpty
        ? ''
        : imageUris[_selectedImageIndex.clamp(0, imageUris.length - 1)];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        widget.data.sx(16),
        widget.data.sy(14),
        widget.data.sx(16),
        widget.data.sy(16),
      ),
      child: Column(
        children: [
          FabricatorBackTitleHeaderRow(
            data: widget.data,
            title: 'Past Project Details',
            foregroundColor: AppColors.textFor(context),
            onBack: () {
              if (context.canPop()) {
                context.pop();
                return;
              }
              final popRoute = widget.payload.popRoute;
              if (popRoute != null && popRoute.isNotEmpty) {
                context.goNamed(popRoute);
              }
            },
          ),
          SizedBox(height: widget.data.sy(16)),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: widget.data.sy(240).clamp(220.0, 260.0),
                    decoration: BoxDecoration(
                      color: AppColors.elevatedSurfaceFor(context),
                      borderRadius: BorderRadius.circular(widget.data.sr(22)),
                    ),
                    child: PastProjectCoverImage(
                      uri: coverUri,
                      borderRadius: BorderRadius.circular(widget.data.sr(22)),
                    ),
                  ),
                  if (imageUris.length > 1) ...[
                    SizedBox(height: widget.data.sy(12)),
                    SizedBox(
                      height: widget.data.sy(74),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (context, index) {
                          final selected = index == _selectedImageIndex;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedImageIndex = index),
                            child: Container(
                              width: widget.data.sx(82),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  widget.data.sr(14),
                                ),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFF4C8F70)
                                      : AppColors.borderFor(context),
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: PastProjectCoverImage(
                                uri: imageUris[index],
                                borderRadius: BorderRadius.circular(
                                  widget.data.sr(11),
                                ),
                              ),
                            ),
                          );
                        },
                        separatorBuilder: (context, index) =>
                            SizedBox(width: widget.data.sx(10)),
                        itemCount: imageUris.length,
                      ),
                    ),
                  ],
                  SizedBox(height: widget.data.sy(18)),
                  Text(
                    project.title,
                    style: GoogleFonts.poppins(
                      color: AppColors.textFor(context),
                      fontSize: widget.data.sp(20).clamp(18.0, 22.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: widget.data.sy(8)),
                  Text(
                    project.summary,
                    style: GoogleFonts.poppins(
                      color: AppColors.mutedFor(context),
                      fontSize: widget.data.sp(13).clamp(12.0, 14.0),
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: widget.data.sy(14)),
                  Wrap(
                    spacing: widget.data.sx(8),
                    runSpacing: widget.data.sy(8),
                    children: [
                      if (project.startedOn.trim().isNotEmpty)
                        _InfoChip(text: 'Started ${project.startedOn}'),
                      if (project.completedOn.trim().isNotEmpty)
                        _InfoChip(text: 'Completed ${project.completedOn}'),
                      _InfoChip(text: project.locationLabel),
                      _InfoChip(text: 'Estimated ${project.priceLabel}'),
                      _InfoChip(text: '${project.imageCount} images'),
                    ],
                  ),
                  SizedBox(height: widget.data.sy(18)),
                  Text(
                    'About this project',
                    style: GoogleFonts.poppins(
                      color: AppColors.textFor(context),
                      fontSize: widget.data.sp(16).clamp(14.0, 16.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: widget.data.sy(10)),
                  Text(
                    project.description,
                    style: GoogleFonts.poppins(
                      color: AppColors.textFor(context),
                      fontSize: widget.data.sp(13).clamp(12.0, 14.0),
                      height: 1.55,
                    ),
                  ),
                  SizedBox(height: widget.data.sy(18)),
                  Wrap(
                    spacing: widget.data.sx(8),
                    runSpacing: widget.data.sy(8),
                    children: project.tags
                        .map((tag) => _TagChip(text: _normalizeTag(tag)))
                        .toList(growable: false),
                  ),
                  SizedBox(height: widget.data.sy(24)),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGrStart,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          vertical: widget.data.sy(14),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            widget.data.sr(14),
                          ),
                        ),
                      ),
                      onPressed: () {
                        context.pushNamed(
                          AppRouter.fabricatorEditPastProject,
                          extra: FabricatorPastProjectRoutePayload(
                            projectId: project.id,
                            popRoute: AppRouter.fabricatorPastProjectDetails,
                          ),
                        );
                      },
                      child: Text(
                        'Edit Past Project',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurfaceFor(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          color: AppColors.mutedFor(context),
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(76, 143, 112, 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          color: const Color(0xFF4C8F70),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _normalizeTag(String value) {
  final words = value
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .split(RegExp(r'\s+'))
      .where((item) => item.trim().isNotEmpty)
      .map(
        (word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
      )
      .toList(growable: false);
  return words.join(' ');
}

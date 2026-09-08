import 'package:flutter/material.dart';
import '../../domain/entities/designer_project.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';

class DesignerProjectDetailsPage extends StatefulWidget {
  const DesignerProjectDetailsPage({super.key, required this.project});
  final DesignerProject project;

  @override
  State<DesignerProjectDetailsPage> createState() =>
      _DesignerProjectDetailsPageState();
}

class _DesignerProjectDetailsPageState
    extends State<DesignerProjectDetailsPage> {
  int _imageIndex = 0;
  DesignerProject get project => widget.project;

  void _openPhoto(BuildContext context, String image) {
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SizedBox.expand(
          key: const ValueKey('project-photo-fullscreen'),
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: FirestoreImage(uri: image, fit: BoxFit.contain),
                  ),
                ),
              ),
              Positioned(
                // The app shell removes MediaQuery's top inset; use the window.
                top:
                    View.of(context).viewPadding.top /
                        View.of(context).devicePixelRatio +
                    8,
                right: 8,
                child: IconButton(
                  tooltip: 'Close photo',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.darkText : Colors.black;
    final surface = dark ? AppColors.darkSurface : Colors.white;
    final title = project.title;
    final description = project.description;
    return ResponsivePage(
      designWidth: 375,
      designHeight: 812,
      backgroundColor: dark
          ? AppColors.darkBackground
          : const Color(0xFFF4F7FB),
      builder: (context, layout) => Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 28 + layout.bottomOffset),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(18),
                      ),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: project.images.isEmpty
                            ? ColoredBox(
                                color: surface,
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 48,
                                  color: dark
                                      ? AppColors.darkMutedText
                                      : Colors.grey,
                                ),
                              )
                            : PageView.builder(
                                itemCount: project.images.length,
                                onPageChanged: (index) =>
                                    setState(() => _imageIndex = index),
                                itemBuilder: (context, index) =>
                                    GestureDetector(
                                      onTap: () => _openPhoto(
                                        context,
                                        project.images[index],
                                      ),
                                      child: FirestoreImage(
                                        uri: project.images[index],
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (project.images.length > 1)
                      Center(
                        child: Text(
                          '${_imageIndex + 1} / ${project.images.length}',
                          style: TextStyle(color: ink),
                        ),
                      ),
                    Container(
                      key: const ValueKey('project-details-panel'),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 28),
                          SelectableText(
                            'Project Name: $title',
                            style: TextStyle(
                              color: ink,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Description:',
                            style: TextStyle(
                              color: ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SelectableText(
                            description.isEmpty
                                ? 'No description provided.'
                                : description,
                            style: TextStyle(
                              color: ink,
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                          for (final field in [
                            (project.location, 'Location'),
                            (project.date, 'Completed'),
                            (project.price, 'Budget'),
                          ])
                            if (field.$1.trim().isNotEmpty) ...[
                              const SizedBox(height: 24),
                              Text(
                                '${field.$2}:',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SelectableText(
                                field.$1,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                              ),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: layout.sy(59),
            left: 20,
            right: 20,
            child: HomeOwnerBackTitleHeaderRow(
              data: layout,
              title: '',
              onBack: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

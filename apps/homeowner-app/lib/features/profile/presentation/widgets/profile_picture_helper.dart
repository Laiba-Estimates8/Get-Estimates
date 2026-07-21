import 'dart:ui';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// A custom container that animatedly scales down slightly when pressed
/// to provide a luxury, physical, tactile feel to card items.
class TactileCard extends StatefulWidget {
  const TactileCard({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius,
    this.color,
    this.border,
    this.padding,
    this.margin,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? color;
  final BoxBorder? border;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  State<TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<TactileCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.965,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onTap != null) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails _) {
    if (widget.onTap != null) {
      _controller.reverse();
    }
  }

  void _handleTapCancel() {
    if (widget.onTap != null) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultRadius = BorderRadius.circular(20);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: widget.onTap,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            margin: widget.margin,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: widget.borderRadius ?? defaultRadius,
              border: widget.border,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: widget.borderRadius ?? defaultRadius,
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: widget.padding ?? const EdgeInsets.all(16),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A premium, immersive full-screen viewer for the profile picture
/// supporting pinch-to-zoom, double-tap zoom, and swipe-down-to-dismiss.
class FullscreenPhotoViewer extends StatefulWidget {
  const FullscreenPhotoViewer({
    super.key,
    required this.photoUrl,
    required this.placeholder,
    required this.heroTag,
  });

  final String photoUrl;
  final Widget placeholder;
  final String heroTag;

  static void show(
    BuildContext context, {
    required String photoUrl,
    required Widget placeholder,
    required String heroTag,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) {
          return FullscreenPhotoViewer(
            photoUrl: photoUrl,
            placeholder: placeholder,
            heroTag: heroTag,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.9),
      ),
    );
  }

  @override
  State<FullscreenPhotoViewer> createState() => _FullscreenPhotoViewerState();
}

class _FullscreenPhotoViewerState extends State<FullscreenPhotoViewer> {
  final TransformationController _transformationController =
      TransformationController();
  TapDownDetails? _doubleTapDetails;
  double _dragOffset = 0.0;

  void _handleDoubleTap() {
    if (_transformationController.value != Matrix4.identity()) {
      _transformationController.value = Matrix4.identity();
    } else {
      final position = _doubleTapDetails!.localPosition;
      _transformationController.value = Matrix4.identity()
        ..translateByDouble(-position.dx * 1.5, -position.dy * 1.5, 0, 1)
        ..scaleByDouble(2.5, 2.5, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(
        alpha: (0.95 - (_dragOffset.abs() / 1500)).clamp(0.4, 0.95),
      ),
      body: Stack(
        children: [
          // Drag-to-dismiss and double-tap zoom area
          GestureDetector(
            onVerticalDragUpdate: (details) {
              setState(() {
                _dragOffset += details.primaryDelta ?? 0.0;
              });
            },
            onVerticalDragEnd: (details) {
              if (_dragOffset.abs() > 100 ||
                  (details.primaryVelocity ?? 0) > 800) {
                Navigator.of(context).pop();
              } else {
                setState(() {
                  _dragOffset = 0.0;
                });
              }
            },
            onDoubleTapDown: (details) => _doubleTapDetails = details,
            onDoubleTap: _handleDoubleTap,
            child: Transform.translate(
              offset: Offset(0, _dragOffset),
              child: Center(
                child: Hero(
                  tag: widget.heroTag,
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: widget.photoUrl.trim().isNotEmpty
                        ? Image.network(
                            widget.photoUrl,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return widget.placeholder;
                            },
                            errorBuilder: (context, error, stackTrace) =>
                                widget.placeholder,
                          )
                        : widget.placeholder,
                  ),
                ),
              ),
            ),
          ),
          // Elegant top close button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 20,
            child: SafeArea(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.15),
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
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
}

/// A beautiful frosted glass Bottom Sheet displaying actions for the profile picture.
class ProfilePictureActionsDialog extends StatelessWidget {
  const ProfilePictureActionsDialog({
    super.key,
    required this.photoUrl,
    required this.placeholder,
    required this.heroTag,
    required this.onSelectSource,
    required this.onRemove,
  });

  final String photoUrl;
  final Widget placeholder;
  final String heroTag;
  final Function(ImageSource source) onSelectSource;
  final VoidCallback? onRemove;

  static void show(
    BuildContext context, {
    required String photoUrl,
    required Widget placeholder,
    required String heroTag,
    required Function(ImageSource source) onSelectSource,
    required VoidCallback? onRemove,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      isScrollControlled: true,
      builder: (context) {
        return ProfilePictureActionsDialog(
          photoUrl: photoUrl,
          placeholder: placeholder,
          heroTag: heroTag,
          onSelectSource: onSelectSource,
          onRemove: onRemove,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final responsive = ResponsivePageData.fromConstraints(
      context,
      BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width,
        maxHeight: MediaQuery.of(context).size.height,
      ),
      designWidth: 375.0,
      designHeight: 812.0,
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface.withValues(alpha: 0.88)
                : const Color.fromRGBO(255, 255, 255, 0.85),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.05),
              width: 1.5,
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            responsive.sx(20),
            responsive.sy(14),
            responsive.sx(20),
            responsive.sy(36) + MediaQuery.of(context).viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bottom sheet drag handle
              Container(
                width: responsive.sx(40),
                height: 5,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              SizedBox(height: responsive.sy(22)),

              // Avatar preview
              Hero(
                tag: heroTag,
                child: Container(
                  width: responsive.sr(92),
                  height: responsive.sr(92),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryGrStart.withValues(alpha: 0.15),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                    border: Border.all(
                      color: AppColors.primaryGrStart,
                      width: 2.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: placeholder,
                ),
              ),
              SizedBox(height: responsive.sy(24)),

              // Menu action cards
              TactileCard(
                color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.sx(16),
                  vertical: responsive.sy(12),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  FullscreenPhotoViewer.show(
                    context,
                    photoUrl: photoUrl,
                    placeholder: placeholder,
                    heroTag: heroTag,
                  );
                },
                child: Row(
                  children: [
                    _buildIconContainer(
                      responsive: responsive,
                      icon: Icons.visibility_outlined,
                      color: isDark
                          ? Colors.tealAccent.shade700
                          : AppColors.primaryGrStart,
                    ),
                    SizedBox(width: responsive.sx(16)),
                    Text(
                      'View Profile Picture',
                      style: TextStyle(
                        fontSize: responsive.sp(14.5),
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkText : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: responsive.sy(12)),

              TactileCard(
                color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.sx(16),
                  vertical: responsive.sy(12),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectSource(ImageSource.gallery);
                },
                child: Row(
                  children: [
                    _buildIconContainer(
                      responsive: responsive,
                      icon: Icons.photo_library_outlined,
                      color: Colors.blueAccent,
                    ),
                    SizedBox(width: responsive.sx(16)),
                    Text(
                      'Choose from Gallery',
                      style: TextStyle(
                        fontSize: responsive.sp(14.5),
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkText : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: responsive.sy(12)),

              TactileCard(
                color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.sx(16),
                  vertical: responsive.sy(12),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectSource(ImageSource.camera);
                },
                child: Row(
                  children: [
                    _buildIconContainer(
                      responsive: responsive,
                      icon: Icons.camera_alt_outlined,
                      color: Colors.purpleAccent,
                    ),
                    SizedBox(width: responsive.sx(16)),
                    Text(
                      'Take a Photo',
                      style: TextStyle(
                        fontSize: responsive.sp(14.5),
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkText : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              if (photoUrl.trim().isNotEmpty && onRemove != null) ...[
                SizedBox(height: responsive.sy(12)),
                TactileCard(
                  color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: responsive.sx(16),
                    vertical: responsive.sy(12),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    onRemove!();
                  },
                  child: Row(
                    children: [
                      _buildIconContainer(
                        responsive: responsive,
                        icon: Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                      SizedBox(width: responsive.sx(16)),
                      Text(
                        'Remove Profile Picture',
                        style: TextStyle(
                          fontSize: responsive.sp(14.5),
                          fontWeight: FontWeight.w600,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconContainer({
    required ResponsivePageData responsive,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: responsive.sr(36),
      height: responsive.sr(36),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: responsive.sr(18)),
    );
  }
}

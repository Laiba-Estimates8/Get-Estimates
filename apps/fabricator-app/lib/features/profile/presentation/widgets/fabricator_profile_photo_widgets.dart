import 'dart:async';
import 'dart:io';

import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter/material.dart';

class FabricatorProfileAvatarImage extends StatelessWidget {
  const FabricatorProfileAvatarImage({
    super.key,
    required this.initials,
    this.imageUrl = '',
    this.localImagePath,
    this.size = 120,
    this.backgroundColor = const Color(0xFFF2F3F4),
    this.textColor = const Color(0xFF7A8391),
    this.placeholderIconColor = const Color(0xFF7A8391),
  });

  final String initials;
  final String imageUrl;
  final String? localImagePath;
  final double size;
  final Color backgroundColor;
  final Color textColor;
  final Color placeholderIconColor;

  @override
  Widget build(BuildContext context) {
    final localPath = localImagePath?.trim() ?? '';
    final remoteUrl = imageUrl.trim();
    if (localPath.isNotEmpty) {
      return _circleFrame(
        child: Image.file(
          File(localPath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _placeholder(size: size),
        ),
      );
    }
    if (remoteUrl.isNotEmpty) {
      return _circleFrame(
        child: FirestoreImage(
          uri: remoteUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: _placeholder(size: size),
        ),
      );
    }
    return _circleFrame(child: _placeholder(size: size));
  }

  Widget _placeholder({required double size}) {
    return ColoredBox(
      color: backgroundColor,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: initials.trim().isEmpty
              ? Icon(
                  Icons.person_rounded,
                  size: size * 0.42,
                  color: placeholderIconColor,
                )
              : Text(
                  initials,
                  style: TextStyle(
                    color: textColor,
                    fontSize: size * 0.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _circleFrame({required Widget child}) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(child: child),
    );
  }
}

Future<void> showFabricatorProfilePhotoViewer(
  BuildContext context, {
  required String title,
  required String initials,
  String imageUrl = '',
  String? localImagePath,
  String? primaryActionLabel,
  FutureOr<void> Function()? onPrimaryAction,
  String? secondaryActionLabel,
  FutureOr<void> Function()? onSecondaryAction,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Profile photo preview',
    barrierColor: Colors.black.withValues(alpha: 0.92),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) {
      return _FabricatorProfilePhotoViewerDialog(
        title: title,
        initials: initials,
        imageUrl: imageUrl,
        localImagePath: localImagePath,
        primaryActionLabel: primaryActionLabel,
        onPrimaryAction: onPrimaryAction,
        secondaryActionLabel: secondaryActionLabel,
        onSecondaryAction: onSecondaryAction,
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

class _FabricatorProfilePhotoViewerDialog extends StatelessWidget {
  const _FabricatorProfilePhotoViewerDialog({
    required this.title,
    required this.initials,
    required this.imageUrl,
    required this.localImagePath,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    required this.secondaryActionLabel,
    required this.onSecondaryAction,
  });

  final String title;
  final String initials;
  final String imageUrl;
  final String? localImagePath;
  final String? primaryActionLabel;
  final FutureOr<void> Function()? onPrimaryAction;
  final String? secondaryActionLabel;
  final FutureOr<void> Function()? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const Spacer(),
              Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 28,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: FabricatorProfileAvatarImage(
                      initials: initials,
                      imageUrl: imageUrl,
                      localImagePath: localImagePath,
                      size: 320,
                      backgroundColor: const Color(0xFF1D2430),
                      textColor: Colors.white,
                      placeholderIconColor: const Color(0xFFD0D7DE),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (_hasAnyAction)
                Row(
                  children: [
                    if (_hasSecondaryAction)
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFE35D5B),
                              side: const BorderSide(color: Color(0x66FFFFFF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () async {
                              Navigator.of(context).pop();
                              await onSecondaryAction!.call();
                            },
                            child: Text(
                              secondaryActionLabel!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_hasSecondaryAction && _hasPrimaryAction)
                      const SizedBox(width: 12),
                    if (_hasPrimaryAction)
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF121212),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () async {
                              Navigator.of(context).pop();
                              await onPrimaryAction!.call();
                            },
                            child: Text(
                              primaryActionLabel!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasPrimaryAction =>
      primaryActionLabel != null &&
      primaryActionLabel!.trim().isNotEmpty &&
      onPrimaryAction != null;

  bool get _hasSecondaryAction =>
      secondaryActionLabel != null &&
      secondaryActionLabel!.trim().isNotEmpty &&
      onSecondaryAction != null;

  bool get _hasAnyAction => _hasPrimaryAction || _hasSecondaryAction;
}

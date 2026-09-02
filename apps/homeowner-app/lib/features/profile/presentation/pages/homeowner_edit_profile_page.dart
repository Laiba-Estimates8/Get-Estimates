import 'dart:io';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_edit_profile_cubit.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class HomeownerEditProfilePage extends StatelessWidget {
  const HomeownerEditProfilePage({super.key, this.repository});

  final HomeownerProfileRepositoryContract? repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          HomeownerEditProfileCubit(repository ?? HomeownerProfileRepository())
            ..load(),
      child: const _HomeownerEditProfileView(),
    );
  }
}

class _HomeownerEditProfileView extends StatefulWidget {
  const _HomeownerEditProfileView();

  @override
  State<_HomeownerEditProfileView> createState() =>
      _HomeownerEditProfileViewState();
}

class _HomeownerEditProfileViewState extends State<_HomeownerEditProfileView> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  String? _loadedProfileSignature;
  String? _pendingProfileImagePath;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _seedProfile(HomeownerProfileData? profile) {
    if (profile == null) {
      return;
    }
    final signature =
        '${profile.name}|${profile.phoneNumber}|${profile.city}|${profile.photoUrl}';
    if (_loadedProfileSignature == signature) {
      return;
    }
    _loadedProfileSignature = signature;
    _nameController.text = profile.name;
    _phoneController.text = profile.phoneNumber;
    _cityController.text = profile.city;
  }

  String get _initials {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return 'U';
    }
    final parts = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return 'U';
    }
    final first = parts.first.substring(0, 1).toUpperCase();
    if (parts.length == 1) {
      return first;
    }
    return '$first${parts.last.substring(0, 1).toUpperCase()}';
  }

  Future<void> _pickProfilePhoto() async {
    final picked = await _picker.pickImage(
      imageQuality: 90,
      maxWidth: 1800,
      source: ImageSource.gallery,
    );
    if (!mounted || picked == null || picked.path.trim().isEmpty) {
      return;
    }
    setState(() {
      _pendingProfileImagePath = picked.path.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocListener<HomeownerEditProfileCubit, HomeownerEditProfileState>(
      listener: (context, state) async {
        _seedProfile(state.profile);
        if (state.error != null && state.error!.isNotEmpty) {
          if (!mounted) return;
          await AppMessagePopup.show(
            context,
            message: state.error!,
            isError: true,
          );
        }
        if (state.saved) {
          if (!mounted) return;
          setState(() {
            _pendingProfileImagePath = null;
          });
          // ignore: use_build_context_synchronously
          AppSuccessFeedback.show(context, 'Saved successfully.');
          // ignore: use_build_context_synchronously
          Navigator.of(context).maybePop();
        }
      },
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        statusBarForegroundColor: Colors.white,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F1914), Color(0xFF1B5A40)],
                )
              : const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                ),
        ),
        builder: (context, data) {
          final contentWidth = homeOwnerConstrainedContentWidth(
            data,
            phoneWidthFactor: 0.9,
            tabletWidthFactor: 0.72,
            minWidth: 320.0,
            maxWidth: 620.0,
          );
          final horizontalInset = ((data.width - contentWidth) / 2).clamp(
            16.0,
            72.0,
          );
          return BlocBuilder<
            HomeownerEditProfileCubit,
            HomeownerEditProfileState
          >(
            builder: (context, state) {
              _seedProfile(state.profile);
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalInset,
                  data.sy(59),
                  horizontalInset,
                  data.bottomOffset + 28,
                ),
                child: Column(
                  children: [
                    HomeOwnerBackTitleHeaderRow(
                      data: data,
                      title: 'Edit Profile',
                      foregroundColor: Colors.white,
                      onBack: () {
                        HomeownerLogger.uiAction(
                          'profile_edit_back_pressed',
                          <String, Object?>{
                            'feature': 'profile',
                            'route': AppRouter.homeOwnerEditProfile,
                            'traceId': HomeownerLogger.activeTraceId,
                          },
                        );
                        Navigator.of(context).maybePop();
                      },
                    ),
                    SizedBox(height: data.sy(28)),
                    Container(
                      width: contentWidth,
                      padding: EdgeInsets.all(data.sx(18)),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(22)),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : const Color(0xFFD7D7D7),
                        ),
                      ),
                      child: state.loading
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF4C8F70),
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Material(
                                        color: Colors.transparent,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          onTap: state.saving
                                              ? null
                                              : _pickProfilePhoto,
                                          customBorder: const CircleBorder(),
                                          child: Container(
                                            width: data
                                                .sr(116)
                                                .clamp(104.0, 120.0),
                                            height: data
                                                .sr(116)
                                                .clamp(104.0, 120.0),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppColors
                                                        .darkSurfaceElevated
                                                  : const Color(0xFFF7FAF8),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: isDark
                                                    ? AppColors.darkBorder
                                                    : const Color(0xFFE0E5E2),
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Padding(
                                              padding: EdgeInsets.all(
                                                data.sr(6),
                                              ),
                                              child: ClipOval(
                                                child: _ProfileAvatarPreview(
                                                  initials: _initials,
                                                  photoUrl:
                                                      state.profile?.photoUrl ??
                                                      '',
                                                  localImagePath:
                                                      _pendingProfileImagePath,
                                                  isDark: isDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 4,
                                        bottom: 2,
                                        child: Material(
                                          color: Colors.white,
                                          shape: const CircleBorder(),
                                          elevation: 2,
                                          child: InkWell(
                                            onTap: state.saving
                                                ? null
                                                : _pickProfilePhoto,
                                            customBorder: const CircleBorder(),
                                            child: SizedBox(
                                              width: data.sr(34),
                                              height: data.sr(34),
                                              child: const Icon(
                                                Icons.camera_alt_outlined,
                                                size: 18,
                                                color: Color(0xFF121212),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Profile details',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkText
                                        : const Color(0xFF252233),
                                    fontWeight: FontWeight.w700,
                                    fontSize: data.sp(22).clamp(18.0, 22.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                Text(
                                  'Phone number changes are locked for now while OTP-only sign-in rolls out.',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF6E7580),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(24)),
                                _ProfileField(
                                  data: data,
                                  label: 'Full name',
                                  controller: _nameController,
                                  enabled: true,
                                  icon: Icons.person_outline,
                                ),
                                SizedBox(height: data.sy(22)),
                                _ProfileField(
                                  data: data,
                                  label: 'Phone number',
                                  controller: _phoneController,
                                  enabled: false,
                                  icon: Icons.phone_outlined,
                                ),
                                SizedBox(height: data.sy(22)),
                                _ProfileField(
                                  data: data,
                                  label: 'City',
                                  controller: _cityController,
                                  enabled: false,
                                  icon: Icons.location_city_outlined,
                                  hintText: 'Enter your city',
                                ),
                                SizedBox(height: data.sy(28)),
                                SizedBox(
                                  width: double.infinity,
                                  height: data.sy(52).clamp(46.0, 52.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF4C8F70),
                                          Color(0xFF3A7057),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        data.sr(14),
                                      ),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                        onTap: state.saving
                                            ? null
                                            : () {
                                                HomeownerLogger.uiAction(
                                                  'profile_edit_save_tap',
                                                  <String, Object?>{
                                                    'feature': 'profile',
                                                    'route': AppRouter
                                                        .homeOwnerEditProfile,
                                                    'traceId': HomeownerLogger
                                                        .activeTraceId,
                                                  },
                                                );
                                                context
                                                    .read<
                                                      HomeownerEditProfileCubit
                                                    >()
                                                    .save(
                                                      _nameController.text,
                                                      _cityController.text,
                                                      pendingProfileImagePath:
                                                          _pendingProfileImagePath,
                                                    );
                                              },
                                        child: Center(
                                          child: state.saving
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                        color: Colors.white,
                                                        strokeWidth: 2.5,
                                                      ),
                                                )
                                              : Text(
                                                  'Save Changes',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: data
                                                        .sp(14)
                                                        .clamp(12.0, 14.0),
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.data,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.icon,
    this.hintText,
  });

  final ResponsivePageData data;
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final IconData icon;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        TextField(
          controller: controller,
          enabled: enabled,
          decoration: InputDecoration(
            filled: true,
            hintText: hintText,
            fillColor: enabled
                ? (isDark
                      ? Colors.white.withValues(alpha: 0.03)
                      : const Color(0xFFF7FAF8))
                : (isDark
                      ? Colors.white.withValues(alpha: 0.02)
                      : const Color(0xFFF2F4F3)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFE0E5E2),
              ),
            ),
            prefixIcon: Icon(
              icon,
              size: data.sr(18),
              color: isDark ? AppColors.darkMutedText : const Color(0xFF647067),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileAvatarPreview extends StatelessWidget {
  const _ProfileAvatarPreview({
    required this.initials,
    required this.photoUrl,
    required this.localImagePath,
    required this.isDark,
  });

  final String initials;
  final String photoUrl;
  final String? localImagePath;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final localPath = localImagePath?.trim() ?? '';
    if (localPath.isNotEmpty) {
      return Image.file(File(localPath), fit: BoxFit.contain);
    }
    if (photoUrl.trim().isNotEmpty) {
      return FirestoreImage(
        uri: photoUrl,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        placeholder: _initialsFallback(),
      );
    }
    return _initialsFallback();
  }

  Widget _initialsFallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 28,
          ),
        ),
      ),
    );
  }
}

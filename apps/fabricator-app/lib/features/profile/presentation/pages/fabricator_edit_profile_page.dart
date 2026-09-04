import 'package:app/core/di/injector.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_completion.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:app/features/profile/presentation/widgets/fabricator_profile_photo_widgets.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/shared/widgets/app_status_snackbar.dart';
import 'package:app/shared/constants/pakistan_cities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class FabricatorEditProfilePage extends StatefulWidget {
  const FabricatorEditProfilePage({super.key, this.isDesigner = false});
  final bool isDesigner;

  @override
  State<FabricatorEditProfilePage> createState() =>
      _FabricatorEditProfilePageState();
}

class _FabricatorEditProfilePageState extends State<FabricatorEditProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _aboutController;
  final _specialtyController = TextEditingController();
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _retypePasswordController;

  bool _obscureCurrent = true;
  String? _selectedCity;
  String? _loadedProfileId;
  String? _pendingProfileImagePath;
  bool _pendingPhotoRemoval = false;
  bool _photoActionInFlight = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _aboutController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _retypePasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _aboutController.dispose();
    _specialtyController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _retypePasswordController.dispose();
    super.dispose();
  }

  void _applyProfile(FabricatorProfile? profile) {
    if (profile == null || _loadedProfileId == profile.userId) {
      return;
    }
    _loadedProfileId = profile.userId;
    _nameController.text = profile.fullName;
    _phoneController.text = profile.phoneNumber;
    _emailController.text = profile.email;
    _aboutController.text = profile.about;
    _specialtyController.text = profile.designerSpecialty;
    _selectedCity = profile.city.trim().isEmpty ? null : profile.city.trim();
  }

  String get _initials {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return 'U';
    }
    final parts = name.split(RegExp(r'\s+'));
    var initials = '';
    if (parts.isNotEmpty && parts.first.isNotEmpty) {
      initials += parts.first[0].toUpperCase();
    }
    if (parts.length > 1 && parts.last.isNotEmpty) {
      initials += parts.last[0].toUpperCase();
    }
    return initials.isEmpty ? 'U' : initials;
  }

  Future<void> _handleSave(BuildContext context) {
    return context.read<EditProfileCubit>().save(
      UpdateFabricatorProfileInput(
        isDesigner: widget.isDesigner,
        designerSpecialty: _specialtyController.text.trim(),
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        about: _aboutController.text.trim(),
        city: (_selectedCity ?? '').trim(),
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text.trim(),
        confirmPassword: _retypePasswordController.text.trim(),
      ),
    );
  }

  String _resolvedProfileImageUrl(FabricatorProfile? profile) {
    if (_pendingPhotoRemoval || (_pendingProfileImagePath ?? '').isNotEmpty) {
      return '';
    }
    return profile?.profileImageUrl ?? '';
  }

  bool _hasVisibleProfileImage(FabricatorProfile? profile) {
    if ((_pendingProfileImagePath ?? '').isNotEmpty) {
      return true;
    }
    if (_pendingPhotoRemoval) {
      return false;
    }
    return (profile?.profileImageUrl ?? '').trim().isNotEmpty;
  }

  Future<void> _pickProfilePhoto(BuildContext actionContext) async {
    final picked = await _picker.pickImage(
      imageQuality: 90,
      maxWidth: 1800,
      source: ImageSource.gallery,
    );
    if (picked == null || picked.path.trim().isEmpty || !mounted) {
      return;
    }
    if (!actionContext.mounted) {
      return;
    }
    setState(() {
      _pendingProfileImagePath = picked.path.trim();
      _pendingPhotoRemoval = false;
      _photoActionInFlight = true;
    });
    AppStatusSnackBar.showLoading(
      actionContext,
      message: 'Uploading profile photo...',
    );
    await actionContext.read<EditProfileCubit>().updatePhoto(
      picked.path.trim(),
    );
  }

  Future<void> _removeProfilePhoto(BuildContext actionContext) async {
    if (!mounted) {
      return;
    }
    final confirmed = await AppMessagePopup.confirm(
      actionContext,
      title: 'Remove photo?',
      message: 'Your profile photo will be removed immediately.',
      confirmLabel: 'Remove',
      cancelLabel: 'Cancel',
      isDestructive: true,
    );
    if (!confirmed || !mounted || !actionContext.mounted) {
      return;
    }
    setState(() {
      _pendingProfileImagePath = null;
      _pendingPhotoRemoval = true;
      _photoActionInFlight = true;
    });
    AppStatusSnackBar.showLoading(
      actionContext,
      message: 'Removing profile photo...',
    );
    await actionContext.read<EditProfileCubit>().removePhoto();
  }

  Future<void> _openPhotoPreview(
    BuildContext actionContext,
    FabricatorProfile? profile,
  ) {
    return showFabricatorProfilePhotoViewer(
      actionContext,
      title: 'Profile Photo',
      initials: _initials,
      imageUrl: _resolvedProfileImageUrl(profile),
      primaryActionLabel: 'Update Photo',
      onPrimaryAction: () => _pickProfilePhoto(actionContext),
      secondaryActionLabel: _hasVisibleProfileImage(profile)
          ? 'Remove Photo'
          : null,
      onSecondaryAction: _hasVisibleProfileImage(profile)
          ? () => _removeProfilePhoto(actionContext)
          : null,
    );
  }

  FabricatorProfileCompletion _profileCompletion(
    FabricatorProfile? profile, {
    required int pastProjectsCount,
    required bool hasPaidSubscription,
  }) {
    return FabricatorProfileCompletion(
      hasAccount: (profile?.userId.trim() ?? '').isNotEmpty,
      isVerified: profile?.isVerified ?? false,
      pastProjectsCount: pastProjectsCount,
      hasPaidSubscription: hasPaidSubscription,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<EditProfileCubit>()..initialize()),
        BlocProvider(
          create: (_) => getIt<FabricatorPastProjectsCubit>()..initialize(),
        ),
        BlocProvider(
          create: (_) => getIt<FabricatorSubscriptionCubit>()..start(),
        ),
      ],
      child: BlocConsumer<EditProfileCubit, EditProfileState>(
        listener: (context, state) async {
          _applyProfile(state.profile);
          final error = state.error;
          if (error != null && error.isNotEmpty) {
            if (_photoActionInFlight && mounted) {
              setState(() {
                _pendingProfileImagePath = null;
                _pendingPhotoRemoval = false;
                _photoActionInFlight = false;
              });
            }
            AppStatusSnackBar.show(
              context,
              message: error,
              type: AppStatusSnackBarType.error,
            );
          }
          final successAction = state.successAction;
          if (successAction != null && context.mounted) {
            context.read<EditProfileCubit>().clearSuccessAction();
            _currentPasswordController.clear();
            _newPasswordController.clear();
            _retypePasswordController.clear();
            if (mounted) {
              setState(() {
                _pendingProfileImagePath = null;
                _pendingPhotoRemoval = false;
                _photoActionInFlight = false;
              });
            }
            final successMessage = switch (successAction) {
              EditProfileSuccessAction.updatePhoto =>
                'Profile photo updated successfully.',
              EditProfileSuccessAction.removePhoto =>
                'Profile photo removed successfully.',
              EditProfileSuccessAction.saveProfile => 'Saved successfully.',
            };
            AppStatusSnackBar.show(
              context,
              message: successMessage,
              type: AppStatusSnackBarType.success,
            );
            if (successAction == EditProfileSuccessAction.saveProfile &&
                context.mounted &&
                context.canPop()) {
              context.pop();
            }
          }
        },
        builder: (context, state) {
          final projectsState = context
              .watch<FabricatorPastProjectsCubit>()
              .state;
          final subscriptionState = context
              .watch<FabricatorSubscriptionCubit>()
              .state;
          final profile = state.profile;
          final profileCompletion = _profileCompletion(
            profile,
            pastProjectsCount: projectsState.loading
                ? 0
                : projectsState.projects.length,
            hasPaidSubscription: FabricatorProfileCompletion.isPaidSubscription(
              subscriptionState.viewData?.subscription,
            ),
          );
          final hasPasswordProvider = profile?.hasPasswordProvider ?? false;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return ResponsivePage(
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
              final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
              final isKeyboardOpen = keyboardInset > 0;
              return Scaffold(
                backgroundColor: Colors.transparent,
                body: Stack(
                  children: [
                    Positioned(
                      top: data.sy(-8),
                      left: 0,
                      child: Container(
                        width: data.width,
                        height: data.sy(445),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.1105, 1],
                            colors: [
                              Color.fromRGBO(0, 0, 0, 0.5),
                              Color.fromRGBO(0, 0, 0, 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        data.sx(16),
                        data.sy(59),
                        data.sx(16),
                        isKeyboardOpen
                            ? keyboardInset + data.sy(24)
                            : data.fabricatorBottomNavOuterHeight + data.sy(88),
                      ),
                      child: Column(
                        children: [
                          _buildTopBar(context, data),
                          SizedBox(height: data.sy(34)),
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: double.infinity,
                                margin: EdgeInsets.only(top: data.sy(66)),
                                padding: EdgeInsets.fromLTRB(
                                  data.sx(22),
                                  data.sy(66),
                                  data.sx(22),
                                  data.sy(36),
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSurface
                                      : const Color.fromRGBO(
                                          255,
                                          255,
                                          255,
                                          0.85,
                                        ),
                                  borderRadius: BorderRadius.circular(
                                    data.sr(25),
                                  ),
                                ),
                                child: state.loading
                                    ? Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: data.sy(48),
                                        ),
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            color: Color(0xFF4C8F70),
                                            strokeWidth: 2.5,
                                          ),
                                        ),
                                      )
                                    : Column(
                                        children: [
                                          SizedBox(height: data.sy(25)),
                                          _profileCompletionCard(
                                            context: context,
                                            data: data,
                                            profileCompletion:
                                                profileCompletion,
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          _editableField(
                                            context: context,
                                            data: data,
                                            label: 'Your name',
                                            icon: Icons.person_outline,
                                            controller: _nameController,
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          _editableField(
                                            context: context,
                                            data: data,
                                            label: 'Phone number',
                                            icon: Icons.phone_android_outlined,
                                            controller: _phoneController,
                                            readOnly: true,
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          _editableField(
                                            context: context,
                                            data: data,
                                            label: 'Email',
                                            icon: Icons.email_outlined,
                                            controller: _emailController,
                                            hintText: 'your@email.com',
                                            keyboardType:
                                                TextInputType.emailAddress,
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          _editableField(
                                            context: context,
                                            data: data,
                                            label: 'About',
                                            icon: Icons.notes_outlined,
                                            controller: _aboutController,
                                            hintText:
                                                'Tell users a little about your work',
                                            minLines: 3,
                                            maxLines: 5,
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          _infoField(
                                            context: context,
                                            data: data,
                                            label: widget.isDesigner ? 'Professional role' : 'Fabricator category',
                                            icon: Icons.category_outlined,
                                            value:
                                                (widget.isDesigner ? 'Designer' : profile?.displayWorkCategory) ??
                                                'Not selected',
                                          ),
                                          SizedBox(height: data.sy(25)),
                                          if (widget.isDesigner) ...[
                                            _editableField(
                                              context: context,
                                              data: data,
                                              label: 'Designer specialty',
                                              icon: Icons.design_services_outlined,
                                              controller: _specialtyController,
                                              hintText: 'Interior, exterior, landscape',
                                            ),
                                            SizedBox(height: data.sy(25)),
                                          ],
                                          _cityDropdownField(
                                            context: context,
                                            data: data,
                                            selectedCity: _selectedCity,
                                            onChanged: state.saving
                                                ? null
                                                : (value) => setState(
                                                    () => _selectedCity = value,
                                                  ),
                                          ),
                                          if (hasPasswordProvider) ...[
                                            SizedBox(height: data.sy(25)),
                                            _editableField(
                                              context: context,
                                              data: data,
                                              label: 'Current password',
                                              icon: Icons.vpn_key_outlined,
                                              controller:
                                                  _currentPasswordController,
                                              hintText:
                                                  'Your current password here',
                                              obscureText: _obscureCurrent,
                                              suffix: IconButton(
                                                onPressed: () {
                                                  setState(() {
                                                    _obscureCurrent =
                                                        !_obscureCurrent;
                                                  });
                                                },
                                                padding: EdgeInsets.zero,
                                                icon: Icon(
                                                  _obscureCurrent
                                                      ? Icons
                                                            .visibility_outlined
                                                      : Icons
                                                            .visibility_off_outlined,
                                                  color: isDark
                                                      ? AppColors.darkMutedText
                                                      : const Color.fromRGBO(
                                                          0,
                                                          0,
                                                          0,
                                                          0.65,
                                                        ),
                                                  size: data.sr(20),
                                                ),
                                              ),
                                            ),
                                          ],
                                          // commented out for future use.
                                          // SizedBox(height: data.sy(25)),
                                          //   _editableField(
                                          //     context: context,
                                          //     data: data,
                                          //     label: 'New Password',
                                          //     icon: Icons.vpn_key_outlined,
                                          //     controller: _newPasswordController,
                                          //     hintText: 'new password',
                                          //     obscureText: _obscureNew,
                                          //     suffix: IconButton(
                                          //       onPressed: () {
                                          //         setState(() {
                                          //           _obscureNew = !_obscureNew;
                                          //         });
                                          //       },
                                          //       padding: EdgeInsets.zero,
                                          //       icon: Icon(
                                          //         _obscureNew
                                          //             ? Icons.visibility_outlined
                                          //             : Icons.visibility_off_outlined,
                                          //         color: isDark
                                          //             ? AppColors.darkMutedText
                                          //             : const Color.fromRGBO(
                                          //                 0,
                                          //                 0,
                                          //                 0,
                                          //                 0.65,
                                          //               ),
                                          //         size: data.sr(20),
                                          //       ),
                                          //     ),
                                          //   ),
                                          //   SizedBox(height: data.sy(25)),
                                          //   _editableField(
                                          //     context: context,
                                          //     data: data,
                                          //     label: 'Retype your new password',
                                          //     icon: Icons.vpn_key_outlined,
                                          //     controller: _retypePasswordController,
                                          //     hintText: 'new password',
                                          //     obscureText: _obscureRetype,
                                          //     suffix: IconButton(
                                          //       onPressed: () {
                                          //         setState(() {
                                          //           _obscureRetype =
                                          //               !_obscureRetype;
                                          //         });
                                          //       },
                                          //       padding: EdgeInsets.zero,
                                          //       icon: Icon(
                                          //         _obscureRetype
                                          //             ? Icons.visibility_outlined
                                          //             : Icons.visibility_off_outlined,
                                          //         color: isDark
                                          //             ? AppColors.darkMutedText
                                          //             : const Color.fromRGBO(
                                          //                 0,
                                          //                 0,
                                          //                 0,
                                          //                 0.65,
                                          //               ),
                                          //         size: data.sr(20),
                                          //       ),
                                          //     ),
                                          //   ),
                                        ],
                                      ),
                              ),
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Material(
                                        color: Colors.transparent,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          onTap: state.loading
                                              ? null
                                              : () => _openPhotoPreview(
                                                  context,
                                                  profile,
                                                ),
                                          customBorder: const CircleBorder(),
                                          child: Container(
                                            width: data
                                                .sr(135)
                                                .clamp(118.0, 135.0),
                                            height: data
                                                .sr(135)
                                                .clamp(118.0, 135.0),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppColors
                                                        .darkSurfaceElevated
                                                  : Colors.white,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: const Color(0xFFF2F2F2),
                                                width: data.sr(1.5),
                                              ),
                                            ),
                                            child: Center(
                                              child: state.loading
                                                  ? SizedBox(
                                                      width: data.sr(32),
                                                      height: data.sr(32),
                                                      child:
                                                          const CircularProgressIndicator(
                                                            color: Color(
                                                              0xFF4C8F70,
                                                            ),
                                                            strokeWidth: 2.5,
                                                          ),
                                                    )
                                                  : FabricatorProfileAvatarImage(
                                                      initials: _initials,
                                                      imageUrl:
                                                          _resolvedProfileImageUrl(
                                                            profile,
                                                          ),
                                                      localImagePath:
                                                          _pendingProfileImagePath,
                                                      size: data
                                                          .sr(135)
                                                          .clamp(118.0, 135.0),
                                                      backgroundColor: isDark
                                                          ? AppColors
                                                                .darkSurfaceElevated
                                                          : Colors.white,
                                                      textColor: isDark
                                                          ? AppColors.darkText
                                                          : const Color(
                                                              0xFF7A8391,
                                                            ),
                                                      placeholderIconColor:
                                                          isDark
                                                          ? AppColors
                                                                .darkMutedText
                                                          : const Color(
                                                              0xFF7A8391,
                                                            ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: data.sx(-2),
                                        bottom: data.sy(-2),
                                        child: Material(
                                          color: Colors.white,
                                          shape: const CircleBorder(),
                                          elevation: 3,
                                          child: InkWell(
                                            onTap: state.saving
                                                ? null
                                                : () => _pickProfilePhoto(
                                                    context,
                                                  ),
                                            customBorder: const CircleBorder(),
                                            child: SizedBox(
                                              width: data.sr(36),
                                              height: data.sr(36),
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
                              ),
                            ],
                          ),
                          SizedBox(height: data.sy(30)),
                          SizedBox(
                            width: double.infinity,
                            height: data.sy(46).clamp(44.0, 48.0),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDark
                                    ? AppColors.darkSurface
                                    : Colors.white,
                                foregroundColor: isDark
                                    ? AppColors.darkText
                                    : const Color(0xFF121212),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    data.sr(12),
                                  ),
                                ),
                                elevation: 0,
                                disabledBackgroundColor:
                                    (isDark
                                            ? AppColors.darkSurface
                                            : Colors.white)
                                        .withValues(alpha: 0.65),
                              ),
                              onPressed: state.saving
                                  ? null
                                  : () => _handleSave(context),
                              child: state.saving
                                  ? SizedBox(
                                      width: data.sr(22),
                                      height: data.sr(22),
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Save',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkText
                                            : const Color(0xFF121212),
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(14).clamp(13.0, 14.0),
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isKeyboardOpen)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: FabricatorBottomNav(
                          data: data,
                          activeTab: FabricatorNavTab.profile,
                          useViewPaddingBottomInset: true,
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

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Your Profile',
      foregroundColor: Colors.white,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        }
      },
    );
  }

  Widget _editableField({
    required BuildContext context,
    required ResponsivePageData data,
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    bool readOnly = false,
    String? hintText,
    Widget? suffix,
    TextInputType? keyboardType,
    int minLines = 1,
    int maxLines = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? AppColors.darkText : Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        TextField(
          controller: controller,
          obscureText: obscureText,
          readOnly: readOnly,
          keyboardType: keyboardType,
          minLines: minLines,
          maxLines: maxLines,
          onChanged: (_) => setState(() {}),
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            color: isDark ? AppColors.darkText : Colors.black,
            fontWeight: FontWeight.w400,
            fontSize: data.sp(14).clamp(12.0, 14.0),
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintMaxLines: 1,
            hintStyle: TextStyle(
              color: isDark
                  ? AppColors.darkMutedText
                  : const Color.fromRGBO(0, 0, 0, 0.6),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(13).clamp(11.0, 13.0),
            ),
            prefixIcon: Icon(
              icon,
              color: isDark
                  ? AppColors.darkMutedText
                  : const Color.fromRGBO(0, 0, 0, 0.75),
              size: data.sr(16).clamp(14.0, 16.0),
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: data.sx(26),
              minHeight: data.sy(16),
            ),
            suffixIcon: suffix,
            suffixIconConstraints: BoxConstraints(
              minWidth: data.sx(24),
              minHeight: data.sy(20),
            ),
            contentPadding: EdgeInsets.only(
              left: data.sx(8),
              right: data.sx(6),
              top: data.sy(2),
              bottom: data.sy(5),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: isDark
                    ? AppColors.darkBorder
                    : const Color.fromRGBO(0, 0, 0, 0.35),
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: isDark
                    ? AppColors.darkBorder
                    : const Color.fromRGBO(0, 0, 0, 0.45),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _profileCompletionCard({
    required BuildContext context,
    required ResponsivePageData data,
    required FabricatorProfileCompletion profileCompletion,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completion = profileCompletion.percentage;
    final progress = profileCompletion.ratio;
    final helperText = completion >= 100
        ? 'Your profile looks complete.'
        : 'Complete verification, add past projects, and get subscribed.';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(14).clamp(12.0, 14.0)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : const Color.fromRGBO(76, 143, 112, 0.08),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder.withValues(alpha: 0.9)
              : const Color.fromRGBO(76, 143, 112, 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Profile completion',
                  style: TextStyle(
                    color: isDark ? AppColors.darkText : Colors.black,
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(13).clamp(12.0, 13.0),
                  ),
                ),
              ),
              Text(
                '$completion%',
                style: TextStyle(
                  color: const Color(0xFF4C8F70),
                  fontWeight: FontWeight.w700,
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(999)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: data.sy(8).clamp(6.0, 8.0),
              backgroundColor: isDark
                  ? AppColors.darkBorder.withValues(alpha: 0.8)
                  : const Color.fromRGBO(76, 143, 112, 0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF4C8F70),
              ),
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            helperText,
            style: TextStyle(
              color: isDark
                  ? AppColors.darkMutedText
                  : const Color.fromRGBO(0, 0, 0, 0.64),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(12).clamp(11.0, 12.0),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoField({
    required BuildContext context,
    required ResponsivePageData data,
    required String label,
    required IconData icon,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? AppColors.darkText : Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(12),
            vertical: data.sy(14),
          ),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : const Color.fromRGBO(255, 255, 255, 0.9),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder.withValues(alpha: 0.9)
                  : const Color.fromRGBO(0, 0, 0, 0.08),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color.fromRGBO(0, 0, 0, 0.75),
                size: data.sr(16).clamp(14.0, 16.0),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    color: isDark ? AppColors.darkText : Colors.black,
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cityDropdownField({
    required BuildContext context,
    required ResponsivePageData data,
    required String? selectedCity,
    required ValueChanged<String?>? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalizedCity = selectedCity?.trim();
    final cities = <String>[
      ...pakistanCities,
      if (normalizedCity != null &&
          normalizedCity.isNotEmpty &&
          !pakistanCities.contains(normalizedCity))
        normalizedCity,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'City',
          style: TextStyle(
            color: isDark ? AppColors.darkText : Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        DropdownButtonFormField<String>(
          initialValue: normalizedCity?.isEmpty ?? true ? null : normalizedCity,
          isExpanded: true,
          menuMaxHeight: data.sy(260).clamp(220.0, 320.0),
          borderRadius: BorderRadius.circular(data.sr(14)),
          dropdownColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: isDark
                ? AppColors.darkMutedText
                : const Color.fromRGBO(0, 0, 0, 0.75),
          ),
          hint: Text(
            'Select your city',
            style: TextStyle(
              color: isDark
                  ? AppColors.darkMutedText
                  : const Color.fromRGBO(0, 0, 0, 0.6),
              fontSize: data.sp(13).clamp(11.0, 13.0),
            ),
          ),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: Icon(
              Icons.location_city_outlined,
              color: isDark
                  ? AppColors.darkMutedText
                  : const Color.fromRGBO(0, 0, 0, 0.75),
              size: data.sr(16).clamp(14.0, 16.0),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(12),
            ),
            filled: true,
            fillColor: isDark
                ? AppColors.darkSurfaceElevated
                : const Color.fromRGBO(255, 255, 255, 0.9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: isDark
                    ? AppColors.darkBorder
                    : const Color.fromRGBO(0, 0, 0, 0.08),
              ),
            ),
          ),
          items: cities
              .map(
                (city) => DropdownMenuItem<String>(
                  value: city,
                  child: Text(city, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

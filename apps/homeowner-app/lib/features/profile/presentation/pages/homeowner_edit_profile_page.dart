import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_edit_profile_cubit.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocListener<HomeownerEditProfileCubit, HomeownerEditProfileState>(
      listener: (context, state) async {
        if (state.profile != null && _nameController.text.isEmpty) {
          _nameController.text = state.profile!.name;
          _phoneController.text = state.profile!.phoneNumber;
        }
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
              if (state.profile != null && _nameController.text.isEmpty) {
                _nameController.text = state.profile!.name;
                _phoneController.text = state.profile!.phoneNumber;
              }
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
                                ),
                                SizedBox(height: data.sy(22)),
                                _ProfileField(
                                  data: data,
                                  label: 'Phone number',
                                  controller: _phoneController,
                                  enabled: false,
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
                                                    .save(_nameController.text);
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
  });

  final ResponsivePageData data;
  final String label;
  final TextEditingController controller;
  final bool enabled;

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
          ),
        ),
      ],
    );
  }
}

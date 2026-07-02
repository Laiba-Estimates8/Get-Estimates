import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/app_success_feedback.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeOwnerEditProfilePage extends StatefulWidget {
  const HomeOwnerEditProfilePage({super.key});

  @override
  State<HomeOwnerEditProfilePage> createState() =>
      _HomeOwnerEditProfilePageState();
}

class _HomeOwnerEditProfilePageState extends State<HomeOwnerEditProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  bool _saving = false;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _nameController = TextEditingController(
      text: user?.displayName?.trim() ?? '',
    );
    _phoneController = TextEditingController(
      text: user?.phoneNumber?.trim() ?? '',
    );
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  static String _nameFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['fullName', 'name', 'firstName']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.displayName?.trim() ?? '';
  }

  static String _phoneFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['phoneE164', 'phoneNumber', 'phone']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.phoneNumber?.trim() ?? '';
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loadingProfile = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));
      final data = doc.data();
      _nameController.text = _nameFromSources(user, data);
      _phoneController.text = _phoneFromSources(user, data);
    } catch (_) {
      _nameController.text = _nameFromSources(user, null);
      _phoneController.text = _phoneFromSources(user, null);
    }

    if (mounted) {
      setState(() => _loadingProfile = false);
    }
  }

  Future<void> _onSave() async {
    if (_saving) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _toast('Sign in again to save changes.');
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('Please enter your full name.');
      return;
    }

    setState(() => _saving = true);
    try {
      await user.updateDisplayName(name);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fullName': name,
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() => _saving = false);
      await AppSuccessFeedback.show(context, 'Saved successfully.');
      if (mounted) Navigator.of(context).maybePop();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Could not save your profile. Try again.');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppMessagePopup.show(context, message: message, isError: true);
  }

  @override
  Widget build(BuildContext context) {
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

        return Stack(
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
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  SizedBox(height: data.sy(28)),
                  Container(
                    width: contentWidth,
                    padding: EdgeInsets.fromLTRB(
                      data.sx(18),
                      data.sy(18),
                      data.sx(18),
                      data.sy(18),
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(22)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFD7D7D7),
                      ),
                    ),
                    child: _loadingProfile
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
                                  height: 1.35,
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
                              SizedBox(height: data.sy(14)),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: data.sx(12),
                                  vertical: data.sy(10),
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : const Color(0xFFF7FAF8),
                                  borderRadius: BorderRadius.circular(
                                    data.sr(12),
                                  ),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.07)
                                        : const Color(0xFFE2E8E4),
                                  ),
                                ),
                                child: Text(
                                  'Need to change your phone number? Contact support until the verified phone-change flow is ready.',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF66707A),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sp(11.5).clamp(10.0, 11.5),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              SizedBox(height: data.sy(28)),
                              SizedBox(
                                width: double.infinity,
                                height: data.sy(52).clamp(46.0, 52.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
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
                                      onTap: _saving ? null : _onSave,
                                      child: Center(
                                        child: _saving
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
            ),
          ],
        );
      },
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
          style: TextStyle(
            color: enabled
                ? (isDark ? AppColors.darkText : const Color(0xFF252233))
                : (isDark ? AppColors.darkMutedText : const Color(0xFF7A818C)),
            fontWeight: FontWeight.w500,
            fontSize: data.sp(14).clamp(12.0, 14.0),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: enabled
                ? (isDark
                      ? Colors.white.withValues(alpha: 0.03)
                      : const Color(0xFFF7FAF8))
                : (isDark
                      ? Colors.white.withValues(alpha: 0.02)
                      : const Color(0xFFF2F4F3)),
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(14),
              vertical: data.sy(14),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFE0E5E2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFE0E5E2),
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFE0E5E2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: const BorderSide(color: Color(0xFF4C8F70)),
            ),
          ),
        ),
      ],
    );
  }
}

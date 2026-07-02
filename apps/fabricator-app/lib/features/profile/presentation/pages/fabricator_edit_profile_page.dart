import 'package:app/core/auth/synthetic_auth_email.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/shared/presentation/widgets/app_message_popup.dart';
import 'package:app/core/shared/presentation/widgets/app_success_feedback.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FabricatorEditProfilePage extends StatefulWidget {
  const FabricatorEditProfilePage({super.key});

  @override
  State<FabricatorEditProfilePage> createState() =>
      _FabricatorEditProfilePageState();
}

class _FabricatorEditProfilePageState extends State<FabricatorEditProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _retypePasswordController;

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureRetype = true;
  late bool _hasPasswordProvider;
  bool _saving = false;
  bool _loadingProfile = true;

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
      for (final key in ['phoneNumber', 'phone']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.phoneNumber?.trim() ?? '';
  }

  User? _safeCurrentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  void _applyProfileFields({
    required User user,
    Map<String, dynamic>? firestore,
  }) {
    final name = _nameFromSources(user, firestore);
    final phone = _phoneFromSources(user, firestore);
    if (_nameController.text != name) _nameController.text = name;
    if (_phoneController.text != phone) _phoneController.text = phone;
    _hasPasswordProvider =
        user.providerData.any((provider) => provider.providerId == 'password');
  }

  @override
  void initState() {
    super.initState();
    final user = _safeCurrentUser();
    _hasPasswordProvider =
        user?.providerData.any((provider) => provider.providerId == 'password') ??
            true;

    final initialName = _nameFromSources(user, null);
    final initialPhone = _phoneFromSources(user, null);
    _nameController = TextEditingController(text: initialName);
    _phoneController = TextEditingController(text: initialPhone);
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _retypePasswordController = TextEditingController();

    _loadingProfile =
        user != null && initialName.isEmpty && initialPhone.isEmpty;

    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _safeCurrentUser();
    if (user == null) {
      if (mounted) setState(() => _loadingProfile = false);
      return;
    }

    try {
      final cached = await FirebaseFirestore.instance
          .collection('fabricators')
          .doc(user.uid)
          .get(const GetOptions(source: Source.cache));
      if (cached.exists) {
        _applyProfileFields(user: user, firestore: cached.data());
        if (mounted) setState(() => _loadingProfile = false);
      }
    } catch (_) {}

    try {
      await user.reload();
    } catch (_) {}
    final refreshed = _safeCurrentUser() ?? user;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('fabricators')
          .doc(refreshed.uid)
          .get(const GetOptions(source: Source.server));
      _applyProfileFields(
        user: refreshed,
        firestore: doc.exists ? doc.data() : null,
      );
    } catch (_) {
      _applyProfileFields(user: refreshed, firestore: null);
    }

    if (mounted) setState(() => _loadingProfile = false);
  }

  Future<void> _onSave() async {
    if (_saving) return;
    final user = _safeCurrentUser();
    if (user == null) {
      _toast('Sign in again to save changes.');
      return;
    }

    final name = _nameController.text.trim();
    final newPass = _newPasswordController.text.trim();
    final retype = _retypePasswordController.text.trim();
    final current = _currentPasswordController.text;

    final wantsPassword = newPass.isNotEmpty || retype.isNotEmpty;
    if (wantsPassword) {
      if (newPass.length < 6) {
        _toast('New password must be at least 6 characters.');
        return;
      }
      if (newPass != retype) {
        _toast('New password and confirmation do not match.');
        return;
      }
      if (_hasPasswordProvider && current.isEmpty) {
        _toast('Enter your current password.');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      await user.reload();
      var activeUser = _safeCurrentUser();
      if (activeUser == null) {
        if (mounted) setState(() => _saving = false);
        _toast('Session expired. Sign in again.');
        return;
      }

      if (wantsPassword) {
        if (_hasPasswordProvider) {
          var email = resolveAuthEmailForPasswordProvider(activeUser);
          email ??= await fetchSyntheticEmailFromUserFirestore(activeUser.uid);
          if (email == null || email.isEmpty) {
            _toast('Could not verify your account email. Try again later.');
            if (mounted) setState(() => _saving = false);
            return;
          }
          final cred = EmailAuthProvider.credential(
            email: email,
            password: current,
          );
          await activeUser.reauthenticateWithCredential(cred);
          await activeUser.updatePassword(newPass);
        } else {
          final ten = await resolveTenDigitPhoneForUser(activeUser);
          if (ten == null || ten.length != 10) {
            _toast('Add a verified phone number before setting a password.');
            if (mounted) setState(() => _saving = false);
            return;
          }
          final syntheticEmail = syntheticEmailFromTenDigits(ten);
          if (syntheticEmail.isEmpty) {
            _toast('Invalid phone on file. Update your phone and retry.');
            if (mounted) setState(() => _saving = false);
            return;
          }
          final cred = EmailAuthProvider.credential(
            email: syntheticEmail,
            password: newPass,
          );
          await activeUser.linkWithCredential(cred);
          await activeUser.reload();
        }
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _retypePasswordController.clear();
      }

      activeUser = _safeCurrentUser();
      if (activeUser == null) {
        if (mounted) setState(() => _saving = false);
        return;
      }

      if (name.isNotEmpty) {
        try {
          await activeUser.updateDisplayName(name);
        } catch (_) {}
      }

      await FirebaseFirestore.instance.collection('fabricators').doc(activeUser.uid).set(
        {
          'fullName': name,
          'name': name,
          'phoneNumber': _phoneController.text.trim(),
          'phone': _phoneController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (mounted) {
        setState(() {
          _saving = false;
          if (wantsPassword) _hasPasswordProvider = true;
        });
        await AppSuccessFeedback.show(context, 'Saved successfully.');
        if (mounted) Navigator.of(context).maybePop();
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _saving = false);
      _toast(_firebasePasswordMessage(error.code));
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Something went wrong. Check your connection.');
    }
  }

  String _firebasePasswordMessage(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Current password is incorrect.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'requires-recent-login':
        return 'Please sign out, sign in again, then change your password.';
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return 'This phone already has a password account. Sign in with phone or contact support.';
      case 'provider-already-linked':
        return 'A password is already set. Use current password to change it.';
      default:
        return 'Could not update password. Try again.';
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppMessagePopup.show(context, message: message, isError: true);
  }

  String get _initials {
    final name = _nameController.text;
    if (name.isEmpty) return 'U';
    final parts = name.trim().split(RegExp(r'\s+'));
    var initials = '';
    if (parts.isNotEmpty) {
      initials += parts.first.isNotEmpty ? parts.first[0].toUpperCase() : '';
      if (parts.length > 1) {
        initials += parts.last.isNotEmpty ? parts.last[0].toUpperCase() : '';
      }
    }
    return initials.isEmpty ? 'U' : initials;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _retypePasswordController.dispose();
    super.dispose();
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
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final isKeyboardOpen = keyboardInset > 0;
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
                              : const Color.fromRGBO(255, 255, 255, 0.85),
                          borderRadius: BorderRadius.circular(data.sr(25)),
                        ),
                        child: _loadingProfile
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
                                  _editableField(
                                    data: data,
                                    label: 'Your name',
                                    icon: Icons.person_outline,
                                    controller: _nameController,
                                  ),
                                  SizedBox(height: data.sy(25)),
                                  _editableField(
                                    data: data,
                                    label: 'Phone number',
                                    icon: Icons.phone_android_outlined,
                                    controller: _phoneController,
                                    readOnly: true,
                                  ),
                                  if (_hasPasswordProvider) ...[
                                    SizedBox(height: data.sy(25)),
                                    _editableField(
                                      data: data,
                                      label: 'Current password',
                                      icon: Icons.vpn_key_outlined,
                                      controller: _currentPasswordController,
                                      hintText: 'Your current password here',
                                      obscureText: _obscureCurrent,
                                      suffix: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _obscureCurrent = !_obscureCurrent;
                                          });
                                        },
                                        padding: EdgeInsets.zero,
                                        icon: Icon(
                                          _obscureCurrent
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: isDark
                                              ? AppColors.darkMutedText
                                              : const Color.fromRGBO(0, 0, 0, 0.65),
                                          size: data.sr(20),
                                        ),
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: data.sy(25)),
                                  _editableField(
                                    data: data,
                                    label: 'New Password',
                                    icon: Icons.vpn_key_outlined,
                                    controller: _newPasswordController,
                                    hintText: 'new password',
                                    obscureText: _obscureNew,
                                    suffix: IconButton(
                                      onPressed: () {
                                        setState(() => _obscureNew = !_obscureNew);
                                      },
                                      padding: EdgeInsets.zero,
                                      icon: Icon(
                                        _obscureNew
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : const Color.fromRGBO(0, 0, 0, 0.65),
                                        size: data.sr(20),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: data.sy(25)),
                                  _editableField(
                                    data: data,
                                    label: 'Retype your new password',
                                    icon: Icons.vpn_key_outlined,
                                    controller: _retypePasswordController,
                                    hintText: 'new password',
                                    obscureText: _obscureRetype,
                                    suffix: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _obscureRetype = !_obscureRetype;
                                        });
                                      },
                                      padding: EdgeInsets.zero,
                                      icon: Icon(
                                        _obscureRetype
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : const Color.fromRGBO(0, 0, 0, 0.65),
                                        size: data.sr(20),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: data.sr(135).clamp(118.0, 135.0),
                            height: data.sr(135).clamp(118.0, 135.0),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF2F2F2),
                                width: data.sr(1.5),
                              ),
                            ),
                            child: Center(
                              child: _loadingProfile
                                  ? SizedBox(
                                      width: data.sr(32),
                                      height: data.sr(32),
                                      child: const CircularProgressIndicator(
                                        color: Color(0xFF4C8F70),
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      _initials,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkText
                                            : const Color(0xFF7A8391),
                                        fontSize:
                                            data.sp(48).clamp(38.0, 48.0),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                            ),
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
                          borderRadius: BorderRadius.circular(data.sr(12)),
                        ),
                        elevation: 0,
                        disabledBackgroundColor:
                            (isDark ? AppColors.darkSurface : Colors.white)
                                .withValues(alpha: 0.65),
                      ),
                      onPressed: _saving ? null : _onSave,
                      child: _saving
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
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Your Profile',
      foregroundColor: Colors.white,
      onBack: () => Navigator.of(context).maybePop(),
    );
  }

  Widget _editableField({
    required ResponsivePageData data,
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    bool readOnly = false,
    String? hintText,
    Widget? suffix,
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
}

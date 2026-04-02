import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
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
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _retypePasswordController;

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureRetype = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _retypePasswordController = TextEditingController();

    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      String name = user.displayName ?? '';
      String phone = user.phoneNumber ?? '';

      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            name = data['fullName'] ?? data['name'] ?? data['firstName'] ?? name;
            phone = data['phoneNumber'] ?? data['phone'] ?? phone;
          }
        }
      } catch (e) {
        // ignore
      }

      if (mounted) {
        setState(() {
          _nameController.text = name;
          _phoneController.text = phone;
        });
      }
    }
  }

  String get _initials {
    final name = _nameController.text;
    if (name.isEmpty) return 'U';
    final parts = name.trim().split(RegExp(r'\s+'));
    String init = '';
    if (parts.isNotEmpty) {
      init += parts.first.isNotEmpty ? parts.first[0].toUpperCase() : '';
      if (parts.length > 1) {
        init += parts.last.isNotEmpty ? parts.last[0].toUpperCase() : '';
      }
    }
    return init.isEmpty ? 'U' : init;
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
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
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
                    ? data.sy(24)
                    : bottomNavHeight + data.bottomOffset + data.sy(88),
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
                          color: Color.fromRGBO(255, 255, 255, 0.85),
                          borderRadius: BorderRadius.circular(data.sr(25)),
                        ),
                        child: Column(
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
                            ),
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
                                  setState(
                                    () => _obscureCurrent = !_obscureCurrent,
                                  );
                                },
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _obscureCurrent
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Color.fromRGBO(0, 0, 0, 0.65),
                                  size: data.sr(20),
                                ),
                              ),
                            ),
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
                                  color: Color.fromRGBO(0, 0, 0, 0.65),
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
                                  setState(
                                    () => _obscureRetype = !_obscureRetype,
                                  );
                                },
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _obscureRetype
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Color.fromRGBO(0, 0, 0, 0.65),
                                  size: data.sr(20),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(30)),
                            SizedBox(
                              width: double.infinity,
                              height: data.sy(46).clamp(44.0, 48.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF121212),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(data.sr(12)),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: () => Navigator.of(context).maybePop(),
                                child: Text(
                                  'Save',
                                  style: TextStyle(
                                    color: const Color(0xFF121212),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(14).clamp(13.0, 14.0),
                                  ),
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
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF2F2F2),
                                width: data.sr(1.5),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _initials,
                                style: TextStyle(
                                  color: const Color(0xFF7A8391),
                                  fontSize: data.sp(48).clamp(38.0, 48.0),
                                  fontWeight: FontWeight.w400,
                                ),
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
            if (!isKeyboardOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.profile,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Your Profile',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editableField({
    required ResponsivePageData data,
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    String? hintText,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        TextField(
          controller: controller,
          obscureText: obscureText,
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w400,
            fontSize: data.sp(14).clamp(12.0, 14.0),
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintMaxLines: 1,
            hintStyle: TextStyle(
              color: Color.fromRGBO(0, 0, 0, 0.6),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(13).clamp(11.0, 13.0),
            ),
            prefixIcon: Icon(
              icon,
              color: Color.fromRGBO(0, 0, 0, 0.75),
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
              borderSide: BorderSide(color: Color.fromRGBO(0, 0, 0, 0.35)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color.fromRGBO(0, 0, 0, 0.45)),
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';

import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/presentation/pages/fabricator_profile_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/resolve_designer_access_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';

/// Architect profile entry point.
///
/// The visual surface is intentionally the Fabricator profile page. The
/// architect workspace only supplies provider-specific profile data, so both
/// provider roles remain consistent without maintaining a second custom UI.
class ArchitectProfilePage extends StatefulWidget {
  const ArchitectProfilePage({super.key, this.onUploadDesign, this.onSignOut});

  // Kept for shell compatibility. The shared profile surface owns its
  // standard actions and navigation.
  final VoidCallback? onUploadDesign;
  final VoidCallback? onSignOut;

  @override
  State<ArchitectProfilePage> createState() => _ArchitectProfilePageState();
}

class _ArchitectProfilePageState extends State<ArchitectProfilePage> {
  final _workspace = ArchitectWorkspaceStore.instance;
  late Future<void> _loadFuture;
  String? _verificationStatus;
  ProfessionalAccessSnapshot? _accessSnapshot;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadProfile();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _onAuthStateChanged,
    );
  }

  void _onAuthStateChanged(User? user) {
    if (!mounted) return;
    if (user == null) {
      unawaited(_workspace.clearActiveSession());
      setState(() {
        _accessSnapshot = null;
        _verificationStatus = null;
        _loadFuture = Future<void>.value();
      });
      return;
    }
    setState(() => _loadFuture = _loadProfile());
  }

  Future<void> _loadProfile() async {
    if (FirebaseAuth.instance.currentUser == null) {
      _accessSnapshot = null;
      _verificationStatus = null;
      return;
    }
    await _workspace.load();
    final access = await getIt<ResolveDesignerAccessUseCase>()(
      ProfessionalAccessPolicy.profileView,
      forceRefresh: true,
    );
    _accessSnapshot = access.snapshot;
    _verificationStatus = access.snapshot.verificationStatus.name;
  }

  FabricatorAuthAccessState? get _accessStateOverride =>
      FirebaseAuth.instance.currentUser == null
      ? null
      : switch (_verificationStatus) {
          'pending' => FabricatorAuthAccessState.approvalPending,
          'rejected' => FabricatorAuthAccessState.approvalRejected,
          'approved' => FabricatorAuthAccessState.approved,
          _ => FabricatorAuthAccessState.verificationRequired,
        };

  FabricatorProfile _architectProfile() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const FabricatorProfile(
        userId: '',
        fullName: '',
        phoneNumber: '',
        email: '',
        about: '',
        workCategoryCode: 'architect',
        workCategoryLabel: 'Designer',
        hasPasswordProvider: false,
      );
    }
    return FabricatorProfile(
      userId: user.uid,
      fullName: _accessSnapshot?.fullName.trim().isNotEmpty == true
          ? _accessSnapshot!.fullName
          : _workspace.profileName,
      phoneNumber: user.phoneNumber ?? '',
      email: user.email ?? '',
      about: _workspace.profileBio,
      workCategoryCode: 'architect',
      workCategoryLabel: 'Designer',
      hasPasswordProvider: false,
      isVerified:
          _accessSnapshot?.verificationStatus ==
          ProfessionalVerificationStatus.approved,
      city: _accessSnapshot?.city.trim().isNotEmpty == true
          ? _accessSnapshot!.city
          : _workspace.profileLocation,
      profileImageUrl: _workspace.profilePhotoUrl,
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.expand(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return FabricatorProfileSettingsPage(
          profileOverride: _architectProfile(),
          roleLabel: 'Designer',
          authRoleKey: 'architect',
          onEditProfile: () async {
            await context.pushNamed(
              AppRouter.fabricatorEditProfile,
              extra: const <String, dynamic>{'professionalRole': 'architect'},
            );
            if (!mounted) return;
            setState(() => _loadFuture = _loadProfile());
          },
          onLogout: widget.onSignOut == null
              ? null
              : () async => widget.onSignOut!(),
          showBackButton: false,
          showBottomNav: false,
          subscriptionPlansRouteName: AppRouter.architectSubscription,
          subscriptionPaymentRouteName: null,
          accessStateOverride: _accessStateOverride,
        );
      },
    );
  }
}

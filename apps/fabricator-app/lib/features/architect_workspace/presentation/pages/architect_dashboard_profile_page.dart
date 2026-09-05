import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/resolve_designer_access_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/presentation/pages/fabricator_my_profile_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Dashboard-avatar profile for Architects.
///
/// Reuses the exact profile surface opened by the Fabricator dashboard
/// avatar, while supplying Architect profile data and retaining a separate
/// dashboard destination from the navbar Profile item.
class ArchitectDashboardProfilePage extends StatefulWidget {
  const ArchitectDashboardProfilePage({
    super.key,
    required this.onBack,
    required this.onOpenServices,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenServices;

  @override
  State<ArchitectDashboardProfilePage> createState() =>
      _ArchitectDashboardProfilePageState();
}

class _ArchitectDashboardProfilePageState
    extends State<ArchitectDashboardProfilePage> {
  final _workspace = ArchitectWorkspaceStore.instance;
  late Future<void> _loadFuture;
  ProfessionalAccessSnapshot? _accessSnapshot;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadProfile();
  }

  Future<void> _loadProfile() async {
    await _workspace.load();
    final access = await getIt<ResolveDesignerAccessUseCase>()(
      ProfessionalAccessPolicy.profileView,
      forceRefresh: true,
    );
    _accessSnapshot = access.snapshot;
  }

  FabricatorProfile _architectProfile() {
    final user = FirebaseAuth.instance.currentUser;
    return FabricatorProfile(
      userId: user?.uid ?? '',
      fullName: _accessSnapshot?.fullName.trim().isNotEmpty == true
          ? _accessSnapshot!.fullName
          : _workspace.profileName,
      phoneNumber: user?.phoneNumber ?? '',
      email: user?.email ?? '',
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
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.expand(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return FabricatorMyProfilePage(
          isDesigner: true,
          profileOverride: _architectProfile(),
          onBack: widget.onBack,
          showBack: true,
          showPastProjectsViewAll: false,
          additionalContent: _ArchitectProfileActions(
            onOpenServices: widget.onOpenServices,
          ),
        );
      },
    );
  }
}

class _ArchitectProfileActions extends StatelessWidget {
  const _ArchitectProfileActions({required this.onOpenServices});

  final VoidCallback onOpenServices;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.design_services_rounded),
            ),
            title: const Text(
              'My Services',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Manage your services and starting rates'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onOpenServices,
          ),
        ),
      ],
    ),
  );
}

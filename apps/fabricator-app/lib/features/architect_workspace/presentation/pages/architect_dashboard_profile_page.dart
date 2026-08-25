import 'package:file_selector/file_selector.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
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
    required this.onOpenPortfolio,
    required this.onOpenServices,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenPortfolio;
  final VoidCallback onOpenServices;

  @override
  State<ArchitectDashboardProfilePage> createState() =>
      _ArchitectDashboardProfilePageState();
}

class _ArchitectDashboardProfilePageState
    extends State<ArchitectDashboardProfilePage> {
  final _workspace = ArchitectWorkspaceStore.instance;
  late Future<void> _loadFuture;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _loadFuture = _workspace.load();
  }

  FabricatorProfile _architectProfile() {
    final user = FirebaseAuth.instance.currentUser;
    return FabricatorProfile(
      userId: user?.uid ?? '',
      fullName: _workspace.profileName,
      phoneNumber: user?.phoneNumber ?? '',
      email: user?.email ?? '',
      about: _workspace.profileBio,
      workCategoryCode: 'architect',
      workCategoryLabel: _workspace.profileRole.trim().isEmpty
          ? 'Architect'
          : _workspace.profileRole,
      hasPasswordProvider: false,
      isVerified: _workspace.profileComplete,
      city: _workspace.profileLocation,
      profileImageUrl: _workspace.profilePhotoUrl,
    );
  }

  Future<void> _importPortfolio() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Portfolio documents',
            extensions: ['pdf', 'doc', 'docx'],
          ),
        ],
      );
      if (file == null) return;
      await _workspace.savePortfolioDocument(
        file: file,
        title: file.name,
        detail: 'Architect portfolio document',
      );
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Portfolio imported successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not import portfolio: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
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
          profileOverride: _architectProfile(),
          onBack: widget.onBack,
          showBack: true,
          additionalContent: _ArchitectProfileActions(
            portfolioCount: _workspace.portfolio.length,
            importing: _importing,
            onImportPortfolio: _importPortfolio,
            onOpenPortfolio: widget.onOpenPortfolio,
            onOpenServices: widget.onOpenServices,
          ),
        );
      },
    );
  }
}

class _ArchitectProfileActions extends StatelessWidget {
  const _ArchitectProfileActions({
    required this.portfolioCount,
    required this.importing,
    required this.onImportPortfolio,
    required this.onOpenPortfolio,
    required this.onOpenServices,
  });

  final int portfolioCount;
  final bool importing;
  final VoidCallback onImportPortfolio;
  final VoidCallback onOpenPortfolio;
  final VoidCallback onOpenServices;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Portfolio',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text('$portfolioCount portfolio document(s) saved.'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: importing ? null : onImportPortfolio,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(importing ? 'Importing…' : 'Import portfolio'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Open portfolio studio',
                      onPressed: onOpenPortfolio,
                      icon: const Icon(Icons.folder_open_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.design_services_rounded),
            ),
            title: const Text(
              'Services & rates',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Manage packages, drawings, and service rates',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onOpenServices,
          ),
        ),
      ],
    ),
  );
}

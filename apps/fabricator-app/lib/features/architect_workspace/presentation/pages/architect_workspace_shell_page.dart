import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_dashboard_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_profile_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_dashboard_profile_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_library_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_inspiration_gallery_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_portfolio_studio_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_services_rates_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_inquiry_chat_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_upload_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/features/auth/presentation/widgets/architect_auth_gate.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/profile/application/usecases/sign_out_usecase.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app/core/di/injector.dart';
<<<<<<< HEAD
import 'package:app/core/router/route_payloads.dart';
=======
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/shared/widgets/app_coming_soon_sheet.dart';

class ArchitectWorkspaceShellPage extends StatefulWidget {
  const ArchitectWorkspaceShellPage({super.key});

  @override
  State<ArchitectWorkspaceShellPage> createState() =>
      _ArchitectWorkspaceShellPageState();
}

class _ArchitectWorkspaceShellPageState
    extends State<ArchitectWorkspaceShellPage> {
  int _selectedIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  @override
  Widget build(BuildContext context) {
    final navData = _navData(context);
<<<<<<< HEAD
    final pages = <Widget>[
      BlocProvider<InspirationGalleryCubit>(
        create: (_) =>
            getIt<InspirationGalleryCubit>()
              ..initialize(const InspirationGalleryRoutePayload()),
        child: ArchitectDashboardScreen(
          onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
          onOpenDesigns: () => _openProtectedIndex(
            5,
            title: 'Log in to open catalogue',
            message:
                'Enter your phone number to manage approved and pending designs.',
          ),
          onOpenInspiration: () => setState(() => _selectedIndex = 9),
          onOpenProjects: () => _openProtectedIndex(
            2,
            title: 'Log in to view projects',
            message: 'Enter your phone number to open your Designer projects.',
          ),
          onOpenProfile: () => _openProtectedIndex(
            10,
            title: 'Log in to view profile',
            message: 'Enter your phone number to open your Designer profile.',
          ),
          onOpenMessages: () => _openProtectedIndex(
            1,
            title: 'Log in to view messages',
            message: 'Enter your phone number to open your homeowner messages.',
          ),
          onOpenServices: () => showComingSoonSheet(
            context,
            title: 'Coming soon',
            message: "Let's Calculate will be available soon.",
          ),
        ),
      ),
      _ArchitectLeadsPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onSectionSelected: (section) {
          if (section == 'My Designs') setState(() => _selectedIndex = 5);
          if (section == 'Portfolio') setState(() => _selectedIndex = 4);
        },
      ),
      const ArchitectProjectsPage(),
      ArchitectProfilePage(
        onUploadDesign: () => setState(() => _selectedIndex = 8),
        onSignOut: _signOut,
      ),
      ArchitectPortfolioStudioPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onSectionSelected: (section) {
          if (section == 'My Leads') setState(() => _selectedIndex = 1);
          if (section == 'My Designs') setState(() => _selectedIndex = 5);
        },
      ),
      ArchitectDesignLibraryPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onUpload: () => setState(() => _selectedIndex = 8),
        onSectionSelected: (section) {
          if (section == 'My Leads') setState(() => _selectedIndex = 1);
          if (section == 'Portfolio') setState(() => _selectedIndex = 4);
        },
      ),
      ArchitectServicesRatesPage(
        onBack: () => setState(() => _selectedIndex = 0),
      ),
      ArchitectProfilePage(onSignOut: _signOut),
      ArchitectDesignUploadPage(
        onBack: () => setState(() => _selectedIndex = 5),
        onUploaded: () => setState(() => _selectedIndex = 5),
      ),
      ArchitectInspirationGalleryPage(
        onBack: () => setState(() => _selectedIndex = 0),
      ),
      ArchitectDashboardProfilePage(
        onBack: () => setState(() => _selectedIndex = 0),
        onOpenServices: () => setState(() => _selectedIndex = 6),
      ),
    ];
=======
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.pageBackground(context),
      drawer: _ArchitectDrawer(
        selectedIndex: _selectedIndex,
        onSelected: (index) {
          Navigator.of(context).pop();
          _openIndex(index);
        },
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(.035, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_selectedIndex),
                child: ArchitectReveal(
                  duration: const Duration(milliseconds: 480),
                  distance: 12,
<<<<<<< HEAD
                  child: IndexedStack(index: _selectedIndex, children: pages),
=======
                  child: _buildSelectedPage(),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
                ),
              ),
            ),
          ),
          if (_selectedIndex < 4 ||
              _selectedIndex == 5 ||
              _selectedIndex == 7 ||
              _selectedIndex == 9)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FabricatorBottomNav(
                data: navData,
                activeTab: _activeNavTab,
                onTabSelected: _onNavSelected,
                tabLabels: const {
                  FabricatorNavTab.estimates: 'Catalogue',
                  FabricatorNavTab.bids: 'Leads',
                },
                hiddenTabs: const {FabricatorNavTab.bids},
              ),
            ),
        ],
      ),
    );
  }

<<<<<<< HEAD
=======
  Widget _buildSelectedPage() {
    return switch (_selectedIndex) {
      0 => BlocProvider<InspirationGalleryCubit>(
        create: (_) => getIt<InspirationGalleryCubit>(),
        child: ArchitectDashboardScreen(
          onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
          onOpenDesigns: () => _openProtectedIndex(
            5,
            title: 'Log in to open catalogue',
            message:
                'Enter your phone number to manage approved and pending designs.',
          ),
          onOpenInspiration: () => setState(() => _selectedIndex = 9),
          onOpenProjects: () => _openProtectedIndex(
            2,
            title: 'Log in to view projects',
            message: 'Enter your phone number to open your Designer projects.',
          ),
          onOpenProfile: () => _openProtectedIndex(
            10,
            title: 'Log in to view profile',
            message: 'Enter your phone number to open your Designer profile.',
          ),
          onOpenMessages: () => _openProtectedIndex(
            1,
            title: 'Log in to view messages',
            message: 'Enter your phone number to open your homeowner messages.',
          ),
          onOpenServices: () => showComingSoonSheet(
            context,
            title: 'Coming soon',
            message: "Let's Calculate will be available soon.",
          ),
        ),
      ),
      1 => _ArchitectLeadsPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onSectionSelected: (section) {
          if (section == 'My Designs') setState(() => _selectedIndex = 5);
          if (section == 'Portfolio') setState(() => _selectedIndex = 4);
        },
      ),
      2 => const ArchitectProjectsPage(),
      3 => ArchitectProfilePage(
        onUploadDesign: () => setState(() => _selectedIndex = 8),
        onSignOut: _signOut,
      ),
      4 => ArchitectPortfolioStudioPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onSectionSelected: (section) {
          if (section == 'My Leads') setState(() => _selectedIndex = 1);
          if (section == 'My Designs') setState(() => _selectedIndex = 5);
        },
      ),
      5 => ArchitectDesignLibraryPage(
        onBack: () => setState(() => _selectedIndex = 0),
        onUpload: () => setState(() => _selectedIndex = 8),
        onSectionSelected: (section) {
          if (section == 'My Leads') setState(() => _selectedIndex = 1);
          if (section == 'Portfolio') setState(() => _selectedIndex = 4);
        },
      ),
      6 => ArchitectServicesRatesPage(
        onBack: () => setState(() => _selectedIndex = 0),
      ),
      7 => ArchitectProfilePage(onSignOut: _signOut),
      8 => ArchitectDesignUploadPage(
        onBack: () => setState(() => _selectedIndex = 5),
        onUploaded: () => setState(() => _selectedIndex = 5),
      ),
      9 => ArchitectInspirationGalleryPage(
        onBack: () => setState(() => _selectedIndex = 0),
      ),
      10 => ArchitectDashboardProfilePage(
        onBack: () => setState(() => _selectedIndex = 0),
        onOpenServices: () => setState(() => _selectedIndex = 6),
      ),
      _ => const SizedBox.shrink(),
    };
  }

>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  ResponsivePageData _navData(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    return ResponsivePageData(
      width: size.width,
      height: size.height,
      scaleX: size.width / 375,
      scaleY: size.height / 812,
      topOffset: padding.top,
      bottomOffset: padding.bottom,
    );
  }

  FabricatorNavTab get _activeNavTab {
    return switch (_selectedIndex) {
      1 => FabricatorNavTab.bids,
      2 => FabricatorNavTab.projects,
      3 => FabricatorNavTab.profile,
      5 => FabricatorNavTab.estimates,
      7 => FabricatorNavTab.profile,
      _ => FabricatorNavTab.home,
    };
  }

  void _onNavSelected(FabricatorNavTab tab) {
    final index = switch (tab) {
      FabricatorNavTab.home => 0,
      FabricatorNavTab.estimates => 5,
      FabricatorNavTab.bids => 1,
      FabricatorNavTab.projects => 2,
      FabricatorNavTab.profile => 3,
    };
    _openIndex(index);
  }

  void _openIndex(int index) {
    // The settings menu is a safe, guest-readable surface. Its individual
    // actions still perform their own auth or verification checks.
    if (index == 0 || index == 3 || index == 7 || index == 9) {
      setState(() => _selectedIndex = index);
      return;
    }
    _openProtectedIndex(index);
  }

  Future<void> _openProtectedIndex(
    int index, {
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your Designer account.',
  }) async {
    final viewOnlyDestination = isArchitectViewOnlyDestination(index);
    final granted = await DesignerAccessCoordinator.require(
      context,
      policy: viewOnlyDestination
          ? ProfessionalAccessPolicy.profileView
          : ProfessionalAccessPolicy.verifiedOnly,
      title: title,
      message: message.replaceAll('Architect', 'Designer'),
    );
    if (!mounted || !granted) return;
    await ArchitectWorkspaceStore.instance.load();
    if (!mounted) return;
    setState(() => _selectedIndex = index);
  }

  Future<void> _signOut() async {
    // Keep the shared phone/OTP flow on the Architect branch after logout,
    // matching the role persistence used by the Fabricator profile flow.
    await LocalStorageService.instance.setSelectedAuthRole('architect');
    await ArchitectWorkspaceStore.instance.clearActiveSession();
    await getIt<SignOutUseCase>()();
    if (!mounted) return;
    setState(() => _selectedIndex = 0);
  }
}

class _ArchitectDrawer extends StatelessWidget {
  const _ArchitectDrawer({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedFor(context);
    return Drawer(
      width: 320,
      backgroundColor: AppColors.pageBackground(context),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            ArchitectReveal(
              duration: const Duration(milliseconds: 520),
              distance: 12,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A0F172A),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: Color(0xFFEAF4EF),
                      child: Icon(
                        Icons.architecture_rounded,
                        color: Color(0xFF3F7F62),
                        size: 30,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Designer workspace',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Shape your studio. Attract better projects.',
                      style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'WORKSPACE',
              style: TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            _DrawerItem(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              selected: selectedIndex == 0,
              onTap: () => onSelected(0),
            ),
            const SizedBox(height: 18),
            Divider(color: AppColors.borderFor(context)),
            const SizedBox(height: 8),
            Text(
              'STUDIO TOOLS',
              style: TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            _DrawerItem(
              icon: Icons.photo_library_outlined,
              label: 'Portfolio studio',
              selected: selectedIndex == 4,
              onTap: () => onSelected(4),
            ),
            _DrawerItem(
              icon: Icons.design_services_outlined,
              label: 'Catalogue',
              selected: selectedIndex == 5,
              onTap: () => onSelected(5),
            ),
            _DrawerItem(
              icon: Icons.auto_awesome_mosaic_outlined,
              label: 'Inspiration gallery',
              selected: selectedIndex == 9,
              onTap: () => onSelected(9),
            ),
            _DrawerItem(
              icon: Icons.add_photo_alternate_outlined,
              label: 'Upload design',
              selected: selectedIndex == 8,
              onTap: () => onSelected(8),
            ),
            _DrawerItem(
              icon: Icons.auto_awesome_outlined,
              label: "Let's calculate",
              selected: false,
              onTap: () => showComingSoonSheet(
                context,
                title: 'Coming soon',
                message: "Let's Calculate will be available soon.",
              ),
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              selected: selectedIndex == 7,
              onTap: () => onSelected(7),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceFor(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderFor(context)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: AppColors.primaryGrEnd,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Build a profile that feels as considered as your work.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final active = AppColors.primaryGrEnd;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: selected
            ? AppColors.primaryGrStart.withValues(alpha: 0.12)
            : null,
        leading: Icon(
          icon,
          color: selected ? active : AppColors.mutedFor(context),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? active : AppColors.textFor(context),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ArchitectLeadsPage extends StatelessWidget {
  const _ArchitectLeadsPage({
    required this.onBack,
    required this.onSectionSelected,
  });

  final VoidCallback onBack;
  final ValueChanged<String> onSectionSelected;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return SafeArea(
      child: ArchitectReveal(
        child: StreamBuilder<List<ArchitectInquiry>>(
          stream: ArchitectInquiryRepository.instance.watchArchitectInquiries(
            uid,
          ),
          builder: (context, snapshot) {
            final leads = snapshot.data ?? const <ArchitectInquiry>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                ArchitectWorkspaceChrome(
                  title: 'Messages',
                  selected: '',
                  onBack: onBack,
                  onSectionSelected: onSectionSelected,
                  sectionLabels: const [],
                ),
                const SizedBox(height: 18),
                const ArchitectWorkspaceSearch(hint: 'Search leads...'),
                const SizedBox(height: 20),
                Text(
                  'Homeowner inquiries',
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (snapshot.hasError)
                  const Text('Leads could not be loaded. Please try again.'),
                if (!snapshot.hasError && leads.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Text(
                        'No homeowner inquiries yet. New requests will appear here automatically.',
                      ),
                    ),
                  ),
                for (final lead in leads)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                      // Open the conversation directly. Leads no longer stop
                      // at an intermediate details sheet before messaging.
                      onTap: () => showArchitectInquiryChat(context, lead),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFEAF4EF),
                        child: Icon(
                          Icons.person_outline,
                          color: Color(0xFF4F9672),
                        ),
                      ),
                      title: Text(
                        lead.homeownerName,
                        style: TextStyle(
                          fontWeight: lead.architectUnread
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${lead.projectTitle} · ${lead.location.isEmpty ? 'Location not provided' : lead.location}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            lead.status,
                            style: const TextStyle(
                              color: Color(0xFF4F9672),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          if (lead.architectUnread) ...[
                            const SizedBox(height: 6),
                            const Icon(
                              Icons.circle,
                              size: 9,
                              color: Color(0xFF4F9672),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

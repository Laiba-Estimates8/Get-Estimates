import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_dashboard_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_profile_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    final pages = <Widget>[
      ArchitectDashboardScreen(
        onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      const _ArchitectLeadsPage(),
      const ArchitectProjectsPage(),
      const ArchitectProfilePage(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.pageBackground(context),
      drawer: _ArchitectDrawer(
        selectedIndex: _selectedIndex,
        onSelected: (index) {
          Navigator.of(context).pop();
          setState(() => _selectedIndex = index);
        },
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: _ArchitectBottomNav(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
      ),
    );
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
            Container(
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
                    child: Icon(Icons.architecture, color: Color(0xFF3F7F62)),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Architect workspace',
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
            _DrawerItem(
              icon: Icons.inbox_outlined,
              label: 'Homeowner leads',
              selected: selectedIndex == 1,
              onTap: () => onSelected(1),
              badge: '5',
            ),
            _DrawerItem(
              icon: Icons.folder_outlined,
              label: 'My projects',
              selected: selectedIndex == 2,
              onTap: () => onSelected(2),
            ),
            _DrawerItem(
              icon: Icons.person_outline,
              label: 'Architect profile',
              selected: selectedIndex == 3,
              onTap: () => onSelected(3),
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
              onTap: () => _showMessage(context, 'Portfolio studio'),
            ),
            _DrawerItem(
              icon: Icons.design_services_outlined,
              label: 'Design library',
              onTap: () => _showMessage(context, 'Design library'),
            ),
            _DrawerItem(
              icon: Icons.auto_awesome_outlined,
              label: 'Services & rates',
              onTap: () => _showMessage(context, 'Services & rates'),
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () => _showMessage(context, 'Settings'),
            ),
            const SizedBox(height: 12),
            Text(
              'Your architect profile is synced locally with this workspace.',
              style: TextStyle(color: muted, fontSize: 11, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(BuildContext context, String label) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label will be available here.')));
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final String? badge;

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
        trailing: badge == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGrStart,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }
}

class _ArchitectBottomNav extends StatelessWidget {
  const _ArchitectBottomNav({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Home'),
      (Icons.inbox_outlined, 'Leads'),
      (Icons.folder_outlined, 'Projects'),
      (Icons.person_outline, 'Profile'),
    ];
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.borderFor(context)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140F172A),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onSelected(i),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[i].$1,
                          size: 22,
                          color: selectedIndex == i
                              ? AppColors.primaryGrStart
                              : AppColors.mutedFor(context),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selectedIndex == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selectedIndex == i
                                ? AppColors.primaryGrStart
                                : AppColors.mutedFor(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ArchitectLeadsPage extends StatelessWidget {
  const _ArchitectLeadsPage();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return SafeArea(
      child: StreamBuilder<List<ArchitectInquiry>>(
        stream: ArchitectInquiryRepository.instance.watchArchitectInquiries(
          uid,
        ),
        builder: (context, snapshot) {
          final leads = snapshot.data ?? const <ArchitectInquiry>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
            children: [
              Text(
                'Homeowner leads',
                style: TextStyle(
                  color: AppColors.textFor(context),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Review project briefs and respond to the right opportunities.',
                style: TextStyle(color: AppColors.mutedFor(context)),
              ),
              const SizedBox(height: 22),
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
                  child: ListTile(
                    onTap: () => _openInquiry(context, lead),
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF4EF),
                      child: Icon(
                        Icons.person_outline,
                        color: Color(0xFF4F9672),
                      ),
                    ),
                    title: Text(lead.homeownerName),
                    subtitle: Text(
                      '${lead.projectTitle} · ${lead.location.isEmpty ? 'Location not provided' : lead.location}',
                    ),
                    trailing: Text(
                      lead.status,
                      style: const TextStyle(
                        color: Color(0xFF4F9672),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openInquiry(BuildContext context, ArchitectInquiry lead) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lead.projectTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('${lead.homeownerName} · ${lead.projectType}'),
            if (lead.areaSqFt != null) Text('${lead.areaSqFt} sq. ft.'),
            const SizedBox(height: 12),
            Text(
              lead.description.isEmpty
                  ? 'No additional brief provided.'
                  : lead.description,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                await ArchitectInquiryRepository.instance.updateStatus(
                  inquiryId: lead.id,
                  status: 'responded',
                );
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
              icon: const Icon(Icons.reply_outlined),
              label: const Text('Mark as responded'),
            ),
          ],
        ),
      ),
    );
  }
}

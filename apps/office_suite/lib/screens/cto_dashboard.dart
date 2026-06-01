import 'package:flutter/material.dart';
import 'package:office_suite/screens/super_admin_dashboard.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';

/// CTO — full Command & Control access (same modules as Super Admin) with
/// company-wide employee messaging.
class CTODashboard extends StatelessWidget {
  const CTODashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'CTO',
      icon: Icons.corporate_fare_outlined,
      subtitle: 'Chief Technology Officer — full system access',
      role: 'CTO',
      capabilities: const [
        'All Office Suite modules (same as Super Admin).',
        'Message any employee in any department.',
        'Full visibility into operations, finance, and HR data.',
      ],
      homeBuilder: (context, role) => const SuperAdminHomeView(),
    );
  }
}

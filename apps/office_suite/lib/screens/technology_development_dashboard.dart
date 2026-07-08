import 'package:flutter/material.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';

class TechnologyDevelopmentDashboard extends StatelessWidget {
  const TechnologyDevelopmentDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page('technology_development_dashboard_build');
    return RoleDashboardWithModules(
      title: 'Technology Development',
      icon: Icons.developer_mode_outlined,
      subtitle: 'Integrations and internal collaboration',
      role: 'TechnologyDevelopment',
      capabilities: const [
        'Submit daily task updates with files for CTO review.',
        'Monitor API and integration connectivity.',
        'Coordinate internally through employee messaging.',
        'Reach HR for department support requests.',
      ],
      homeBuilder: (context, role) => const _TechnologyDevelopmentHomeView(),
    );
  }
}

class _TechnologyDevelopmentHomeView extends StatelessWidget {
  const _TechnologyDevelopmentHomeView();

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page('technology_development_home_build');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Technology Development',
            style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Use the department workspace for integrations, team coordination, and HR support.',
            style: AppText.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: const [
              _TechShortcutCard(
                title: 'Daily Tasks',
                subtitle: 'Send work updates, files, and brief notes to CTO.',
                icon: Icons.today_outlined,
                route: routeDailyTasks,
                color: Color(0xFF0F172A),
              ),
              _TechShortcutCard(
                title: 'API Connections',
                subtitle: 'Review endpoint and integration health.',
                icon: Icons.settings_ethernet_outlined,
                route: routeApiConnections,
                color: Color(0xFF0F766E),
              ),
              _TechShortcutCard(
                title: 'Messaging',
                subtitle: 'Collaborate with employees across the office.',
                icon: Icons.forum_outlined,
                route: routeMessaging,
                color: Color(0xFF7C3AED),
              ),
              _TechShortcutCard(
                title: 'Reach HR',
                subtitle: 'Open HR support conversations when needed.',
                icon: Icons.contact_support_outlined,
                route: routeReachHr,
                color: Color(0xFFB45309),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TechShortcutCard extends StatelessWidget {
  const _TechShortcutCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.color,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => RoleDashboardWithModules.openModule(context, route),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

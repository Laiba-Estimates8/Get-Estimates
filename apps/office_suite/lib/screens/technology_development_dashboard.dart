import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/widgets/animated_card.dart';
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

class _TechnologyDevelopmentHomeView extends StatefulWidget {
  const _TechnologyDevelopmentHomeView();

  @override
  State<_TechnologyDevelopmentHomeView> createState() =>
      _TechnologyDevelopmentHomeViewState();
}

class _TechnologyDevelopmentHomeViewState
    extends State<_TechnologyDevelopmentHomeView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page('technology_development_home_build');
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FadeSlideIn(child: _TechnologyHero(controller: _pulseController)),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 980 ? 4 : (width >= 620 ? 2 : 1);
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: columns,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: columns == 1 ? 3.5 : 1.55,
                      children: const [
                        _TechShortcutCard(
                          title: 'Daily Tasks',
                          subtitle: 'Submit work updates, files, and notes.',
                          metric: 'CTO review',
                          icon: Icons.today_outlined,
                          route: routeDailyTasks,
                          color: Color(0xFF1D4ED8),
                        ),
                        _TechShortcutCard(
                          title: 'API Connections',
                          subtitle: 'Review endpoint and integration health.',
                          metric: 'Live checks',
                          icon: Icons.settings_ethernet_outlined,
                          route: routeApiConnections,
                          color: Color(0xFF0F766E),
                        ),
                        _TechShortcutCard(
                          title: 'Messaging',
                          subtitle: 'Coordinate with office employees.',
                          metric: 'Team chat',
                          icon: Icons.forum_outlined,
                          route: routeMessaging,
                          color: Color(0xFF6D5DF6),
                        ),
                        _TechShortcutCard(
                          title: 'Reach HR',
                          subtitle: 'Open support conversations when needed.',
                          metric: 'HR support',
                          icon: Icons.contact_support_outlined,
                          route: routeReachHr,
                          color: Color(0xFFD97706),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                child: const _TechWorkflowStrip(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TechnologyHero extends StatelessWidget {
  const _TechnologyHero({required this.controller});

  final Animation<double> controller;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _CircuitHeroPainter(progress: controller.value),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E4D3B), Color(0xFF4A8B6D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 720;
                  final icon = Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.developer_mode_outlined,
                      color: Colors.white,
                      size: 28,
                    ),
                  );
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Technology Development',
                        style: AppText.h1.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A focused workspace for integrations, team coordination, and HR support.',
                        style: AppText.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          height: 1.35,
                        ),
                      ),
                    ],
                  );
                  final pills = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _HeroPill(icon: Icons.bolt_outlined, label: 'Fast flow'),
                      _HeroPill(
                        icon: Icons.verified_outlined,
                        label: 'Same logic',
                      ),
                      _HeroPill(
                        icon: Icons.auto_awesome_outlined,
                        label: 'Animated',
                      ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        icon,
                        const SizedBox(height: 14),
                        copy,
                        const SizedBox(height: 16),
                        pills,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      icon,
                      const SizedBox(width: 16),
                      Expanded(child: copy),
                      const SizedBox(width: 16),
                      pills,
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TechShortcutCard extends StatelessWidget {
  const _TechShortcutCard({
    required this.title,
    required this.subtitle,
    required this.metric,
    required this.icon,
    required this.route,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String metric;
  final IconData icon;
  final String route;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: () => RoleDashboardWithModules.openModule(context, route),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.09),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -10,
              top: -10,
              child: Icon(
                icon,
                size: 86,
                color: color.withValues(alpha: 0.055),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_outward_rounded,
                      color: color.withValues(alpha: 0.72),
                      size: 20,
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  metric.toUpperCase(),
                  style: AppText.label.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TechWorkflowStrip extends StatelessWidget {
  const _TechWorkflowStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          final items = const [
            _WorkflowStep(
              icon: Icons.task_alt_outlined,
              title: 'Plan',
              text: 'Record work and file updates',
            ),
            _WorkflowStep(
              icon: Icons.sync_alt_outlined,
              title: 'Connect',
              text: 'Review APIs and service health',
            ),
            _WorkflowStep(
              icon: Icons.groups_2_outlined,
              title: 'Coordinate',
              text: 'Keep office messages in one place',
            ),
            _WorkflowStep(
              icon: Icons.support_agent_outlined,
              title: 'Support',
              text: 'Reach HR without leaving the suite',
            ),
          ];

          if (compact) {
            return Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  items[i],
                  if (i != items.length - 1)
                    Divider(color: AppColors.border.withValues(alpha: 0.7)),
                ],
              ],
            );
          }

          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Expanded(child: items[i]),
                if (i != items.length - 1)
                  Container(
                    width: 1,
                    height: 46,
                    color: AppColors.border.withValues(alpha: 0.75),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _WorkflowStep extends StatelessWidget {
  const _WorkflowStep({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: AppText.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.label.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PressableScale extends StatefulWidget {
  const _PressableScale({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.985 : (_hovered ? 1.018 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: AppDuration.fast,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: AppDuration.fast,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _CircuitHeroPainter extends CustomPainter {
  const _CircuitHeroPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(Offset(size.width * 0.86, -4), 112, ringPaint);
    canvas.drawCircle(Offset(size.width * 0.86, -4), 64, ringPaint);

    final path = Path()
      ..moveTo(size.width * 0.58, size.height * 0.18)
      ..lineTo(size.width * 0.69, size.height * 0.18)
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.18,
        size.width * 0.75,
        size.height * 0.46,
      )
      ..lineTo(size.width * 0.75, size.height * 0.74)
      ..lineTo(size.width * 0.92, size.height * 0.74);

    canvas.drawPath(path, ringPaint);

    final metric = path.computeMetrics().first;
    final distance = metric.length * progress;
    final segment = metric.extractPath(
      math.max(0, distance - 58),
      math.min(metric.length, distance),
    );
    canvas.drawPath(segment, glowPaint);

    for (final point in <Offset>[
      Offset(size.width * 0.58, size.height * 0.18),
      Offset(size.width * 0.75, size.height * 0.46),
      Offset(size.width * 0.92, size.height * 0.74),
    ]) {
      canvas.drawCircle(point, 4, Paint()..color = Colors.white24);
      canvas.drawCircle(point, 2, Paint()..color = Colors.white70);
    }
  }

  @override
  bool shouldRepaint(_CircuitHeroPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

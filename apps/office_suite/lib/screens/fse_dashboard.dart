import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/modules/tasks/screens/tasks_screen.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/theme/app_theme.dart';

class FSEDashboard extends StatelessWidget {
  const FSEDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Field Sales Executive (FSE)',
      icon: Icons.engineering,
      subtitle: 'Assigned leads and tasks only',
      role: 'FSE',
      capabilities: const [
        'View tasks assigned by Sales Manager.',
        'Track pending, active, and completed work.',
        'Update task progress in real time.',
      ],
      homeBuilder: (context, role) => const _FSEHomeView(),
    );
  }
}

class _FSEHomeView extends StatefulWidget {
  const _FSEHomeView();

  @override
  State<_FSEHomeView> createState() => _FSEHomeViewState();
}

class _FSEHomeViewState extends State<_FSEHomeView> {
  final _auth = AuthService();
  final _tasks = TasksService();

  String _normStatus(String status) => status.toLowerCase().replaceAll(' ', '');

  Set<String> _assignmentKeys(String uid, Map<String, dynamic>? userData) {
    final keys = <String>{};
    void addKey(String? v) {
      final x = (v ?? '').trim();
      if (x.isEmpty) return;
      keys.add(x);
      keys.add(x.toLowerCase());
      keys.add(x.toUpperCase());
    }

    final email = _auth.currentUser?.email?.trim() ?? '';
    final emailLocal = email.contains('@') ? email.split('@').first : email;
    addKey(uid);
    addKey(emailLocal);
    addKey(userData?['employeeId']?.toString());
    addKey(userData?['uid']?.toString());
    return keys;
  }

  void _openMyTasks(String status) {
    TasksScreen.queueFseStatus(status);
    RoleDashboardWithModules.openModule(context, routeTasks);
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return const Center(child: Text('No signed-in user.'));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnap) {
        final assignedKeys = _assignmentKeys(uid, userSnap.data?.data());
        return StreamBuilder<QuerySnapshot>(
          stream: _tasks.getTasksStream(),
          builder: (context, taskSnap) {
            final allTasks = taskSnap.hasData
                ? taskSnap.data!.docs
                    .map(TaskModel.fromFirestore)
                    .where((t) => assignedKeys.contains(t.assignedTo.trim()))
                    .toList()
                : <TaskModel>[];

            final completed = allTasks
                .where((t) =>
                    _normStatus(t.status) == _normStatus(TaskStatus.completed))
                .length;
            final active = allTasks
                .where((t) =>
                    _normStatus(t.status) == _normStatus(TaskStatus.inProgress))
                .length;
            final pending = allTasks
                .where((t) =>
                    _normStatus(t.status) == _normStatus(TaskStatus.pending))
                .length;

            final activeTasks = allTasks
                .where((t) =>
                    _normStatus(t.status) == _normStatus(TaskStatus.inProgress))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Stats ──
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 760;
                      final cards = [
                        AnimatedStatCard(
                          title: 'Completed',
                          value: '$completed',
                          icon: Icons.check_circle_outline,
                          color: AppColors.success,
                          onTap: () => _openMyTasks(TaskStatus.completed),
                          sparkPoints: const [
                            0.2,
                            0.4,
                            0.5,
                            0.7,
                            0.65,
                            0.8,
                            0.9,
                            0.95
                          ],
                        ),
                        AnimatedStatCard(
                          title: 'Active Tasks',
                          value: '$active',
                          icon: Icons.play_circle_outline,
                          color: AppColors.chartOrange,
                          onTap: () => _openMyTasks(TaskStatus.inProgress),
                          sparkPoints: const [
                            0.3,
                            0.5,
                            0.6,
                            0.5,
                            0.7,
                            0.65,
                            0.8,
                            0.75
                          ],
                        ),
                        AnimatedStatCard(
                          title: 'Pending',
                          value: '$pending',
                          icon: Icons.hourglass_empty_outlined,
                          color: AppColors.chartBlue,
                          onTap: () => _openMyTasks(TaskStatus.pending),
                          sparkPoints: const [
                            0.8,
                            0.65,
                            0.7,
                            0.55,
                            0.5,
                            0.4,
                            0.35,
                            0.3
                          ],
                        ),
                      ];

                      if (compact) {
                        return Column(
                          children: [
                            cards[0],
                            const SizedBox(height: 10),
                            cards[1],
                            const SizedBox(height: 10),
                            cards[2],
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 10),
                          Expanded(child: cards[1]),
                          const SizedBox(width: 10),
                          Expanded(child: cards[2]),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  AppSectionHeader(
                      title: 'Active Tasks',
                      subtitle: 'Tasks currently in progress'),
                  const SizedBox(height: 10),
                  if (activeTasks.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child:
                            Center(child: Text('No active tasks right now.')),
                      ),
                    )
                  else
                    ...activeTasks.map((task) => _FSETaskCard(task: task)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _FSETaskCard extends StatelessWidget {
  const _FSETaskCard({required this.task});
  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    final color = switch (task.status) {
      TaskStatus.completed => AppColors.success,
      TaskStatus.inProgress => AppColors.chartOrange,
      _ => AppColors.chartBlue,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HoverCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.task_alt, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.taskType,
                      style:
                          AppText.body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    'Created: ${_fmtDate(task.createdAt)}',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
            ),
            _TaskStatusChip(label: task.status),
          ],
        ),
      ),
    );
  }
}

class _TaskStatusChip extends StatelessWidget {
  const _TaskStatusChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (label) {
      TaskStatus.completed => Colors.green,
      TaskStatus.inProgress => Colors.orange,
      _ => Colors.blue,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

String _fmtDate(DateTime d) {
  final m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

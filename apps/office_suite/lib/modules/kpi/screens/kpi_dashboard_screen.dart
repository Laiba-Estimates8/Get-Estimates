import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';

class KPIDashboardScreen extends StatelessWidget {
  const KPIDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'KPI Dashboard',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            StreamBuilder<QuerySnapshot>(
              stream: LeadsService().getLeadsStream(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _KpiCard(
                  title: 'Total Leads',
                  value: count.toString(),
                  icon: Icons.person_search,
                  color: Colors.blue,
                );
              },
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: TasksService().getTasksStream(),
              builder: (context, snapshot) {
                final total = snapshot.hasData ? snapshot.data!.docs.length : 0;
                final completed = snapshot.hasData
                    ? snapshot.data!.docs
                          .where(
                            (d) => (d.data() as Map)['status'] == 'Completed',
                          )
                          .length
                    : 0;
                return _KpiCard(
                  title: 'Tasks',
                  value: '$completed / $total completed',
                  icon: Icons.task_alt,
                  color: Colors.green,
                );
              },
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: VettingRequestsService().getVettingRequestsStream(),
              builder: (context, snapshot) {
                final total = snapshot.hasData ? snapshot.data!.docs.length : 0;
                final completed = snapshot.hasData
                    ? snapshot.data!.docs
                          .where(
                            (d) => (d.data() as Map)['status'] == 'Completed',
                          )
                          .length
                    : 0;
                return _KpiCard(
                  title: 'Vetting Requests',
                  value: '$completed / $total completed',
                  icon: Icons.fact_check,
                  color: Colors.orange,
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Aggregated from Leads, Tasks, Vetting Requests, and Attendance.',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              radius: 28,
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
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

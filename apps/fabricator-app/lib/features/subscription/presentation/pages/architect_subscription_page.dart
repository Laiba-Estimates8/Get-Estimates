import 'package:app/core/di/injector.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/subscription/presentation/cubit/architect_subscription_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class ArchitectSubscriptionPage extends StatelessWidget {
  const ArchitectSubscriptionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ArchitectSubscriptionCubit>()..start(),
      child: Scaffold(
        backgroundColor: AppColors.pageBackground(context),
        appBar: AppBar(
          title: const Text('Architect Subscription'),
          centerTitle: true,
          backgroundColor: AppColors.pageBackground(context),
        ),
        body: BlocBuilder<ArchitectSubscriptionCubit, ArchitectSubscriptionState>(
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error.isNotEmpty) {
              return Center(child: Text(state.error));
            }
            final data = state.subscription;
            final status = (data?['status'] ?? 'not_enrolled').toString();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Architect Membership',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _statusLabel(status),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _StatusCard(data: data, status: status),
                const SizedBox(height: 18),
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'How activation works',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          data == null
                              ? 'Your Architect subscription is managed securely by the Get Estimates Office Suite. Contact support or your account manager to start a trial or activate membership.'
                              : 'Your subscription lifecycle is managed by the Get Estimates Office Suite. Status changes appear here automatically.',
                          style: const TextStyle(height: 1.45),
                        ),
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

  static String _statusLabel(String status) => switch (status) {
    'trialing' => 'Free trial active',
    'active' => 'Membership active',
    'grace_period' => 'Grace period',
    'revoked' => 'Membership inactive',
    _ => 'Not enrolled',
  };
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.data, required this.status});
  final Map<String, dynamic>? data;
  final String status;

  @override
  Widget build(BuildContext context) {
    final endDate =
        data?['currentPeriodEndAt'] ??
        data?['trialEndsAt'] ??
        data?['graceEndsAt'];
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Subscription status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            _row('Status', ArchitectSubscriptionPage._statusLabel(status)),
            if (endDate is Timestamp) ...[
              const Divider(height: 26),
              _row(
                'Valid until',
                DateFormat('dd MMM yyyy').format(endDate.toDate()),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Row(
    children: [
      Expanded(child: Text(label)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}

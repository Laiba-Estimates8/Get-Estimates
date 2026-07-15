import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/modules/subscriptions/screens/subscription_management_page.dart';
import 'package:office_suite/modules/subscriptions/screens/subscription_payment_proof_review_page.dart';

class FabricatorSubscriptionsScreen extends StatefulWidget {
  const FabricatorSubscriptionsScreen({super.key});

  @override
  State<FabricatorSubscriptionsScreen> createState() =>
      _FabricatorSubscriptionsScreenState();
}

class _FabricatorSubscriptionsScreenState
    extends State<FabricatorSubscriptionsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _backfillRunning = false;
  _SubscriptionInnerView _innerView = _SubscriptionInnerView.overview;

  Future<void> _runBackfillSubscriptions() async {
    if (_backfillRunning) return;
    setState(() => _backfillRunning = true);
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'backfillFabricatorSubscriptionRecords',
      );
      final result = await callable.call(<String, Object?>{'batchSize': 100});
      final data = Map<String, dynamic>.from(
        (result.data as Map?) ?? const <String, dynamic>{},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backfill complete. Seeded ${data['createdCount'] ?? 0}, existing ${data['existingCount'] ?? 0}, contact-admin ${data['contactAdminCount'] ?? 0}.',
          ),
        ),
      );
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message?.trim().isNotEmpty == true
                ? error.message!.trim()
                : 'Subscription backfill failed.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Subscription backfill failed.'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _backfillRunning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_innerView == _SubscriptionInnerView.paymentProofReview) {
      return _embeddedPageFrame(
        title: 'Payment Proof Review',
        subtitle:
            'Inspect uploaded screenshots and approve or reject requests without leaving the Office Suite shell.',
        child: SubscriptionPaymentProofReviewPage(
          embedded: true,
          onBack: () =>
              setState(() => _innerView = _SubscriptionInnerView.overview),
        ),
      );
    }
    if (_innerView == _SubscriptionInnerView.subscriptionManagement) {
      return _embeddedPageFrame(
        title: 'Subscription Management',
        subtitle:
            'Manage payment destination details, monthly and yearly plans, and subscription lifecycle actions from the same shell.',
        child: SubscriptionManagementPage(
          embedded: true,
          onBack: () =>
              setState(() => _innerView = _SubscriptionInnerView.overview),
        ),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('fabricator_subscriptions').snapshots(),
      builder: (context, subscriptionsSnapshot) {
        final subscriptions = subscriptionsSnapshot.data?.docs ?? const [];
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('fabricator_subscription_payment_requests')
              .snapshots(),
          builder: (context, requestsSnapshot) {
            final requests = requestsSnapshot.data?.docs ?? const [];
            final pendingProofCount = requests.where((doc) {
              final status = (doc.data()['status'] ?? '').toString().trim();
              return status == 'submitted' || status == 'pending';
            }).length;
            final approvedProofCount = requests.where((doc) {
              final status = (doc.data()['status'] ?? '').toString().trim();
              return status == 'approved';
            }).length;
            final activeSubscriptionCount = subscriptions.where((doc) {
              final status = (doc.data()['status'] ?? '').toString().trim();
              return status == 'active';
            }).length;
            final trialSubscriptionCount = subscriptions.where((doc) {
              final status = (doc.data()['status'] ?? '').toString().trim();
              return status == 'trialing';
            }).length;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionCard(
                  title: 'Subscription Overview',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _summaryTile(
                        context,
                        title: 'Pending Payment Proofs',
                        value: pendingProofCount.toString(),
                        icon: Icons.receipt_long_outlined,
                        color: Colors.orange,
                      ),
                      _summaryTile(
                        context,
                        title: 'Approved Proofs',
                        value: approvedProofCount.toString(),
                        icon: Icons.verified_outlined,
                        color: Colors.green,
                      ),
                      _summaryTile(
                        context,
                        title: 'Active Subscriptions',
                        value: activeSubscriptionCount.toString(),
                        icon: Icons.workspace_premium_outlined,
                        color: Colors.blue,
                      ),
                      _summaryTile(
                        context,
                        title: 'Trial Subscriptions',
                        value: trialSubscriptionCount.toString(),
                        icon: Icons.hourglass_top_outlined,
                        color: Colors.deepPurple,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Backfill Missing Records',
                  trailing: FilledButton.icon(
                    onPressed: _backfillRunning
                        ? null
                        : _runBackfillSubscriptions,
                    icon: _backfillRunning
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_outlined),
                    label: Text(_backfillRunning ? 'Running' : 'Run Backfill'),
                  ),
                  child: const Text(
                    'Seed missing Fabricator subscription records from users/{uid}.createdAt for older accounts that predate the automatic trigger.',
                  ),
                ),
                const SizedBox(height: 16),
                _navigationCard(
                  context: context,
                  title: 'Payment Proof Review',
                  subtitle:
                      'Open the proof queue, inspect uploaded screenshots clearly, and approve or reject each request from a focused review page.',
                  badge: pendingProofCount == 0
                      ? 'No pending proofs'
                      : '$pendingProofCount pending',
                  icon: Icons.image_search_outlined,
                  actionLabel: 'Open Payment Proofs',
                  onTap: () {
                    setState(
                      () => _innerView =
                          _SubscriptionInnerView.paymentProofReview,
                    );
                  },
                ),
                const SizedBox(height: 16),
                _navigationCard(
                  context: context,
                  title: 'Subscription Management',
                  subtitle:
                      'Manage payment destination details, monthly and yearly plans, and Fabricator subscription lifecycle actions from one dedicated page.',
                  badge: '${subscriptions.length} records',
                  icon: Icons.settings_suggest_outlined,
                  actionLabel: 'Open Subscription Manager',
                  onTap: () {
                    setState(
                      () => _innerView =
                          _SubscriptionInnerView.subscriptionManagement,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _embeddedPageFrame({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Wrap(
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => setState(
                  () => _innerView = _SubscriptionInnerView.overview,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back to Overview'),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: child),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) ...[trailing],
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _summaryTile(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navigationCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        badge,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey.shade700, height: 1.35),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward_outlined),
                label: Text(actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _SubscriptionInnerView {
  overview,
  paymentProofReview,
  subscriptionManagement,
}

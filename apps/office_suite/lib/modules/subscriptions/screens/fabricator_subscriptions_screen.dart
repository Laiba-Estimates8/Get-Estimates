import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/modules/subscriptions/screens/subscription_management_page.dart';
import 'package:office_suite/modules/subscriptions/screens/subscription_payment_proof_review_page.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';

class FabricatorSubscriptionsScreen extends StatefulWidget {
  const FabricatorSubscriptionsScreen({super.key});

  @override
  State<FabricatorSubscriptionsScreen> createState() =>
      _FabricatorSubscriptionsScreenState();
}

class _FabricatorSubscriptionsScreenState
    extends State<FabricatorSubscriptionsScreen>
    with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  bool _backfillRunning = false;
  _SubscriptionInnerView _innerView = _SubscriptionInnerView.overview;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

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
              padding: EdgeInsets.fromLTRB(
                adaptivePagePadding(context),
                18,
                adaptivePagePadding(context),
                28,
              ),
              children: [
                _subscriptionHero(
                  subscriptions: subscriptions.length,
                  pendingProofs: pendingProofCount,
                ),
                const SizedBox(height: 18),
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
                        index: 0,
                      ),
                      _summaryTile(
                        context,
                        title: 'Approved Proofs',
                        value: approvedProofCount.toString(),
                        icon: Icons.verified_outlined,
                        color: Colors.green,
                        index: 1,
                      ),
                      _summaryTile(
                        context,
                        title: 'Active Subscriptions',
                        value: activeSubscriptionCount.toString(),
                        icon: Icons.workspace_premium_outlined,
                        color: AppColors.primary,
                        index: 2,
                      ),
                      _summaryTile(
                        context,
                        title: 'Trial Subscriptions',
                        value: trialSubscriptionCount.toString(),
                        icon: Icons.hourglass_top_outlined,
                        color: Colors.deepPurple,
                        index: 3,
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
                  index: 0,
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
                  index: 1,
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

  Widget _subscriptionHero({
    required int subscriptions,
    required int pendingProofs,
  }) {
    return AnimatedBuilder(
      animation: Listenable.merge([_entranceController, _ambientController]),
      builder: (context, _) {
        final reveal = Curves.easeOutCubic.transform(_entranceController.value);
        return Transform.translate(
          offset: Offset(0, 18 * (1 - reveal)),
          child: Opacity(
            opacity: _entranceController.value,
            child: Container(
              height: 176,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0B4033),
                    Color(0xFF176149),
                    Color(0xFF388A69),
                  ],
                ),
                borderRadius: BorderRadius.circular(27),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF123F32).withValues(alpha: .22),
                    blurRadius: 28,
                    offset: const Offset(0, 13),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -70 + (_ambientController.value * 24),
                    top: -120 + (_ambientController.value * 14),
                    child: const _SubscriptionRing(size: 280),
                  ),
                  Positioned(
                    right: 290 - (_ambientController.value * 18),
                    bottom: -120 + (_ambientController.value * 12),
                    child: const _SubscriptionRing(size: 200),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(26),
                    child: Row(
                      children: [
                        Transform.scale(
                          scale: 1 + (_ambientController.value * .05),
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(23),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .2),
                              ),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                        const SizedBox(width: 21),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Fabricator Subscriptions',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.55,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Manage plans, payment proofs, and subscription lifecycles from one workspace.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .76),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 15),
                              Row(
                                children: [
                                  _SubscriptionHeroMetric(
                                    icon: Icons.folder_copy_outlined,
                                    value: '$subscriptions',
                                    label: 'Records',
                                  ),
                                  const SizedBox(width: 9),
                                  _SubscriptionHeroMetric(
                                    icon: Icons.pending_actions_outlined,
                                    value: '$pendingProofs',
                                    label: 'Proofs pending',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFB9F6D6,
                            ).withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(
                                0xFFB9F6D6,
                              ).withValues(alpha: .28),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.sync_rounded,
                                color: Color(0xFFB9F6D6),
                                size: 16,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'LIFECYCLE SYNC',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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
    required int index,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        (.12 + (index * .08)).clamp(0.0, .5),
        (.5 + (index * .08)).clamp(.55, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return SizedBox(
      width: 245,
      child: FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .18),
            end: Offset.zero,
          ).animate(animation),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: color.withValues(alpha: .24)),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: .08),
                  blurRadius: 17,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
    required int index,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        (.35 + (index * .1)).clamp(0.0, .6),
        (.78 + (index * .1)).clamp(.8, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(animation),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDCE8E1)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF123F32).withValues(alpha: .07),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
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
      ),
    );
  }
}

class _SubscriptionRing extends StatelessWidget {
  const _SubscriptionRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: .07),
          width: 2,
        ),
      ),
    );
  }
}

class _SubscriptionHeroMetric extends StatelessWidget {
  const _SubscriptionHeroMetric({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFB9F6D6), size: 15),
          const SizedBox(width: 7),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .66),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

enum _SubscriptionInnerView {
  overview,
  paymentProofReview,
  subscriptionManagement,
}

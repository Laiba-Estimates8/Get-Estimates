import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';

class ArchitectSubscriptionsScreen extends StatefulWidget {
  const ArchitectSubscriptionsScreen({super.key});

  @override
  State<ArchitectSubscriptionsScreen> createState() =>
      _ArchitectSubscriptionsScreenState();
}

class _ArchitectSubscriptionsScreenState
    extends State<ArchitectSubscriptionsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _busyArchitectId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _applyAction(
    String architectId,
    Map<String, dynamic> architect,
    String action,
  ) async {
    if (_busyArchitectId != null) return;
    final label = switch (action) {
      'grant_trial' => 'grant a 30-day trial',
      'activate' => 'activate the subscription for 30 days',
      'grace' => 'start a 7-day grace period',
      'revoke' => 'revoke subscription access',
      _ => action,
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm subscription change'),
        content: Text(
          'Do you want to $label for ${_architectName(architect)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyArchitectId = architectId);
    final now = DateTime.now();
    final data = <String, Object?>{
      'architectId': architectId,
      'ownerUid': architectId,
      'accountRole': 'architect',
      'providerRole': 'architect',
      'architectName': _architectName(architect),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': 'office_suite',
    };
    switch (action) {
      case 'grant_trial':
        data.addAll({
          'status': 'trialing',
          'trialStartedAt': Timestamp.fromDate(now),
          'trialEndsAt': Timestamp.fromDate(now.add(const Duration(days: 30))),
          'currentPeriodEndAt': null,
          'graceEndsAt': null,
        });
        break;
      case 'activate':
        data.addAll({
          'status': 'active',
          'subscriptionStartedAt': Timestamp.fromDate(now),
          'currentPeriodStartAt': Timestamp.fromDate(now),
          'currentPeriodEndAt': Timestamp.fromDate(
            now.add(const Duration(days: 30)),
          ),
          'trialEndsAt': null,
          'graceEndsAt': null,
        });
        break;
      case 'grace':
        data.addAll({
          'status': 'grace_period',
          'graceStartedAt': Timestamp.fromDate(now),
          'graceEndsAt': Timestamp.fromDate(now.add(const Duration(days: 7))),
        });
        break;
      case 'revoke':
        data.addAll({
          'status': 'revoked',
          'revokedAt': Timestamp.fromDate(now),
          'trialEndsAt': null,
          'currentPeriodEndAt': null,
          'graceEndsAt': null,
        });
        break;
    }

    try {
      await _firestore
          .collection('architect_subscriptions')
          .doc(architectId)
          .set(data, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Architect subscription updated: $label.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Subscription update failed: $error'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyArchitectId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('users')
          .where('role', isEqualTo: 'architect')
          .snapshots(),
      builder: (context, architectSnapshot) {
        if (architectSnapshot.hasError) {
          return _ErrorView(message: architectSnapshot.error.toString());
        }
        if (!architectSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('architect_subscriptions').snapshots(),
          builder: (context, subscriptionSnapshot) {
            if (subscriptionSnapshot.hasError) {
              return _ErrorView(message: subscriptionSnapshot.error.toString());
            }
            if (!subscriptionSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final subscriptions = <String, Map<String, dynamic>>{
              for (final doc in subscriptionSnapshot.data!.docs)
                doc.id: doc.data(),
            };
            final architects =
                architectSnapshot.data!.docs.where((doc) {
                  final data = doc.data();
                  final search = <String>[
                    doc.id,
                    _architectName(data),
                    '${data['email'] ?? ''}',
                    '${data['phoneNumber'] ?? data['phone'] ?? ''}',
                  ].join(' ').toLowerCase();
                  return search.contains(_query);
                }).toList()..sort(
                  (a, b) => _architectName(
                    a.data(),
                  ).compareTo(_architectName(b.data())),
                );

            final active = architects.where((doc) {
              return subscriptions[doc.id]?['status'] == 'active';
            }).length;
            final trialing = architects.where((doc) {
              return subscriptions[doc.id]?['status'] == 'trialing';
            }).length;
            final withoutSubscription = architects.where((doc) {
              return !subscriptions.containsKey(doc.id);
            }).length;

            return ListView(
              padding: EdgeInsets.fromLTRB(
                adaptivePagePadding(context),
                18,
                adaptivePagePadding(context),
                30,
              ),
              children: [
                _hero(architects.length, active),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _metric('Architects', architects.length, Icons.groups_2),
                    _metric('Active', active, Icons.verified_outlined),
                    _metric('On trial', trialing, Icons.hourglass_top_outlined),
                    _metric(
                      'Not enrolled',
                      withoutSubscription,
                      Icons.person_off_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search architect by name, email or phone',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (architects.isEmpty)
                  const _EmptyView()
                else
                  for (final architectDoc in architects) ...[
                    _ArchitectSubscriptionCard(
                      architectId: architectDoc.id,
                      architect: architectDoc.data(),
                      subscription: subscriptions[architectDoc.id],
                      busy: _busyArchitectId == architectDoc.id,
                      onAction: (action) => _applyAction(
                        architectDoc.id,
                        architectDoc.data(),
                        action,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _hero(int total, int active) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B4033), Color(0xFF388A69)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 32,
            backgroundColor: Color(0x2FFFFFFF),
            child: Icon(
              Icons.architecture_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Architect Subscriptions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$active active subscriptions across $total Architect accounts.',
                  style: const TextStyle(color: Color(0xFFD8F4E7)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, int value, IconData icon) {
    return SizedBox(
      width: 190,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchitectSubscriptionCard extends StatelessWidget {
  const _ArchitectSubscriptionCard({
    required this.architectId,
    required this.architect,
    required this.subscription,
    required this.busy,
    required this.onAction,
  });

  final String architectId;
  final Map<String, dynamic> architect;
  final Map<String, dynamic>? subscription;
  final bool busy;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final status = '${subscription?['status'] ?? 'not_enrolled'}';
    final email = '${architect['email'] ?? ''}'.trim();
    final phone = '${architect['phoneNumber'] ?? architect['phone'] ?? ''}'
        .trim();
    final plan =
        '${subscription?['planLabel'] ?? subscription?['planId'] ?? ''}'.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 16,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: AppColors.primary.withValues(alpha: .12),
              child: const Icon(Icons.architecture, color: AppColors.primary),
            ),
            SizedBox(
              width: 280,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _architectName(architect),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email.isNotEmpty
                        ? email
                        : phone.isNotEmpty
                        ? phone
                        : architectId,
                  ),
                  if (plan.isNotEmpty) Text('Plan: $plan'),
                ],
              ),
            ),
            _StatusChip(status: status),
            const SizedBox(width: 20),
            if (busy)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'Manage subscription',
                onSelected: onAction,
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'grant_trial',
                    child: Text('Grant 30-day trial'),
                  ),
                  PopupMenuItem(
                    value: 'activate',
                    child: Text('Activate for 30 days'),
                  ),
                  PopupMenuItem(
                    value: 'grace',
                    child: Text('Start 7-day grace period'),
                  ),
                  PopupMenuItem(value: 'revoke', child: Text('Revoke access')),
                ],
                child: const Chip(
                  avatar: Icon(Icons.settings_outlined, size: 18),
                  label: Text('Manage subscription'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'active' => Colors.green,
      'trialing' => Colors.deepPurple,
      'grace_period' => Colors.orange,
      'revoked' => Colors.red,
      _ => Colors.blueGrey,
    };
    return Chip(
      backgroundColor: color.withValues(alpha: .12),
      label: Text(
        normalized.replaceAll('_', ' '),
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: Text('No Architect accounts match this search.')),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Architect subscriptions could not be loaded.\n$message'),
      ),
    );
  }
}

String _architectName(Map<String, dynamic> data) {
  for (final value in [
    data['fullName'],
    data['displayName'],
    data['name'],
    data['businessName'],
  ]) {
    final text = '${value ?? ''}'.trim();
    if (text.isNotEmpty) return text;
  }
  return 'Architect';
}

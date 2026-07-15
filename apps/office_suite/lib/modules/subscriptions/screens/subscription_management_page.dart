import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SubscriptionManagementPage extends StatefulWidget {
  const SubscriptionManagementPage({
    super.key,
    this.embedded = false,
    this.onBack,
  });

  final bool embedded;
  final VoidCallback? onBack;

  @override
  State<SubscriptionManagementPage> createState() =>
      _SubscriptionManagementPageState();
}

class _SubscriptionManagementPageState
    extends State<SubscriptionManagementPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _editPaymentConfig(Map<String, dynamic> current) async {
    final bankController = TextEditingController(
      text: (current['bankName'] ?? '').toString(),
    );
    final accountTitleController = TextEditingController(
      text: (current['accountTitle'] ?? '').toString(),
    );
    final accountNumberController = TextEditingController(
      text: (current['accountNumber'] ?? '').toString(),
    );
    final ibanController = TextEditingController(
      text: (current['iban'] ?? '').toString(),
    );
    final instructionsController = TextEditingController(
      text: (current['instructions'] ?? '').toString(),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment Instructions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(bankController, 'Bank Name'),
              _dialogField(accountTitleController, 'Account Title'),
              _dialogField(accountNumberController, 'Account Number'),
              _dialogField(ibanController, 'IBAN'),
              _dialogField(instructionsController, 'Instructions', maxLines: 4),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _firestore
        .collection('app_config')
        .doc('fabricator_subscription_payment_config')
        .set(<String, Object?>{
          'enabled': true,
          'title': 'Manual Bank Transfer',
          'bankName': bankController.text.trim(),
          'accountTitle': accountTitleController.text.trim(),
          'accountNumber': accountNumberController.text.trim(),
          'iban': ibanController.text.trim(),
          'instructions': instructionsController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<void> _editPlan(String planId, Map<String, dynamic> plan) async {
    final interval = _normalizedPlanInterval(plan['interval'] ?? planId);
    final labelController = TextEditingController(
      text: (plan['label'] ?? '').toString(),
    );
    final priceController = TextEditingController(
      text: ((plan['pricePkr'] as num?) ?? 0).toInt().toString(),
    );
    final discountController = TextEditingController(
      text: ((plan['yearlyDiscountPercent'] as num?) ?? 15).toString(),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $planId'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(labelController, 'Label'),
              if (interval == 'monthly')
                _dialogField(priceController, 'Price PKR'),
              if (interval == 'yearly')
                _dialogField(discountController, 'Yearly Discount %'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final catalogSnap = await _firestore
        .collection('app_config')
        .doc('subscription_catalog')
        .get();
    final catalog = catalogSnap.data() ?? const <String, dynamic>{};
    final plans =
        ((((catalog['fabricator'] as Map?)?['plans'] as Map?) ?? const {}))
            .map<String, Map<String, dynamic>>(
              (key, value) => MapEntry(
                key.toString(),
                Map<String, dynamic>.from(value as Map),
              ),
            );

    if (interval == 'monthly') {
      final monthlyPrice = int.tryParse(priceController.text.trim()) ?? 0;
      final yearlyPlanId = '${_basePlanId(planId)}_yearly';
      final yearlyPlan = plans[yearlyPlanId];
      final yearlyDiscount =
          (yearlyPlan?['yearlyDiscountPercent'] as num?)?.toDouble() ?? 15;
      await _firestore.collection('app_config').doc('subscription_catalog').set(
        {
          'fabricator': {
            'plans': {
              planId: {
                'label': labelController.text.trim(),
                'interval': 'monthly',
                'pricePkr': monthlyPrice,
                'features':
                    plan['features'] ??
                    {
                      'homeownerMessageInitiationEnabled': true,
                      'fabricatorReplyEnabled': true,
                    },
              },
              yearlyPlanId: {
                'label': (yearlyPlan?['label'] ?? labelController.text.trim())
                    .toString(),
                'interval': 'yearly',
                'linkedMonthlyPlanId': planId,
                'monthlyPricePkr': monthlyPrice,
                'yearlyDiscountPercent': yearlyDiscount,
                'pricePkr': _yearlyPrice(monthlyPrice, yearlyDiscount),
                'features':
                    yearlyPlan?['features'] ??
                    plan['features'] ??
                    {
                      'homeownerMessageInitiationEnabled': true,
                      'fabricatorReplyEnabled': true,
                    },
              },
            },
          },
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return;
    }

    final linkedMonthlyPlanId =
        (plan['linkedMonthlyPlanId'] ?? '${_basePlanId(planId)}_monthly')
            .toString();
    final linkedMonthlyPlan =
        plans[linkedMonthlyPlanId] ?? const <String, dynamic>{};
    final monthlyPrice = ((linkedMonthlyPlan['pricePkr'] as num?) ?? 0).toInt();
    final yearlyDiscount =
        double.tryParse(discountController.text.trim()) ?? 15;
    await _firestore.collection('app_config').doc('subscription_catalog').set({
      'fabricator': {
        'plans': {
          planId: {
            'label': labelController.text.trim(),
            'interval': 'yearly',
            'linkedMonthlyPlanId': linkedMonthlyPlanId,
            'monthlyPricePkr': monthlyPrice,
            'yearlyDiscountPercent': yearlyDiscount,
            'pricePkr': _yearlyPrice(monthlyPrice, yearlyDiscount),
            'features':
                plan['features'] ??
                {
                  'homeownerMessageInitiationEnabled': true,
                  'fabricatorReplyEnabled': true,
                },
          },
        },
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _subscriptionAction(String fabricatorId, String action) async {
    final ref = _firestore
        .collection('fabricator_subscriptions')
        .doc(fabricatorId);
    final now = DateTime.now();
    switch (action) {
      case 'grant_trial':
        await ref.set({
          'status': 'trialing',
          'trialStartedAt': Timestamp.fromDate(now),
          'trialEndsAt': Timestamp.fromDate(
            DateTime(now.year, now.month + 3, now.day),
          ),
          'entitlementActive': true,
          'entitlementSource': 'trial',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        break;
      case 'mark_grace':
        await ref.set({
          'status': 'grace_period',
          'graceStartedAt': Timestamp.fromDate(now),
          'graceEndsAt': Timestamp.fromDate(now.add(const Duration(days: 3))),
          'entitlementActive': true,
          'entitlementSource': 'grace',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        break;
      case 'revoke':
        await ref.set({
          'status': 'revoked',
          'revokedAt': Timestamp.fromDate(now),
          'entitlementActive': false,
          'entitlementSource': 'none',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        break;
      case 'clear_cancel':
        await ref.set({
          'cancelAtPeriodEnd': false,
          'cancelRequestedAt': null,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('app_config')
          .doc('subscription_catalog')
          .snapshots(),
      builder: (context, catalogSnapshot) {
        final catalog =
            catalogSnapshot.data?.data() ?? const <String, dynamic>{};
        final fabricatorCatalog =
            (catalog['fabricator'] as Map<String, dynamic>?) ??
            const <String, dynamic>{};
        final plans = _normalizedPlans(
          ((fabricatorCatalog['plans'] as Map?) ?? const {})
              .map<String, Map<String, dynamic>>(
                (key, value) => MapEntry(
                  key.toString(),
                  Map<String, dynamic>.from(value as Map),
                ),
              ),
        );
        final monthlyPlans = plans.entries
            .where(
              (entry) =>
                  _normalizedPlanInterval(
                    entry.value['interval'] ?? entry.key,
                  ) ==
                  'monthly',
            )
            .toList(growable: false);
        final yearlyPlans = plans.entries
            .where(
              (entry) =>
                  _normalizedPlanInterval(
                    entry.value['interval'] ?? entry.key,
                  ) ==
                  'yearly',
            )
            .toList(growable: false);

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('app_config')
              .doc('fabricator_subscription_payment_config')
              .snapshots(),
          builder: (context, paymentConfigSnapshot) {
            final paymentConfig =
                paymentConfigSnapshot.data?.data() ?? const <String, dynamic>{};
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('fabricator_subscriptions')
                  .snapshots(),
              builder: (context, subscriptionsSnapshot) {
                final subscriptions =
                    subscriptionsSnapshot.data?.docs ?? const [];

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _sectionCard(
                      title: 'Payment Destination',
                      trailing: FilledButton.tonal(
                        onPressed: () => _editPaymentConfig(paymentConfig),
                        child: const Text('Edit'),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _labelValue('Bank', paymentConfig['bankName']),
                          _labelValue(
                            'Account Title',
                            paymentConfig['accountTitle'],
                          ),
                          _labelValue(
                            'Account Number',
                            paymentConfig['accountNumber'],
                          ),
                          _labelValue('IBAN', paymentConfig['iban']),
                          _labelValue(
                            'Instructions',
                            paymentConfig['instructions'],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: 'Monthly Plans',
                      child: monthlyPlans.isEmpty
                          ? const Text('No monthly plans found.')
                          : Column(
                              children: monthlyPlans
                                  .map(
                                    (entry) => _planTile(
                                      planId: entry.key,
                                      plan: entry.value,
                                      onEdit: () =>
                                          _editPlan(entry.key, entry.value),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                    ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: 'Yearly Plans',
                      child: yearlyPlans.isEmpty
                          ? const Text('No yearly plans found.')
                          : Column(
                              children: yearlyPlans
                                  .map(
                                    (entry) => _planTile(
                                      planId: entry.key,
                                      plan: entry.value,
                                      onEdit: () =>
                                          _editPlan(entry.key, entry.value),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                    ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: 'Subscriptions',
                      child: subscriptions.isEmpty
                          ? const Text('No subscription records found.')
                          : Column(
                              children: subscriptions
                                  .map((doc) {
                                    final data = doc.data();
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    doc.id,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                _SubscriptionStatusChip(
                                                  status: (data['status'] ?? '')
                                                      .toString(),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            _labelValue(
                                              'Plan',
                                              data['planLabel'] ??
                                                  data['planId'],
                                            ),
                                            _labelValue(
                                              'Interval',
                                              _normalizedPlanInterval(
                                                        data['planInterval'],
                                                      ) ==
                                                      'yearly'
                                                  ? 'Yearly'
                                                  : 'Monthly',
                                            ),
                                            _labelValue(
                                              'Current Period End',
                                              _formatDate(
                                                data['currentPeriodEndAt'],
                                              ),
                                            ),
                                            _labelValue(
                                              'Next Billing Due',
                                              _formatDate(
                                                data['nextBillingDueAt'],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                OutlinedButton(
                                                  onPressed: () =>
                                                      _subscriptionAction(
                                                        doc.id,
                                                        'grant_trial',
                                                      ),
                                                  child: const Text(
                                                    'Grant Trial',
                                                  ),
                                                ),
                                                OutlinedButton(
                                                  onPressed: () =>
                                                      _subscriptionAction(
                                                        doc.id,
                                                        'mark_grace',
                                                      ),
                                                  child: const Text(
                                                    'Mark Grace',
                                                  ),
                                                ),
                                                OutlinedButton(
                                                  onPressed: () =>
                                                      _subscriptionAction(
                                                        doc.id,
                                                        'clear_cancel',
                                                      ),
                                                  child: const Text(
                                                    'Clear Cancel',
                                                  ),
                                                ),
                                                FilledButton.tonal(
                                                  onPressed: () =>
                                                      _subscriptionAction(
                                                        doc.id,
                                                        'revoke',
                                                      ),
                                                  child: const Text('Revoke'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(growable: false),
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Management')),
      body: content,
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

  Widget _planTile({
    required String planId,
    required Map<String, dynamic> plan,
    required VoidCallback onEdit,
  }) {
    final interval = _normalizedPlanInterval(plan['interval'] ?? planId);
    final yearlyDiscount = ((plan['yearlyDiscountPercent'] as num?) ?? 0)
        .toDouble();
    final suffix = interval == 'yearly' ? '/ year' : '/ month';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text((plan['label'] ?? planId).toString()),
      subtitle: Text(
        interval == 'yearly' && yearlyDiscount > 0
            ? 'PKR ${((plan['pricePkr'] as num?) ?? 0).toInt()} $suffix • ${_discountText(yearlyDiscount)}'
            : 'PKR ${((plan['pricePkr'] as num?) ?? 0).toInt()} $suffix',
      ),
      trailing: IconButton(
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined),
      ),
    );
  }

  Widget _labelValue(String label, dynamic value) {
    final text = (value ?? '').toString().trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: text.isEmpty ? '-----' : text),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  static String _normalizedPlanInterval(dynamic value) {
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text.contains('yearly') ? 'yearly' : 'monthly';
  }

  static String _basePlanId(String planId) {
    return planId.replaceAll('_monthly', '').replaceAll('_yearly', '').trim();
  }

  static int _yearlyPrice(int monthlyPrice, double discountPercent) {
    final normalizedDiscount = discountPercent.clamp(0, 100);
    return ((monthlyPrice * 12) * ((100 - normalizedDiscount) / 100)).round();
  }

  static String _discountText(double discount) {
    if (discount == discount.roundToDouble()) {
      return '${discount.toInt()}% discount';
    }
    return '${discount.toStringAsFixed(1)}% discount';
  }

  static Map<String, Map<String, dynamic>> _normalizedPlans(
    Map<String, Map<String, dynamic>> plans,
  ) {
    final normalized = Map<String, Map<String, dynamic>>.from(plans);
    final monthlyEntries = plans.entries.where(
      (entry) =>
          _normalizedPlanInterval(entry.value['interval'] ?? entry.key) ==
          'monthly',
    );
    for (final entry in monthlyEntries) {
      final baseId = _basePlanId(entry.key);
      final yearlyPlanId = '${baseId}_yearly';
      if (normalized.containsKey(yearlyPlanId)) {
        continue;
      }
      final monthlyPrice = ((entry.value['pricePkr'] as num?) ?? 0).toInt();
      final discount =
          (entry.value['yearlyDiscountPercent'] as num?)?.toDouble() ??
          (entry.value['discountPercent'] as num?)?.toDouble() ??
          15;
      normalized[yearlyPlanId] = <String, dynamic>{
        'label': (entry.value['label'] ?? baseId).toString(),
        'interval': 'yearly',
        'linkedMonthlyPlanId': entry.key,
        'monthlyPricePkr': monthlyPrice,
        'yearlyDiscountPercent': discount,
        'pricePkr': _yearlyPrice(monthlyPrice, discount),
        'features': entry.value['features'],
      };
    }
    return normalized;
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String _formatDate(dynamic value) {
    final date = _dateTimeFromAny(value);
    if (date == null) return '-----';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _SubscriptionStatusChip extends StatelessWidget {
  const _SubscriptionStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final color = switch (normalized) {
      'active' => Colors.green,
      'trialing' => Colors.blue,
      'grace_period' => Colors.orange,
      'revoked' => Colors.red,
      _ => Colors.blueGrey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        normalized.isEmpty ? 'unknown' : normalized,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

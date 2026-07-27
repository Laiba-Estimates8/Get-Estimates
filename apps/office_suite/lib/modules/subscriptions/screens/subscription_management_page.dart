import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/theme/app_theme.dart';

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

class _SubscriptionManagementPageState extends State<SubscriptionManagementPage>
    with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, String> _fabricatorNameCache = {};
  final Set<String> _fabricatorNameLookups = {};
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _ensureFabricatorNames(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> subscriptions,
  ) {
    final missingIds = subscriptions
        .map((doc) => doc.id.trim())
        .where(
          (id) =>
              id.isNotEmpty &&
              !_fabricatorNameCache.containsKey(id) &&
              !_fabricatorNameLookups.contains(id),
        )
        .toList(growable: false);

    if (missingIds.isEmpty) return;
    _fabricatorNameLookups.addAll(missingIds);

    Future.wait(missingIds.map(_loadFabricatorDisplayName)).then((entries) {
      if (!mounted) return;
      setState(() {
        for (final entry in entries) {
          _fabricatorNameCache[entry.key] = entry.value;
          _fabricatorNameLookups.remove(entry.key);
        }
      });
    });
  }

  Future<MapEntry<String, String>> _loadFabricatorDisplayName(
    String uid,
  ) async {
    try {
      final snapshots = await Future.wait([
        _firestore.collection('fabricators').doc(uid).get(),
        _firestore.collection('fabricators_verification').doc(uid).get(),
        _firestore.collection('users').doc(uid).get(),
      ]);

      final name = _firstReadableName([
        snapshots[0].data()?['businessName'],
        snapshots[0].data()?['companyName'],
        snapshots[1].data()?['businessName'],
        snapshots[1].data()?['companyName'],
        snapshots[1].data()?['companyPersonName'],
        snapshots[1].data()?['contactPersonName'],
        snapshots[2].data()?['businessName'],
        snapshots[2].data()?['companyName'],
        snapshots[2].data()?['displayName'],
        snapshots[2].data()?['name'],
        snapshots[2].data()?['email'],
      ]);

      return MapEntry(uid, name.isEmpty ? uid : name);
    } catch (_) {
      return MapEntry(uid, uid);
    }
  }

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

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 1050;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
                      children: [
                        _managementHero(
                          plans: plans.length,
                          subscriptions: subscriptions.length,
                        ),
                        const SizedBox(height: 16),
                        _paymentDestinationCard(paymentConfig),
                        const SizedBox(height: 16),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _plansSection(
                                  title: 'Monthly Plans',
                                  subtitle: 'Recurring access billed monthly',
                                  icon: Icons.calendar_view_month_outlined,
                                  plans: monthlyPlans,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _plansSection(
                                  title: 'Yearly Plans',
                                  subtitle: 'Annual value with plan discounts',
                                  icon: Icons.event_repeat_rounded,
                                  plans: yearlyPlans,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _plansSection(
                            title: 'Monthly Plans',
                            subtitle: 'Recurring access billed monthly',
                            icon: Icons.calendar_view_month_outlined,
                            plans: monthlyPlans,
                          ),
                          const SizedBox(height: 16),
                          _plansSection(
                            title: 'Yearly Plans',
                            subtitle: 'Annual value with plan discounts',
                            icon: Icons.event_repeat_rounded,
                            plans: yearlyPlans,
                          ),
                        ],
                        const SizedBox(height: 16),
                        _subscriptionsSection(subscriptions),
                      ],
                    );
                  },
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

  Widget _managementHero({required int plans, required int subscriptions}) {
    return AnimatedBuilder(
      animation: Listenable.merge([_entranceController, _ambientController]),
      builder: (context, _) {
        final reveal = Curves.easeOutCubic.transform(_entranceController.value);
        return Opacity(
          opacity: _entranceController.value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - reveal)),
            child: Container(
              height: 156,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0C4637), Color(0xFF2D8563)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -42 + (_ambientController.value * 25),
                    top: -92,
                    child: const _ManagementRing(size: 210),
                  ),
                  Positioned(
                    right: 190 - (_ambientController.value * 18),
                    bottom: -110,
                    child: const _ManagementRing(size: 170),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        Transform.scale(
                          scale: 1 + (_ambientController.value * .04),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(19),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .18),
                              ),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_outlined,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Subscription Management',
                                style: AppText.h1.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Control payment routing, pricing, and Fabricator access from one workspace.',
                                style: AppText.bodySmall.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _HeroMetric(label: 'PLANS', value: '$plans'),
                        const SizedBox(width: 10),
                        _HeroMetric(
                          label: 'SUBSCRIPTIONS',
                          value: '$subscriptions',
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

  Widget _paymentDestinationCard(Map<String, dynamic> config) {
    return _AnimatedManagementSection(
      animation: CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(.12, .62, curve: Curves.easeOutCubic),
      ),
      child: _ManagementPanel(
        icon: Icons.account_balance_outlined,
        title: 'Payment Destination',
        subtitle: 'Official account used for manual subscription transfers',
        trailing: FilledButton.icon(
          onPressed: () => _editPaymentConfig(config),
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: const Text('Edit details'),
        ),
        child: Column(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _DetailTile(
                  icon: Icons.account_balance_rounded,
                  label: 'Bank',
                  value: config['bankName'],
                ),
                _DetailTile(
                  icon: Icons.person_outline_rounded,
                  label: 'Account title',
                  value: config['accountTitle'],
                ),
                _DetailTile(
                  icon: Icons.credit_card_rounded,
                  label: 'Account number',
                  value: config['accountNumber'],
                ),
                _DetailTile(
                  icon: Icons.tag_rounded,
                  label: 'IBAN',
                  value: config['iban'],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8F5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      (config['instructions'] ?? 'No instructions configured.')
                          .toString(),
                      style: AppText.bodySmall,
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

  Widget _plansSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<MapEntry<String, Map<String, dynamic>>> plans,
  }) {
    return _AnimatedManagementSection(
      animation: CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(.22, .78, curve: Curves.easeOutCubic),
      ),
      child: _ManagementPanel(
        icon: icon,
        title: title,
        subtitle: subtitle,
        child: plans.isEmpty
            ? const Text('No plans found.')
            : Column(
                children: plans
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PlanCard(
                          planId: entry.key,
                          plan: entry.value,
                          onEdit: () => _editPlan(entry.key, entry.value),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
      ),
    );
  }

  Widget _subscriptionsSection(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> subscriptions,
  ) {
    _ensureFabricatorNames(subscriptions);
    return _AnimatedManagementSection(
      animation: CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(.35, 1, curve: Curves.easeOutCubic),
      ),
      child: _ManagementPanel(
        icon: Icons.groups_2_outlined,
        title: 'Fabricator Subscriptions',
        subtitle: '${subscriptions.length} lifecycle records',
        child: subscriptions.isEmpty
            ? const Text('No subscription records found.')
            : Column(
                children: subscriptions
                    .map((doc) {
                      final data = doc.data();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SubscriptionRecordCard(
                          id: doc.id,
                          displayName: _fabricatorDisplayName(doc.id, data),
                          data: data,
                          formatDate: _formatDate,
                          normalizeInterval: _normalizedPlanInterval,
                          onAction: (action) =>
                              _subscriptionAction(doc.id, action),
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
      ),
    );
  }

  // ignore: unused_element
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

  // ignore: unused_element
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

  String _fabricatorDisplayName(String uid, Map<String, dynamic> data) {
    final embeddedName = _firstReadableName([
      data['businessName'],
      data['companyName'],
      data['fabricatorName'],
      data['name'],
      data['displayName'],
      data['ownerName'],
    ]);
    if (embeddedName.isNotEmpty) return embeddedName;
    return _fabricatorNameCache[uid] ?? uid;
  }

  static String _firstReadableName(Iterable<dynamic> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }
    return '';
  }
}

class _AnimatedManagementSection extends StatelessWidget {
  const _AnimatedManagementSection({
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

class _ManagementPanel extends StatelessWidget {
  const _ManagementPanel({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF6F0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.primary, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, style: AppText.bodySmall),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 106,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: .16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: .7,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagementRing extends StatelessWidget {
  const _ManagementRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: .09),
            width: 2,
          ),
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final text = (value ?? '').toString().trim();
    return Container(
      width: 238,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: AppText.label),
                const SizedBox(height: 4),
                Text(
                  text.isEmpty ? 'Not configured' : text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.planId,
    required this.plan,
    required this.onEdit,
  });

  final String planId;
  final Map<String, dynamic> plan;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final interval = (plan['interval'] ?? planId).toString().toLowerCase();
    final isYearly = interval.contains('yearly');
    final price = ((plan['pricePkr'] as num?) ?? 0).toInt();
    final discount = ((plan['yearlyDiscountPercent'] as num?) ?? 0).toDouble();
    final label = (plan['label'] ?? planId).toString();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isYearly
                  ? const Color(0xFFF1EAFB)
                  : const Color(0xFFEAF6F0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isYearly ? Icons.workspace_premium : Icons.layers_outlined,
              color: isYearly ? AppColors.chartPurple : AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (isYearly && discount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${discount.toStringAsFixed(discount % 1 == 0 ? 0 : 1)}% OFF',
                          style: AppText.label.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'PKR $price / ${isYearly ? 'year' : 'month'}',
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Edit plan',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionRecordCard extends StatelessWidget {
  const _SubscriptionRecordCard({
    required this.id,
    required this.displayName,
    required this.data,
    required this.formatDate,
    required this.normalizeInterval,
    required this.onAction,
  });

  final String id;
  final String displayName;
  final Map<String, dynamic> data;
  final String Function(dynamic) formatDate;
  final String Function(dynamic) normalizeInterval;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final interval = normalizeInterval(data['planInterval']) == 'yearly'
        ? 'Yearly'
        : 'Monthly';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: .1),
                child: Text(
                  displayName.isEmpty ? '?' : displayName[0].toUpperCase(),
                  style: AppText.label.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${data['planLabel'] ?? data['planId'] ?? 'No plan'} • $interval',
                      style: AppText.bodySmall,
                    ),
                  ],
                ),
              ),
              _SubscriptionStatusChip(
                status: (data['status'] ?? '').toString(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _RecordDate(
                  label: 'CURRENT PERIOD END',
                  value: formatDate(data['currentPeriodEndAt']),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RecordDate(
                  label: 'NEXT BILLING DUE',
                  value: formatDate(data['nextBillingDueAt']),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => onAction('grant_trial'),
                child: const Text('Grant Trial'),
              ),
              OutlinedButton(
                onPressed: () => onAction('mark_grace'),
                child: const Text('Mark Grace'),
              ),
              OutlinedButton(
                onPressed: () => onAction('clear_cancel'),
                child: const Text('Clear Cancel'),
              ),
              FilledButton.tonal(
                onPressed: () => onAction('revoke'),
                child: const Text('Revoke'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecordDate extends StatelessWidget {
  const _RecordDate({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.label),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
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

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_store_billing_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FabricatorSubscriptionPlansPage extends StatefulWidget {
  const FabricatorSubscriptionPlansPage({super.key});

  @override
  State<FabricatorSubscriptionPlansPage> createState() =>
      _FabricatorSubscriptionPlansPageState();
}

class _FabricatorSubscriptionPlansPageState
    extends State<FabricatorSubscriptionPlansPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  String _selectedPlanId = 'silver_monthly';
  String _selectedInterval = 'monthly';
  String? _popRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _popRoute ??= RouteArgs.string(
      RouteArgs.fromContext(context),
      AppRouter.fabricatorPopRouteKey,
    );
  }

  void _purchaseSelectedPlan(Map<String, Map<String, dynamic>> plans) {
    context.read<FabricatorStoreBillingCubit>().purchase(
      _storeProductId(_selectedPlanId, plans[_selectedPlanId]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: AppColors.textFor(context),
      builder: (context, data) {
        return MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  getIt<FabricatorSubscriptionCubit>()
                    ..start(ensureRecord: true),
            ),
            BlocProvider(create: (_) => getIt<FabricatorStoreBillingCubit>()),
          ],
          child:
              BlocBuilder<
                FabricatorSubscriptionCubit,
                FabricatorSubscriptionState
              >(
                builder: (context, state) {
                  final viewData = state.viewData;
                  final subscription =
                      viewData?.subscription ?? const <String, dynamic>{};
                  final fabricatorCatalog =
                      (viewData?.catalog['fabricator']
                          as Map<String, dynamic>?) ??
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
                  final visiblePlans = _plansForInterval(
                    plans,
                    _selectedInterval,
                  );
                  final resolvedPlanId =
                      visiblePlans.containsKey(_selectedPlanId)
                      ? _selectedPlanId
                      : (visiblePlans.isNotEmpty
                            ? visiblePlans.keys.first
                            : (plans.containsKey(_selectedPlanId)
                                  ? _selectedPlanId
                                  : (plans.isNotEmpty
                                        ? plans.keys.first
                                        : _selectedPlanId)));
                  final status = (subscription['status'] ?? '')
                      .toString()
                      .trim();
                  final statusColor = _statusColor(status);
                  final billingState = context
                      .watch<FabricatorStoreBillingCubit>()
                      .state;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    context.read<FabricatorStoreBillingCubit>().load(
                      plans.entries
                          .map(
                            (entry) => _storeProductId(entry.key, entry.value),
                          )
                          .toSet(),
                    );
                    final resolvedInterval = _intervalForPlanId(resolvedPlanId);
                    if ((_selectedPlanId != resolvedPlanId ||
                            _selectedInterval != resolvedInterval) &&
                        plans.isNotEmpty) {
                      setState(() {
                        _selectedPlanId = resolvedPlanId;
                        _selectedInterval = resolvedInterval;
                      });
                    }
                  });

                  return SafeArea(
                    child: Stack(
                      children: [
                        if (state.loading && viewData == null)
                          const Center(child: CircularProgressIndicator())
                        else
                          SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(24),
                              data.sx(24),
                              data.sy(110),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildHeader(context, data),
                                SizedBox(height: data.sy(28)),
                                _buildIntervalToggle(data),
                                SizedBox(height: data.sy(18)),
                                Center(
                                  child: Text(
                                    'Join our subscription service and\nenjoy seamless Estimates',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.textFor(context),
                                      fontSize: data.sp(14).clamp(13.0, 14.0),
                                      height: 1.7,
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                ...visiblePlans.entries.map(
                                  (entry) => Padding(
                                    padding: EdgeInsets.only(
                                      bottom: data.sy(16),
                                    ),
                                    child: _planTile(
                                      data,
                                      planId: entry.key,
                                      plan: entry.value,
                                      localizedPrice: billingState
                                          .products[_storeProductId(
                                            entry.key,
                                            entry.value,
                                          )]
                                          ?.localizedPrice,
                                      selected: _selectedPlanId == entry.key,
                                      onTap: () => setState(
                                        () => _selectedPlanId = entry.key,
                                      ),
                                    ),
                                  ),
                                ),
                                _summaryCard(
                                  data,
                                  status: status,
                                  statusColor: statusColor,
                                  subscription: subscription,
                                ),
                                if (billingState.message != null) ...[
                                  SizedBox(height: data.sy(12)),
                                  Text(
                                    billingState.message!,
                                    style: TextStyle(
                                      color: AppColors.mutedFor(context),
                                      fontSize: data.sp(12).clamp(11.0, 12.0),
                                    ),
                                  ),
                                ],
                                Center(
                                  child: TextButton.icon(
                                    onPressed: billingState.purchasePending
                                        ? null
                                        : () => context
                                              .read<
                                                FabricatorStoreBillingCubit
                                              >()
                                              .restore(),
                                    icon: const Icon(Icons.restore_rounded),
                                    label: const Text('Restore purchases'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        _buildBottomBar(data, billingState, plans),
                      ],
                    ),
                  );
                },
              ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(32).clamp(30.0, 34.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () {
                if (context.canPop()) {
                  context.pop();
                  return;
                }
                context.goNamed(_popRoute ?? AppRouter.fabricatorProfile);
              },
              borderRadius: BorderRadius.circular(data.sr(10)),
              child: Container(
                width: data.sr(27),
                height: data.sr(27),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.textFor(context)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Icon(
                  Icons.arrow_back,
                  size: 16,
                  color: AppColors.textFor(context),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: data.sx(44)),
            child: Text(
              'Subscription Plan',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: data.sp(22).clamp(20.0, 22.0),
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntervalToggle(ResponsivePageData data) {
    final isMonthly = _selectedInterval == 'monthly';
    return Container(
      height: data.sy(46).clamp(44.0, 48.0),
      padding: EdgeInsets.all(data.sx(3)),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(data.sr(12)),
              onTap: () => _selectInterval('monthly'),
              child: Container(
                decoration: BoxDecoration(
                  gradient: isMonthly
                      ? const LinearGradient(
                          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Monthly',
                  style: TextStyle(
                    color: isMonthly ? Colors.white : Colors.black,
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(data.sr(12)),
              onTap: () => _selectInterval('yearly'),
              child: Container(
                decoration: BoxDecoration(
                  gradient: isMonthly
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                        ),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Yearly',
                  style: TextStyle(
                    color: isMonthly ? Colors.black : Colors.white,
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planTile(
    ResponsivePageData data, {
    required String planId,
    required Map<String, dynamic> plan,
    required String? localizedPrice,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final label = (plan['label'] ?? '').toString();
    final pricePkr = ((plan['pricePkr'] as num?) ?? 0).toInt();
    final formattedPrice = _formatPkr(pricePkr);
    final interval = _intervalForPlanData(plan, planId);
    final discountLabel = _yearlyDiscountLabel(plan, interval);
    final bullets = _planBullets(planId);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(20)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: EdgeInsets.all(data.sx(20)),
        decoration: BoxDecoration(
          color: selected ? null : Colors.white,
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                )
              : null,
          borderRadius: BorderRadius.circular(data.sr(20)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26777777),
              blurRadius: 34,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.primaryGrStart,
                          fontSize: data.sp(20).clamp(18.0, 20.0),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.02,
                        ),
                      ),
                      SizedBox(height: data.sy(6)),
                      Text(
                        localizedPrice ??
                            'PKR $formattedPrice/-${interval == 'yearly' ? ' / year' : ' / month'}',
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF000000),
                          fontSize: data.sp(18).clamp(16.0, 18.0),
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.02,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: data.sr(24),
                  height: data.sr(24),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : const Color(0xFFECEEF2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    selected
                        ? Icons.check_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: data.sr(16),
                    color: Colors.black.withValues(alpha: selected ? 1 : 0.2),
                  ),
                ),
              ],
            ),
            if (discountLabel != null) ...[
              SizedBox(height: data.sy(10)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(10),
                  vertical: data.sy(6),
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0xFFE8F4EE),
                  borderRadius: BorderRadius.circular(data.sr(999)),
                ),
                child: Text(
                  discountLabel,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.primaryGrStart,
                    fontSize: data.sp(11).clamp(10.0, 11.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            SizedBox(height: data.sy(14)),
            ...bullets.map(
              (bullet) => Padding(
                padding: EdgeInsets.only(bottom: data.sy(8)),
                child: Row(
                  children: [
                    Container(
                      width: data.sr(8),
                      height: data.sr(8),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white
                            : AppColors.primaryGrStart,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: data.sx(8)),
                    Expanded(
                      child: Text(
                        bullet,
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFFD9D9D9)
                              : const Color(0xFF585858),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.02,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectInterval(String interval) {
    final normalized = interval == 'yearly' ? 'yearly' : 'monthly';
    if (_selectedInterval == normalized) return;
    setState(() {
      _selectedInterval = normalized;
      _selectedPlanId = _defaultPlanIdForInterval(normalized);
    });
  }

  Map<String, Map<String, dynamic>> _plansForInterval(
    Map<String, Map<String, dynamic>> plans,
    String interval,
  ) {
    final normalized = interval == 'yearly' ? 'yearly' : 'monthly';
    return Map<String, Map<String, dynamic>>.fromEntries(
      plans.entries.where(
        (entry) => _intervalForPlanData(entry.value, entry.key) == normalized,
      ),
    );
  }

  String _defaultPlanIdForInterval(String interval) {
    return interval == 'yearly' ? 'silver_yearly' : 'silver_monthly';
  }

  Map<String, Map<String, dynamic>> _normalizedPlans(
    Map<String, Map<String, dynamic>> plans,
  ) {
    final normalized = Map<String, Map<String, dynamic>>.from(plans);
    final monthlyEntries = plans.entries.where(
      (entry) => _intervalForPlanData(entry.value, entry.key) == 'monthly',
    );
    for (final entry in monthlyEntries) {
      final baseId = _basePlanId(entry.key);
      final yearlyPlanId = '${baseId}_yearly';
      if (normalized.containsKey(yearlyPlanId)) continue;
      final monthlyPrice = ((entry.value['pricePkr'] as num?) ?? 0).toInt();
      final discount = _resolvedYearlyDiscount(entry.value);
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

  String _intervalForPlanData(Map<String, dynamic> plan, String planId) {
    final direct = (plan['interval'] ?? '').toString().trim().toLowerCase();
    if (direct == 'yearly') return 'yearly';
    if (direct == 'monthly') return 'monthly';
    return _intervalForPlanId(planId);
  }

  String _intervalForPlanId(String planId) {
    return planId.trim().toLowerCase().endsWith('_yearly')
        ? 'yearly'
        : 'monthly';
  }

  String? _yearlyDiscountLabel(Map<String, dynamic> plan, String interval) {
    if (interval != 'yearly') return null;
    final discount = _resolvedYearlyDiscount(plan);
    if (discount <= 0) return null;
    if (discount == discount.roundToDouble()) {
      return 'Save ${discount.toInt()}% on yearly billing';
    }
    return 'Save ${discount.toStringAsFixed(1)}% on yearly billing';
  }

  Widget _summaryCard(
    ResponsivePageData data, {
    required String status,
    required Color statusColor,
    required Map<String, dynamic> subscription,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(16)),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Current subscription',
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontSize: data.sp(16).clamp(15.0, 16.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(10),
                  vertical: data.sy(6),
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(data.sr(999)),
                ),
                child: Text(
                  _statusLabel(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: data.sp(11).clamp(10.0, 11.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          Text(
            _summaryText(subscription),
            style: TextStyle(
              color: AppColors.mutedFor(context),
              fontSize: data.sp(13).clamp(12.0, 13.0),
              height: 1.5,
            ),
          ),
          SizedBox(height: data.sy(12)),
          Wrap(
            spacing: data.sx(10),
            runSpacing: data.sy(10),
            children: [
              _metaChip(
                data,
                label: 'Trial Ends',
                value: _dateLabel(subscription['trialEndsAt']),
              ),
              _metaChip(
                data,
                label: 'Current Plan',
                value: _planLabel(subscription),
              ),
              _metaChip(
                data,
                label: 'Grace Ends',
                value: _dateLabel(subscription['graceEndsAt']),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaChip(
    ResponsivePageData data, {
    required String label,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(12),
        vertical: data.sy(8),
      ),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.mutedFor(context),
              fontSize: data.sp(11).clamp(10.0, 11.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(2)),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontSize: data.sp(13).clamp(12.0, 13.0),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    ResponsivePageData data,
    FabricatorStoreBillingState billingState,
    Map<String, Map<String, dynamic>> plans,
  ) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        height: data.sy(75).clamp(72.0, 78.0),
        padding: EdgeInsets.fromLTRB(
          data.sx(32),
          data.sy(15),
          data.sx(32),
          data.sy(14),
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x266E6BE8),
              blurRadius: 15,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            child: ElevatedButton(
              onPressed: billingState.purchasePending || billingState.loading
                  ? null
                  : () => _purchaseSelectedPlan(plans),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
              ),
              child: billingState.purchasePending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      billingState.loading
                          ? 'Loading store...'
                          : 'Subscribe securely',
                      style: TextStyle(
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  List<String> _planBullets(String planId) {
    switch (_basePlanId(planId)) {
      case 'silver':
        return const <String>[
          'Limited number of Estimates',
          'No Access for bidding',
        ];
      case 'gold':
        return const <String>[
          'Limited number of Estimates',
          'Limited Access for bidding',
        ];
      case 'platinum':
        return const <String>[
          'Unlimited number of Estimates',
          'Unlimited Access for bidding',
        ];
      default:
        return const <String>[
          'Subscription access',
          'Lead replies unlocked after approval',
        ];
    }
  }

  String _basePlanId(String planId) {
    return planId.replaceAll('_monthly', '').replaceAll('_yearly', '').trim();
  }

  String _storeProductId(String planId, [Map<String, dynamic>? plan]) {
    final configured = (plan?['storeProductId'] ?? '').toString().trim();
    if (configured.isNotEmpty) return configured;
    return 'getestimates_fabricator_${planId.trim().toLowerCase()}';
  }

  double _resolvedYearlyDiscount(Map<String, dynamic> plan) {
    return (plan['yearlyDiscountPercent'] as num?)?.toDouble() ??
        (plan['discountPercent'] as num?)?.toDouble() ??
        15;
  }

  int _yearlyPrice(int monthlyPrice, double discountPercent) {
    final normalizedDiscount = discountPercent.clamp(0, 100);
    return ((monthlyPrice * 12) * ((100 - normalizedDiscount) / 100)).round();
  }

  String _formatPkr(int value) => NumberFormat('#,##0').format(value);

  String _planLabel(Map<String, dynamic> subscription) {
    final planId = (subscription['planId'] ?? '').toString().trim();
    final direct = (subscription['planLabel'] ?? '').toString().trim();
    if (direct.isNotEmpty) return direct;
    if (planId.isEmpty) return '-----';
    return planId
        .replaceAll('_monthly', '')
        .replaceAll('_yearly', '')
        .replaceAll('_', ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  String _dateLabel(dynamic value) {
    final date = value is DateTime
        ? value
        : value is Timestamp
        ? value.toDate()
        : null;
    if (date == null) return '-----';
    return DateFormat('dd MMM yyyy').format(date.toLocal());
  }

  String _statusLabel(String status) {
    switch (status.trim()) {
      case 'trialing':
        return 'Trial';
      case 'active':
        return 'Active';
      case 'grace_period':
        return 'Grace Period';
      case 'canceled':
        return 'Canceled';
      case 'revoked':
        return 'Revoked';
      case 'expired':
        return 'Expired';
      case 'needs_admin_review':
        return 'Contact Admin';
      default:
        return status.trim().isEmpty ? 'Pending' : status.trim();
    }
  }

  Color _statusColor(String status) {
    switch (status.trim()) {
      case 'trialing':
      case 'active':
        return AppColors.primaryGrStart;
      case 'grace_period':
      case 'needs_admin_review':
        return const Color(0xFFD29A16);
      case 'revoked':
      case 'expired':
        return const Color(0xFFC44747);
      case 'canceled':
        return const Color(0xFF667085);
      default:
        return const Color(0xFF667085);
    }
  }

  String _summaryText(Map<String, dynamic> subscription) {
    final status = (subscription['status'] ?? '').toString().trim();
    final plan = _planLabel(subscription);
    switch (status) {
      case 'trialing':
        return 'Your 3-month free trial is active. Select a plan below when you are ready to move into the paid cycle.';
      case 'active':
        return 'Your paid subscription is active on $plan.';
      case 'grace_period':
        return 'Your renewal is overdue but still inside the grace period.';
      case 'canceled':
        return 'Your subscription is set to stop at the end of the current period.';
      case 'needs_admin_review':
        return 'We could not anchor your trial from account creation. Contact admin for manual setup.';
      default:
        return 'Select a plan to continue to the payment step.';
    }
  }
}

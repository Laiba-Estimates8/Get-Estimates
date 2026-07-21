import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/shared/widgets/app_status_snackbar.dart';
import 'package:app/shared/widgets/pending_sync_banner.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class FabricatorSubscriptionPaymentPage extends StatefulWidget {
  const FabricatorSubscriptionPaymentPage({super.key});

  @override
  State<FabricatorSubscriptionPaymentPage> createState() =>
      _FabricatorSubscriptionPaymentPageState();
}

class _FabricatorSubscriptionPaymentPageState
    extends State<FabricatorSubscriptionPaymentPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final ImagePicker _picker = ImagePicker();
  final TextEditingController _payerNameController = TextEditingController();

  String _selectedPlanId = 'silver_monthly';
  String _proofPath = '';
  String? _popRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = RouteArgs.fromContext(context);
    _popRoute ??= RouteArgs.string(args, AppRouter.fabricatorPopRouteKey);
    final selectedPlanId = RouteArgs.string(args, 'selectedPlanId');
    if (selectedPlanId != null && selectedPlanId.trim().isNotEmpty) {
      _selectedPlanId = selectedPlanId.trim();
    }
  }

  @override
  void dispose() {
    _payerNameController.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    final traceId = FabricatorLogger.traceId('subscription-payment-ui');
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
    );
    if (file == null || !mounted) return;
    setState(() => _proofPath = file.path);
    FabricatorLogger.info('ui_action', <String, Object?>{
      'action': 'payment_screenshot_selected',
      'feature': 'subscription',
      'route': 'subscription_payment',
      'traceId': traceId,
      'fileExtension': _fileExtension(file.path),
    });
    AppStatusSnackBar.show(
      context,
      message: 'Payment screenshot selected.',
      type: AppStatusSnackBarType.success,
    );
  }

  Future<void> _submitProof(
    Map<String, dynamic> plan,
    String accountName,
  ) async {
    final traceId = FabricatorLogger.traceId('subscription-payment-ui');
    final cubit = context.read<FabricatorSubscriptionCubit>();
    if (cubit.state.working) return;
    if (_proofPath.trim().isEmpty) {
      FabricatorLogger.info('ui_action', <String, Object?>{
        'action': 'payment_proof_submit_blocked',
        'reason': 'missing_screenshot',
        'feature': 'subscription',
        'route': 'subscription_payment',
        'traceId': traceId,
      });
      AppStatusSnackBar.show(
        context,
        message: 'Upload a payment screenshot first.',
        type: AppStatusSnackBarType.warning,
      );
      return;
    }

    FabricatorLogger.info('ui_action', <String, Object?>{
      'action': 'payment_proof_submit_tapped',
      'feature': 'subscription',
      'route': 'subscription_payment',
      'traceId': traceId,
      'selectedPlanId': _selectedPlanId,
      'fileExtension': _fileExtension(_proofPath),
    });
    AppStatusSnackBar.showLoading(
      context,
      message: 'Submitting payment proof...',
    );

    final result = await cubit.submitPaymentProof(
      planId: _selectedPlanId,
      planLabel: _displayPlanLabel(plan, _selectedPlanId),
      planInterval: _intervalForPlanData(plan, _selectedPlanId),
      amountPkr: ((plan['pricePkr'] as num?) ?? 0).toInt(),
      payerName: _payerNameController.text.trim().isNotEmpty
          ? _payerNameController.text.trim()
          : accountName,
      localImagePath: _proofPath,
    );
    if (!mounted) return;
    result.when(
      success: (_) {
        AppStatusSnackBar.dismiss(context);
        FabricatorLogger.info('ui_action', <String, Object?>{
          'action': 'payment_proof_submit_success',
          'feature': 'subscription',
          'route': 'subscription_payment',
          'traceId': traceId,
          'selectedPlanId': _selectedPlanId,
        });
        AppStatusSnackBar.show(
          context,
          message: 'Payment proof submitted for office review.',
          type: AppStatusSnackBarType.success,
        );
        setState(() => _proofPath = '');
      },
      failure: (failure) {
        AppStatusSnackBar.dismiss(context);
        FabricatorLogger.error('ui_action_error', <String, Object?>{
          'action': 'payment_proof_submit_failed',
          'feature': 'subscription',
          'route': 'subscription_payment',
          'traceId': traceId,
          'selectedPlanId': _selectedPlanId,
        }, error: failure.message);
        AppStatusSnackBar.show(
          context,
          message: failure.message,
          type: AppStatusSnackBarType.error,
        );
      },
    );
  }

  static String _fileExtension(String path) {
    final index = path.lastIndexOf('.');
    return index < 0 ? 'unknown' : path.substring(index + 1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: AppColors.textFor(context),
      builder: (context, data) {
        return BlocProvider(
          create: (_) => getIt<FabricatorSubscriptionCubit>()..start(),
          child:
              BlocBuilder<
                FabricatorSubscriptionCubit,
                FabricatorSubscriptionState
              >(
                builder: (context, state) {
                  final viewData = state.viewData;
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
                  final resolvedPlanId = plans.containsKey(_selectedPlanId)
                      ? _selectedPlanId
                      : (plans.isNotEmpty ? plans.keys.first : _selectedPlanId);
                  final selectedPlan =
                      plans[resolvedPlanId] ??
                      const <String, dynamic>{'label': 'Silver', 'pricePkr': 0};
                  final paymentConfig =
                      viewData?.paymentConfig ?? const <String, dynamic>{};
                  final paymentRequests =
                      viewData?.paymentRequests ??
                      const <Map<String, dynamic>>[];
                  final latestRequest = paymentRequests.isEmpty
                      ? null
                      : paymentRequests.first;
                  final accountName =
                      viewData?.accountName.trim().isNotEmpty == true
                      ? viewData!.accountName.trim()
                      : 'Fabricator Account';

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    if (_selectedPlanId != resolvedPlanId && plans.isNotEmpty) {
                      setState(() => _selectedPlanId = resolvedPlanId);
                    }
                    if (_payerNameController.text.trim().isEmpty &&
                        accountName.isNotEmpty) {
                      _payerNameController.text = accountName;
                    }
                  });

                  return SafeArea(
                    child: Stack(
                      children: [
                        SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            data.sx(24),
                            data.sy(24),
                            data.sx(24),
                            data.sy(110),
                          ),
                          child: Column(
                            children: [
                              _buildHeader(context, data),
                              SizedBox(height: data.sy(24)),
                              const PendingSyncBanner(
                                operationType: 'subscription_payment',
                              ),
                              Text(
                                'Submit your payment screenshot for the selected plan. Office will review it and activate your subscription automatically after approval.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textFor(context),
                                  fontSize: data.sp(14).clamp(13.0, 14.0),
                                  height: 1.7,
                                ),
                              ),
                              SizedBox(height: data.sy(22)),
                              _selectedPlanCard(data, selectedPlan),
                              SizedBox(height: data.sy(24)),
                              _paymentInstructionBlock(data, paymentConfig),
                              SizedBox(height: data.sy(20)),
                              _uploadSection(
                                data,
                                latestRequest: latestRequest,
                              ),
                            ],
                          ),
                        ),
                        _buildBottomBar(
                          data,
                          selectedPlan,
                          accountName,
                          state.working,
                        ),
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
                context.goNamed(
                  _popRoute ?? AppRouter.fabricatorSubscriptionPlans,
                );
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
              'Card Details',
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

  Widget _selectedPlanCard(
    ResponsivePageData data,
    Map<String, dynamic> selectedPlan,
  ) {
    final label = (selectedPlan['label'] ?? '').toString();
    final pricePkr = ((selectedPlan['pricePkr'] as num?) ?? 0).toInt();
    final formattedPrice = _formatPkr(pricePkr);
    final interval = _intervalForPlanData(selectedPlan, _selectedPlanId);
    final discountLabel = _yearlyDiscountLabel(selectedPlan, interval);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(20)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(color: const Color(0xFF4A5565)),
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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(20).clamp(18.0, 20.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: data.sy(6)),
                    Text(
                      'PKR $formattedPrice/-${interval == 'yearly' ? ' / year' : ' / month'}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(18).clamp(16.0, 18.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: data.sr(24),
                height: data.sr(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, size: 16),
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
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(data.sr(999)),
              ),
              child: Text(
                discountLabel,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(11).clamp(10.0, 11.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          SizedBox(height: data.sy(12)),
          ..._planBullets(_selectedPlanId).map(
            (bullet) => Padding(
              padding: EdgeInsets.only(bottom: data.sy(8)),
              child: Row(
                children: [
                  Container(
                    width: data.sr(8),
                    height: data.sr(8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: data.sx(8)),
                  Expanded(
                    child: Text(
                      bullet,
                      style: TextStyle(
                        color: const Color(0xFFD9D9D9),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentInstructionBlock(
    ResponsivePageData data,
    Map<String, dynamic> paymentConfig,
  ) {
    return Column(
      children: [
        Text(
          'Payment Instructions',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF1F1F39),
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: data.sy(12)),
        Text(
          (paymentConfig['instructions'] ?? '').toString().trim().isNotEmpty
              ? (paymentConfig['instructions'] ?? '').toString()
              : 'Transfer the amount to the official account below, upload a clear screenshot, and wait for office review.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF1F1F39),
            fontSize: data.sp(14).clamp(13.0, 14.0),
            height: 1.7,
          ),
        ),
        SizedBox(height: data.sy(15)),
        _copyCard(
          data,
          label: 'Bank',
          value: (paymentConfig['bankName'] ?? '').toString(),
        ),
        _copyCard(
          data,
          label: 'Account Title',
          value: (paymentConfig['accountTitle'] ?? '').toString(),
        ),
        _copyCard(
          data,
          label: 'Account Number',
          value: (paymentConfig['accountNumber'] ?? '').toString(),
        ),
        _copyCard(
          data,
          label: 'IBAN',
          value: (paymentConfig['iban'] ?? '').toString(),
        ),
      ],
    );
  }

  Widget _copyCard(
    ResponsivePageData data, {
    required String label,
    required String value,
  }) {
    final resolvedValue = value.trim().isEmpty ? '-----' : value.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: data.sy(10)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(data.sx(12)),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          border: Border.all(color: AppColors.borderFor(context)),
          borderRadius: BorderRadius.circular(data.sr(14)),
        ),
        child: Row(
          children: [
            Expanded(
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
                  SizedBox(height: data.sy(4)),
                  Text(
                    resolvedValue,
                    style: TextStyle(
                      color: AppColors.textFor(context),
                      fontSize: data.sp(13).clamp(12.0, 13.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: data.sy(36).clamp(34.0, 38.0),
              decoration: BoxDecoration(
                color: const Color(0xFF9BAC9A),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: TextButton.icon(
                onPressed: resolvedValue == '-----'
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: resolvedValue));
                        AppStatusSnackBar.show(
                          context,
                          message: '$label copied.',
                          type: AppStatusSnackBarType.success,
                        );
                      },
                icon: const Icon(
                  Icons.copy_rounded,
                  color: Colors.white,
                  size: 16,
                ),
                label: const Text(
                  'Copy',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _uploadSection(
    ResponsivePageData data, {
    required Map<String, dynamic>? latestRequest,
  }) {
    return Column(
      children: [
        TextField(
          controller: _payerNameController,
          decoration: InputDecoration(
            labelText: 'Payer Name',
            helperText:
                'Payer name must match account name or payment may be rejected.',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
          ),
        ),
        SizedBox(height: data.sy(16)),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(data.sx(12)),
          decoration: BoxDecoration(
            color: AppColors.surfaceFor(context),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: _pickProof,
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(
                  _proofPath.trim().isEmpty
                      ? 'Upload payment screenshot'
                      : 'Replace payment screenshot',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(double.infinity, data.sy(46)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(data.sr(12)),
                  ),
                ),
              ),
              if (_proofPath.trim().isNotEmpty) ...[
                SizedBox(height: data.sy(8)),
                Text(
                  _proofPath.split('\\').last,
                  style: TextStyle(
                    color: AppColors.mutedFor(context),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: data.sy(14)),
        if (latestRequest != null)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(12)),
            decoration: BoxDecoration(
              color: AppColors.surfaceFor(context),
              borderRadius: BorderRadius.circular(data.sr(14)),
              border: Border.all(color: AppColors.borderFor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Latest Review',
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: data.sy(10)),
                _infoRow(
                  'Status',
                  _statusLabel((latestRequest['status'] ?? '').toString()),
                ),
                _infoRow('Plan', (latestRequest['planLabel'] ?? '').toString()),
                _infoRow('Updated', _dateLabel(latestRequest['updatedAt'])),
                if ((latestRequest['reviewNote'] ?? '')
                    .toString()
                    .trim()
                    .isNotEmpty)
                  _infoRow(
                    'Review Note',
                    (latestRequest['reviewNote'] ?? '').toString(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    final text = value.trim().isEmpty ? '-----' : value.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    ResponsivePageData data,
    Map<String, dynamic> selectedPlan,
    String accountName,
    bool working,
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
            child: ElevatedButton.icon(
              onPressed: working
                  ? null
                  : () => _submitProof(selectedPlan, accountName),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
              ),
              icon: working
                  ? SizedBox(
                      width: data.sr(18),
                      height: data.sr(18),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.camera_alt_rounded, size: 18),
              label: Text(
                'Upload payment screenshot',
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

  String _intervalForPlanData(Map<String, dynamic> plan, String planId) {
    final direct = (plan['interval'] ?? '').toString().trim().toLowerCase();
    if (direct == 'yearly') return 'yearly';
    if (direct == 'monthly') return 'monthly';
    return planId.trim().toLowerCase().endsWith('_yearly')
        ? 'yearly'
        : 'monthly';
  }

  String _displayPlanLabel(Map<String, dynamic> plan, String planId) {
    final label = (plan['label'] ?? '').toString().trim();
    final base = label.isNotEmpty
        ? label
        : _basePlanId(planId)
              .replaceAll('_', ' ')
              .split(' ')
              .where((part) => part.isNotEmpty)
              .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
              .join(' ');
    final interval = _intervalForPlanData(plan, planId);
    return '$base ${interval == 'yearly' ? 'Yearly' : 'Monthly'}'.trim();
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

  String _statusLabel(String status) {
    switch (status.trim()) {
      case 'submitted':
        return 'Submitted';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return status.trim().isEmpty ? 'Pending' : status.trim();
    }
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
}

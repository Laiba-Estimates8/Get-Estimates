import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class HomeownerSubscriptionPlansPage extends StatefulWidget {
  const HomeownerSubscriptionPlansPage({super.key});

  @override
  State<HomeownerSubscriptionPlansPage> createState() =>
      _HomeownerSubscriptionPlansPageState();
}

class _HomeownerSubscriptionPlansPageState
    extends State<HomeownerSubscriptionPlansPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _plans = <_SubscriptionPlan>[
    _SubscriptionPlan(
      id: 'plus',
      name: 'Plus',
      priceLabel: 'PKR 1,500 / month',
      summary: 'For homeowners who want a smoother premium support lane.',
      bullets: <String>[
        'Prepared for future premium homeowner utilities',
        'Built for cleaner account-side upgrade flow',
        'Suitable for active estimate and support journeys',
      ],
    ),
    _SubscriptionPlan(
      id: 'prime',
      name: 'Prime',
      priceLabel: 'PKR 3,900 / month',
      summary:
          'For repeat homeowners managing richer design and project flows.',
      bullets: <String>[
        'Designed for deeper premium account features',
        'Ready for enhanced support and project tooling',
        'Best fit for future priority homeowner experiences',
      ],
      highlighted: true,
    ),
    _SubscriptionPlan(
      id: 'elite',
      name: 'Elite',
      priceLabel: 'PKR 7,500 / month',
      summary: 'For users who want the highest homeowner upgrade tier.',
      bullets: <String>[
        'Top-tier paid experience lane',
        'Prepared for future premium unlocks across the app',
        'Made for the broadest homeowner feature ceiling',
      ],
    ),
  ];

  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvcController = TextEditingController();
  String _selectedPlanId = _plans[1].id;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final name = _nameController.text.trim();
    final numberDigits = _numberController.text.replaceAll(RegExp(r'\D'), '');
    final expiry = _expiryController.text.trim();
    final cvc = _cvcController.text.trim();

    if (name.isEmpty ||
        numberDigits.length < 16 ||
        expiry.length != 5 ||
        cvc.length < 3) {
      await AppMessagePopup.show(
        context,
        title: 'Complete card details',
        message:
            'Select a plan and complete valid card details before continuing.',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() => _submitting = false);
    await AppMessagePopup.show(
      context,
      title: 'Subscription UI ready',
      message:
          'Your ${_selectedPlan.name} plan selection and card details were captured in the homeowner app flow. Live billing activation and real premium homeowner entitlements will be connected in the next backend step.',
    );
  }

  _SubscriptionPlan get _selectedPlan =>
      _plans.firstWhere((plan) => plan.id == _selectedPlanId);

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final shellColor = isDark
            ? AppColors.darkSurface.withValues(alpha: 0.94)
            : const Color.fromRGBO(255, 255, 255, 0.88);
        return SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(16),
                  data.sx(16),
                  data.sy(10),
                ),
                child: Row(
                  children: <Widget>[
                    InkWell(
                      onTap: () => context.pop(),
                      borderRadius: BorderRadius.circular(data.sr(18)),
                      child: Container(
                        width: data.sr(38),
                        height: data.sr(38),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    SizedBox(width: data.sx(12)),
                    Expanded(
                      child: Text(
                        'Subscription Plans',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(20).clamp(18.0, 22.0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(16),
                    data.sy(6),
                    data.sx(16),
                    data.sy(24),
                  ),
                  child: Column(
                    children: <Widget>[
                      _card(
                        data: data,
                        color: shellColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Choose a premium homeowner lane',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkText
                                    : Colors.black,
                                fontSize: data.sp(20).clamp(18.0, 21.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: data.sy(8)),
                            Text(
                              'This screen prepares the homeowner upgrade journey from profile settings so paid features can be connected cleanly later.',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF667085),
                                fontSize: data.sp(13).clamp(12.0, 14.0),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(18)),
                      ..._plans.map(
                        (plan) => Padding(
                          padding: EdgeInsets.only(bottom: data.sy(12)),
                          child: _planTile(
                            data: data,
                            plan: plan,
                            selected: plan.id == _selectedPlanId,
                            onTap: () =>
                                setState(() => _selectedPlanId = plan.id),
                          ),
                        ),
                      ),
                      SizedBox(height: data.sy(6)),
                      _card(
                        data: data,
                        color: shellColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Selected plan',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkText
                                    : Colors.black,
                                fontSize: data.sp(14).clamp(13.0, 15.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: data.sy(6)),
                            Text(
                              '${_selectedPlan.name} • ${_selectedPlan.priceLabel}',
                              style: TextStyle(
                                color: AppColors.primaryGrStart,
                                fontSize: data.sp(17).clamp(15.0, 18.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: data.sy(4)),
                            Text(
                              _selectedPlan.summary,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF667085),
                                fontSize: data.sp(13).clamp(12.0, 14.0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(18)),
                      _card(
                        data: data,
                        color: shellColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.primaryGrStart,
                                  size: data.sr(18),
                                ),
                                SizedBox(width: data.sx(8)),
                                Text(
                                  'Card details',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkText
                                        : Colors.black,
                                    fontSize: data.sp(15).clamp(14.0, 16.0),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: data.sy(14)),
                            _CardField(
                              data: data,
                              label: 'Name on card',
                              hint: 'Name on card',
                              controller: _nameController,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                            ),
                            SizedBox(height: data.sy(10)),
                            _CardField(
                              data: data,
                              label: 'Card number',
                              hint: '1234 5678 9012 3456',
                              controller: _numberController,
                              keyboardType: TextInputType.number,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(19),
                                _CardNumberInputFormatter(),
                              ],
                            ),
                            SizedBox(height: data.sy(10)),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: _CardField(
                                    data: data,
                                    label: 'Expiry date',
                                    hint: 'MM/YY',
                                    controller: _expiryController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: <TextInputFormatter>[
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                      _CardExpiryInputFormatter(),
                                    ],
                                  ),
                                ),
                                SizedBox(width: data.sx(10)),
                                Expanded(
                                  child: _CardField(
                                    data: data,
                                    label: 'CVC',
                                    hint: '123',
                                    controller: _cvcController,
                                    keyboardType: TextInputType.number,
                                    obscureText: true,
                                    inputFormatters: <TextInputFormatter>[
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(18)),
                      _card(
                        data: data,
                        color: shellColor,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.primaryGrStart,
                              size: data.sr(18),
                            ),
                            SizedBox(width: data.sx(10)),
                            Expanded(
                              child: Text(
                                'This is the new profile-entry subscription UI for Homeowner. Billing, saved cards, and live premium entitlements still need the backend activation step.',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : const Color(0xFF667085),
                                  fontSize: data.sp(12.5).clamp(11.5, 13.5),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(22)),
                      SizedBox(
                        width: double.infinity,
                        height: data.sy(52).clamp(48.0, 56.0),
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGrStart,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(data.sr(14)),
                            ),
                            elevation: 0,
                          ),
                          child: _submitting
                              ? SizedBox(
                                  width: data.sr(22),
                                  height: data.sr(22),
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Review subscription',
                                  style: TextStyle(
                                    fontSize: data.sp(15).clamp(14.0, 16.0),
                                    fontWeight: FontWeight.w700,
                                  ),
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
      },
    );
  }

  Widget _card({
    required ResponsivePageData data,
    required Widget child,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(16).clamp(14.0, 18.0)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(data.sr(24)),
      ),
      child: child,
    );
  }

  Widget _planTile({
    required ResponsivePageData data,
    required _SubscriptionPlan plan,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = selected
        ? const Color.fromRGBO(76, 143, 112, 0.18)
        : (isDark
              ? AppColors.darkSurface.withValues(alpha: 0.94)
              : const Color.fromRGBO(255, 255, 255, 0.88));
    final borderColor = selected
        ? AppColors.primaryGrStart
        : (isDark ? AppColors.darkBorder : const Color(0xFFD8E4DC));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(22)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: EdgeInsets.all(data.sx(16).clamp(14.0, 18.0)),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(data.sr(22)),
          border: Border.all(color: borderColor, width: selected ? 1.6 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    plan.name,
                    style: TextStyle(
                      color: isDark ? AppColors.darkText : Colors.black,
                      fontSize: data.sp(18).clamp(16.0, 19.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (plan.highlighted)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(10),
                      vertical: data.sy(4),
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGrGradient,
                      borderRadius: BorderRadius.circular(data.sr(999)),
                    ),
                    child: Text(
                      'Popular',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(11).clamp(10.0, 11.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: data.sy(6)),
            Text(
              plan.priceLabel,
              style: TextStyle(
                color: AppColors.primaryGrStart,
                fontSize: data.sp(16).clamp(14.0, 17.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(8)),
            Text(
              plan.summary,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF667085),
                fontSize: data.sp(12.5).clamp(11.5, 13.5),
                height: 1.4,
              ),
            ),
            SizedBox(height: data.sy(10)),
            ...plan.bullets.map(
              (bullet) => Padding(
                padding: EdgeInsets.only(bottom: data.sy(6)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: EdgeInsets.only(top: data.sy(3)),
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: AppColors.primaryGrStart,
                        size: data.sr(15),
                      ),
                    ),
                    SizedBox(width: data.sx(8)),
                    Expanded(
                      child: Text(
                        bullet,
                        style: TextStyle(
                          color: isDark ? AppColors.darkText : Colors.black87,
                          fontSize: data.sp(12.5).clamp(11.5, 13.5),
                          height: 1.35,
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
}

class _CardField extends StatelessWidget {
  const _CardField({
    required this.data,
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final ResponsivePageData data;
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: data.sp(11.5).clamp(10.5, 12.5),
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: data.sy(6)),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(data.sr(12)),
            border: Border.all(color: const Color(0xFFD8E4DC)),
          ),
          padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            obscureText: obscureText,
            textCapitalization: textCapitalization,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                color: const Color(0xFF98A2B3),
                fontSize: data.sp(13).clamp(12.0, 14.0),
              ),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: data.sy(12)),
            ),
            style: TextStyle(
              color: const Color(0xFF101828),
              fontSize: data.sp(13).clamp(12.0, 14.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && index % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[index]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _CardExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length && index < 4; index++) {
      if (index == 2) {
        buffer.write('/');
      }
      buffer.write(digits[index]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _SubscriptionPlan {
  const _SubscriptionPlan({
    required this.id,
    required this.name,
    required this.priceLabel,
    required this.summary,
    required this.bullets,
    this.highlighted = false,
  });

  final String id;
  final String name;
  final String priceLabel;
  final String summary;
  final List<String> bullets;
  final bool highlighted;
}

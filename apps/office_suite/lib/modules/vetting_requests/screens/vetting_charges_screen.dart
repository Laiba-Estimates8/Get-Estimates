import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/vetting_pricing_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class VettingChargesScreen extends StatefulWidget {
  const VettingChargesScreen({super.key});

  @override
  State<VettingChargesScreen> createState() => _VettingChargesScreenState();
}

class _VettingChargesScreenState extends State<VettingChargesScreen>
    with TickerProviderStateMixin {
  final _service = VettingPricingService();
  final _moneyFmt = NumberFormat('#,##0');
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _ctrls = {};
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _load();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final charges = await _service.getCharges();
    for (final entry in charges.entries) {
      final controller = TextEditingController(
        text: entry.value.toStringAsFixed(0),
      );
      controller.addListener(_refreshSummary);
      _ctrls[entry.key] = controller;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    _entranceController.forward();
  }

  void _refreshSummary() {
    if (mounted) setState(() {});
  }

  double get _total => _ctrls.values.fold(
    0,
    (sum, controller) => sum + (double.tryParse(controller.text.trim()) ?? 0),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final payload = <String, double>{};
      for (final entry in _ctrls.entries) {
        payload[entry.key] = double.parse(entry.value.text.trim());
      }
      await _service.saveCharges(
        payload,
        updatedBy: AuthService().currentUser?.uid,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vetting charges updated successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const _LuxuryLoadingState();
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PricingHero(
                  animation: _ambientController,
                  entrance: _entranceController,
                  categoryCount: _ctrls.length,
                  total: _moneyFmt.format(_total),
                ),
                const SizedBox(height: 20),
                _buildWorkspace(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkspace() {
    final reveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(.12, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: reveal,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .06),
          end: Offset.zero,
        ).animate(reveal),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 920;
            final editor = _ChargeEditorPanel(
              controllers: _ctrls,
              entrance: _entranceController,
            );
            final summary = _SummaryPanel(
              controllers: _ctrls,
              total: _total,
              moneyFmt: _moneyFmt,
              saving: _saving,
              onSave: _save,
            );
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: editor),
                  const SizedBox(width: 20),
                  Expanded(flex: 4, child: summary),
                ],
              );
            }
            return Column(
              children: [editor, const SizedBox(height: 16), summary],
            );
          },
        ),
      ),
    );
  }
}

class _PricingHero extends StatelessWidget {
  const _PricingHero({
    required this.animation,
    required this.entrance,
    required this.categoryCount,
    required this.total,
  });

  final Animation<double> animation;
  final Animation<double> entrance;
  final int categoryCount;
  final String total;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([animation, entrance]),
      builder: (context, _) {
        final reveal = Curves.easeOutBack.transform(entrance.value);
        return Transform.scale(
          alignment: Alignment.topCenter,
          scale: .96 + (.04 * reveal),
          child: Opacity(
            opacity: entrance.value,
            child: Container(
              height: 190,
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
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF164F3D).withValues(alpha: .24),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -75 + (animation.value * 25),
                    top: -115 + (animation.value * 15),
                    child: const _Ring(size: 280),
                  ),
                  Positioned(
                    right: 270 - (animation.value * 18),
                    bottom: -105 + (animation.value * 16),
                    child: const _Ring(size: 200),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(28),
                    child: Row(
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .2),
                            ),
                          ),
                          child: const Icon(
                            Icons.price_change_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        const SizedBox(width: 22),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Vetting Pricing Studio',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.6,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'Set clear category rates used by CX when preparing every vetting request.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .78),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  _HeroMetric(
                                    icon: Icons.category_outlined,
                                    value: '$categoryCount',
                                    label: 'Categories',
                                  ),
                                  const SizedBox(width: 10),
                                  _HeroMetric(
                                    icon: Icons.account_balance_wallet_outlined,
                                    value: 'PKR $total',
                                    label: 'Combined rate',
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
                            ).withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(
                                0xFFB9F6D6,
                              ).withValues(alpha: .3),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.bolt_rounded,
                                color: Color(0xFFB9F6D6),
                                size: 17,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'LIVE PRICING',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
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
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size});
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

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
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
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: .13)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFB9F6D6), size: 17),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .65),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChargeEditorPanel extends StatelessWidget {
  const _ChargeEditorPanel({required this.controllers, required this.entrance});
  final Map<String, TextEditingController> controllers;
  final Animation<double> entrance;

  static const _icons = [
    Icons.window_rounded,
    Icons.door_front_door_outlined,
    Icons.view_quilt_outlined,
    Icons.fence_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle(
            icon: Icons.tune_rounded,
            title: 'Category rates',
            subtitle: 'Enter the approved per-unit price for each service.',
          ),
          const SizedBox(height: 20),
          ...controllers.entries.toList().asMap().entries.map((indexed) {
            final index = indexed.key;
            final entry = indexed.value;
            final itemAnimation = CurvedAnimation(
              parent: entrance,
              curve: Interval(
                (.18 + (index * .09)).clamp(0, .65),
                (.52 + (index * .09)).clamp(.4, 1),
                curve: Curves.easeOutCubic,
              ),
            );
            return FadeTransition(
              opacity: itemAnimation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(.08, 0),
                  end: Offset.zero,
                ).animate(itemAnimation),
                child: _ChargeFieldCard(
                  icon: _icons[index % _icons.length],
                  label: entry.key,
                  controller: entry.value,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ChargeFieldCard extends StatefulWidget {
  const _ChargeFieldCard({
    required this.icon,
    required this.label,
    required this.controller,
  });
  final IconData icon;
  final String label;
  final TextEditingController controller;

  @override
  State<_ChargeFieldCard> createState() => _ChargeFieldCardState();
}

class _ChargeFieldCardState extends State<_ChargeFieldCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered || _focused;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(0, active ? -3 : 0, 0),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF4FBF7) : const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: active ? AppColors.primary : const Color(0xFFDDE8E2),
            width: active ? 1.3 : 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .1),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                widget.icon,
                color: active ? Colors.white : AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text('Per-unit vetting charge', style: AppText.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 190,
              child: Focus(
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: TextFormField(
                  controller: widget.controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    prefixText: 'PKR  ',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD9E6DF)),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    final number = double.tryParse(value.trim());
                    if (number == null || number < 0) return 'Invalid amount';
                    return null;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.controllers,
    required this.total,
    required this.moneyFmt,
    required this.saving,
    required this.onSave,
  });
  final Map<String, TextEditingController> controllers;
  final double total;
  final NumberFormat moneyFmt;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PanelTitle(
            icon: Icons.receipt_long_rounded,
            title: 'Pricing summary',
            subtitle: 'A live overview of the configured rate card.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEDF9F3), Color(0xFFF8FCFA)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD3E9DD)),
            ),
            child: Column(
              children: controllers.entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(entry.key, style: AppText.bodySmall),
                          ),
                          Text(
                            'PKR ${moneyFmt.format(double.tryParse(entry.value.text.trim()) ?? 0)}',
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF123F32),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calculate_outlined,
                    color: Color(0xFFB9F6D6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COMBINED RATE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .62),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .8,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'PKR ${moneyFmt.format(total)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: saving ? null : onSave,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.verified_rounded, size: 19),
            label: Text(saving ? 'Saving changes...' : 'Save pricing changes'),
          ),
          const SizedBox(height: 10),
          Text(
            'Changes apply to new CX vetting requests.',
            textAlign: TextAlign.center,
            style: AppText.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h3),
              const SizedBox(height: 3),
              Text(subtitle, style: AppText.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

BoxDecoration _panelDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: const Color(0xFFDDE8E2)),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF123F32).withValues(alpha: .07),
        blurRadius: 22,
        offset: const Offset(0, 10),
      ),
    ],
  );
}

class _LuxuryLoadingState extends StatelessWidget {
  const _LuxuryLoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 16),
          Text('Preparing pricing studio…', style: AppText.body),
        ],
      ),
    );
  }
}

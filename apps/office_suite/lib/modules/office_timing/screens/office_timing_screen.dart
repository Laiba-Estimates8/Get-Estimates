import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:office_suite/theme/app_theme.dart';

class OfficeTimingScreen extends StatefulWidget {
  const OfficeTimingScreen({super.key});

  @override
  State<OfficeTimingScreen> createState() => _OfficeTimingScreenState();
}

class _OfficeTimingScreenState extends State<OfficeTimingScreen>
    with SingleTickerProviderStateMixin {
  static const _departments = <_DeptItem>[
    _DeptItem(
      key: 'mag',
      label: 'Market Analysis & Growth',
      icon: Icons.insights_outlined,
    ),
    _DeptItem(key: 'sales', label: 'Sales', icon: Icons.trending_up_rounded),
    _DeptItem(key: 'fse', label: 'FSE', icon: Icons.route_outlined),
    _DeptItem(key: 'qc', label: 'QC', icon: Icons.fact_check_outlined),
    _DeptItem(key: 'vetting', label: 'Vetting', icon: Icons.verified_outlined),
    _DeptItem(key: 'cx', label: 'CX', icon: Icons.support_agent_outlined),
    _DeptItem(key: 'hr', label: 'HR', icon: Icons.groups_2_outlined),
    _DeptItem(
      key: 'finance',
      label: 'Finance',
      icon: Icons.account_balance_wallet_outlined,
    ),
    _DeptItem(
      key: 'technologydevelopment',
      label: 'Technology Development',
      icon: Icons.code_rounded,
    ),
    _DeptItem(
      key: 'admin',
      label: 'Admin / Operations',
      icon: Icons.admin_panel_settings_outlined,
    ),
    _DeptItem(
      key: 'general',
      label: 'General Fallback',
      icon: Icons.schedule_outlined,
    ),
  ];

  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = FirebaseFirestore.instance.collection('office_timing');
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TimingHero(animation: _entranceController),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Department schedules',
                        style: AppText.h2.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Manage working hours, grace periods, and late-fee rules.',
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F4ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCFE6D9)),
                  ),
                  child: Text(
                    '${_departments.length} departments',
                    style: AppText.label.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: col.snapshots(),
              builder: (context, snap) {
                final byKey = <String, Map<String, dynamic>>{};
                for (final d in snap.data?.docs ?? const []) {
                  byKey[d.id] = d.data();
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 940 ? 2 : 1;
                    final gap = 14.0;
                    final cardWidth =
                        (constraints.maxWidth - (gap * (columns - 1))) /
                        columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: _departments.asMap().entries.map((entry) {
                        final index = entry.key;
                        final dept = entry.value;
                        final data =
                            byKey[dept.key] ?? const <String, dynamic>{};
                        final sh = (data['startHour'] as num?)?.toInt() ?? 9;
                        final sm = (data['startMinute'] as num?)?.toInt() ?? 0;
                        final eh = (data['endHour'] as num?)?.toInt() ?? 18;
                        final em = (data['endMinute'] as num?)?.toInt() ?? 0;
                        final grace =
                            (data['lateGraceMinutes'] as num?)?.toInt() ??
                            (data['graceMinutes'] as num?)?.toInt() ??
                            15;
                        final lateFee =
                            (data['lateFeePerDay'] as num?)?.toDouble() ?? 100;
                        final start = (index * 0.055).clamp(0.0, 0.62);
                        final animation = CurvedAnimation(
                          parent: _entranceController,
                          curve: Interval(
                            start,
                            (start + 0.38).clamp(0.0, 1.0),
                            curve: Curves.easeOutCubic,
                          ),
                        );
                        return SizedBox(
                          width: cardWidth,
                          child: _DepartmentTimingCard(
                            department: dept,
                            startTime: _fmt(sh, sm),
                            endTime: _fmt(eh, em),
                            graceMinutes: grace,
                            lateFee: lateFee,
                            animation: animation,
                            onEdit: () => _openEditDialog(
                              context: context,
                              dept: dept,
                              initialStart: TimeOfDay(hour: sh, minute: sm),
                              initialEnd: TimeOfDay(hour: eh, minute: em),
                              initialGrace: grace,
                              initialLateFee: lateFee,
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int h, int m) {
    final hh = h.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _openEditDialog({
    required BuildContext context,
    required _DeptItem dept,
    required TimeOfDay initialStart,
    required TimeOfDay initialEnd,
    required int initialGrace,
    required double initialLateFee,
  }) async {
    var start = initialStart;
    var end = initialEnd;
    final graceCtrl = TextEditingController(text: initialGrace.toString());
    final lateFeeCtrl = TextEditingController(
      text: initialLateFee.toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close office timing editor',
      barrierColor: Colors.black.withValues(alpha: 0.58),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            Future<void> pickStart() async {
              final t = await showTimePicker(context: ctx, initialTime: start);
              if (t != null) setStateDialog(() => start = t);
            }

            Future<void> pickEnd() async {
              final t = await showTimePicker(context: ctx, initialTime: end);
              if (t != null) setStateDialog(() => end = t);
            }

            String fmt(TimeOfDay t) =>
                '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
            final startMinutes = (start.hour * 60) + start.minute;
            final endMinutes = (end.hour * 60) + end.minute;
            final durationMinutes = endMinutes > startMinutes
                ? endMinutes - startMinutes
                : (24 * 60) - startMinutes + endMinutes;
            final durationLabel =
                '${durationMinutes ~/ 60}h ${durationMinutes % 60}m';

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              titlePadding: EdgeInsets.zero,
              title: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0E4F39), Color(0xFF2B765A)],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(dept.icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Edit office timing',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dept.label,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              content: SizedBox(
                width: 500,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'SHIFT WINDOW',
                            style: AppText.label.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F4ED),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '$durationLabel shift',
                              style: AppText.label.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _DialogTimeTile(
                              label: 'START TIME',
                              value: fmt(start),
                              icon: Icons.login_rounded,
                              onTap: pickStart,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'WORKDAY',
                                  style: AppText.label.copyWith(
                                    fontSize: 9,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: _DialogTimeTile(
                              label: 'END TIME',
                              value: fmt(end),
                              icon: Icons.logout_rounded,
                              onTap: pickEnd,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'ATTENDANCE RULES',
                        style: AppText.label.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: graceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Late grace minutes',
                          hintText: '15',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          suffixText: 'minutes',
                          filled: true,
                          fillColor: const Color(0xFFF6F9F7),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: Color(0xFFDCE8E1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n < 0 || n > 180) {
                            return 'Enter 0-180';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: lateFeeCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Default late fee per day (PKR)',
                          hintText: '300',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          prefixText: 'PKR  ',
                          filled: true,
                          fillColor: const Color(0xFFF6F9F7),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: Color(0xFFDCE8E1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim());
                          if (n == null || n < 0) {
                            return 'Enter valid amount';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final grace = int.parse(graceCtrl.text.trim());
                    final lateFee = double.parse(lateFeeCtrl.text.trim());
                    await FirebaseFirestore.instance
                        .collection('office_timing')
                        .doc(dept.key)
                        .set({
                          'department': dept.key,
                          'departmentLabel': dept.label,
                          'startHour': start.hour,
                          'startMinute': start.minute,
                          'endHour': end.hour,
                          'endMinute': end.minute,
                          'graceMinutes': grace,
                          'lateGraceMinutes': grace,
                          'lateFeePerDay': lateFee,
                          'updatedAt': FieldValue.serverTimestamp(),
                        }, SetOptions(merge: true));
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Office timing updated')),
                    );
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Save changes'),
                ),
              ],
            );
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _DialogTimeTile extends StatefulWidget {
  const _DialogTimeTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_DialogTimeTile> createState() => _DialogTimeTileState();
}

class _DialogTimeTileState extends State<_DialogTimeTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.025 : 1,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _hovered
                      ? const [Color(0xFFE3F4EB), Color(0xFFF3FAF6)]
                      : const [Color(0xFFF2F8F5), Color(0xFFFAFCFB)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _hovered
                      ? const Color(0xFF8DC5A7)
                      : const Color(0xFFD8E8DF),
                ),
                boxShadow: _hovered
                    ? const [
                        BoxShadow(
                          color: Color(0x18104F3A),
                          blurRadius: 16,
                          offset: Offset(0, 7),
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: AppText.label.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.value,
                          style: AppText.h2.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.expand_more_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeptItem {
  const _DeptItem({required this.key, required this.label, required this.icon});

  final String key;
  final String label;
  final IconData icon;
}

class _TimingHero extends StatelessWidget {
  const _TimingHero({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 16 * (1 - animation.value)),
          child: child,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 154),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A4433), Color(0xFF176B50), Color(0xFF318664)],
              stops: [0, 0.58, 1],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x30104F3A),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -18,
                top: -54,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0x18FFFFFF),
                      width: 22,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 92,
                bottom: -64,
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x0FFFFFFF),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Office Timing',
                          style: AppText.h1.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Create a consistent workday across every department.',
                          style: AppText.body.copyWith(color: Colors.white70),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: const [
                            _HeroBadge(
                              icon: Icons.access_time_rounded,
                              label: 'Shift schedules',
                            ),
                            _HeroBadge(
                              icon: Icons.timer_outlined,
                              label: 'Grace controls',
                            ),
                            _HeroBadge(
                              icon: Icons.payments_outlined,
                              label: 'Late-fee rules',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFFBEEBD6)),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.label.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartmentTimingCard extends StatefulWidget {
  const _DepartmentTimingCard({
    required this.department,
    required this.startTime,
    required this.endTime,
    required this.graceMinutes,
    required this.lateFee,
    required this.animation,
    required this.onEdit,
  });

  final _DeptItem department;
  final String startTime;
  final String endTime;
  final int graceMinutes;
  final double lateFee;
  final Animation<double> animation;
  final VoidCallback onEdit;

  @override
  State<_DepartmentTimingCard> createState() => _DepartmentTimingCardState();
}

class _DepartmentTimingCardState extends State<_DepartmentTimingCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: widget.animation,
      child: AnimatedBuilder(
        animation: widget.animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 18 * (1 - widget.animation.value)),
          child: child,
        ),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _hovered
                    ? const Color(0xFF9DCEB6)
                    : const Color(0xFFDDE9E2),
              ),
              boxShadow: [
                BoxShadow(
                  color: _hovered
                      ? const Color(0x24104F3A)
                      : const Color(0x0D123C2D),
                  blurRadius: _hovered ? 24 : 14,
                  offset: Offset(0, _hovered ? 10 : 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE4F4EB), Color(0xFFF2F8F5)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        widget.department.icon,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.department.label,
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Standard department schedule',
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Edit ${widget.department.label}',
                      onPressed: widget.onEdit,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFE7F4ED),
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7FAF8),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE4ECE7)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TimeBlock(
                          label: 'START',
                          time: widget.startTime,
                          icon: Icons.login_rounded,
                        ),
                      ),
                      Container(
                        width: 42,
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: const Color(0xFFBFD8CA),
                      ),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF3A9B72),
                        ),
                      ),
                      Container(
                        width: 42,
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: const Color(0xFFBFD8CA),
                      ),
                      Expanded(
                        child: _TimeBlock(
                          label: 'END',
                          time: widget.endTime,
                          icon: Icons.logout_rounded,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RuleChip(
                      icon: Icons.timer_outlined,
                      text: '${widget.graceMinutes} min grace',
                    ),
                    _RuleChip(
                      icon: Icons.payments_outlined,
                      text: 'PKR ${widget.lateFee.toStringAsFixed(0)} late fee',
                      highlight: widget.lateFee > 0,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.label,
    required this.time,
    required this.icon,
    this.alignEnd = false,
  });

  final String label;
  final String time;
  final IconData icon;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppText.label.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: AppText.h2.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({
    required this.icon,
    required this.text,
    this.highlight = false,
  });

  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final background = highlight
        ? const Color(0xFFFFF4E6)
        : const Color(0xFFEDF5F1);
    final foreground = highlight ? const Color(0xFFB85A10) : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppText.label.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

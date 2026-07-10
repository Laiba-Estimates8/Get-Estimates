import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:office_suite/theme/app_theme.dart';

class OfficeTimingScreen extends StatelessWidget {
  const OfficeTimingScreen({super.key});

  static const _departments = <_DeptItem>[
    _DeptItem(key: 'mag', label: 'Market Analysis & Growth'),
    _DeptItem(key: 'sales', label: 'Sales'),
    _DeptItem(key: 'fse', label: 'FSE'),
    _DeptItem(key: 'qc', label: 'QC'),
    _DeptItem(key: 'vetting', label: 'Vetting'),
    _DeptItem(key: 'cx', label: 'CX'),
    _DeptItem(key: 'hr', label: 'HR'),
    _DeptItem(key: 'finance', label: 'Finance'),
    _DeptItem(key: 'technologydevelopment', label: 'Technology Development'),
    _DeptItem(key: 'admin', label: 'Admin / Operations'),
    _DeptItem(key: 'general', label: 'General Fallback'),
  ];

  @override
  Widget build(BuildContext context) {
    final col = FirebaseFirestore.instance.collection('office_timing');
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Office Timing',
              style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Set duty start/end time per department. Late rules and default late fee are applied in salary logs.',
              style: AppText.bodySmall,
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: col.snapshots(),
              builder: (context, snap) {
                final byKey = <String, Map<String, dynamic>>{};
                for (final d in snap.data?.docs ?? const []) {
                  byKey[d.id] = d.data();
                }

                return Column(
                  children: _departments.map((dept) {
                    final data = byKey[dept.key] ?? const <String, dynamic>{};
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
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      dept.label,
                                      style: AppText.body.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _openEditDialog(
                                      context: context,
                                      dept: dept,
                                      initialStart: TimeOfDay(
                                        hour: sh,
                                        minute: sm,
                                      ),
                                      initialEnd: TimeOfDay(
                                        hour: eh,
                                        minute: em,
                                      ),
                                      initialGrace: grace,
                                      initialLateFee: lateFee,
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _tag('Start: ${_fmt(sh, sm)}'),
                                  _tag('End: ${_fmt(eh, em)}'),
                                  _tag('Grace: ${grace}m'),
                                  _tag(
                                    'Late fee/day: PKR ${lateFee.toStringAsFixed(0)}',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(text, style: AppText.label),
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

    await showDialog<void>(
      context: context,
      builder: (ctx) {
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

            return AlertDialog(
              title: Text('Office Timing - ${dept.label}'),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: pickStart,
                              child: Text('Start: ${fmt(start)}'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: pickEnd,
                              child: Text('End: ${fmt(end)}'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: graceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Late grace minutes',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n < 0 || n > 180) {
                            return 'Enter 0-180';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: lateFeeCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Default late fee per day (PKR)',
                          border: OutlineInputBorder(),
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
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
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
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _DeptItem {
  const _DeptItem({required this.key, required this.label});
  final String key;
  final String label;
}

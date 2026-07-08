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

class _VettingChargesScreenState extends State<VettingChargesScreen> {
  final _service = VettingPricingService();
  final _moneyFmt = NumberFormat('#,##0');
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _ctrls = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final charges = await _service.getCharges();
    for (final entry in charges.entries) {
      _ctrls[entry.key] = TextEditingController(
        text: entry.value.toStringAsFixed(0),
      );
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Vetting charges updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.price_change_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Text('Vetting Category Charges', style: AppText.h3),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Define per-unit charges used by CX when creating vetting requests.',
                  style: AppText.bodySmall,
                ),
                const SizedBox(height: 14),
                ..._ctrls.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text(entry.key, style: AppText.body)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: entry.value,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Charge (PKR)',
                              prefixText: 'PKR ',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              final n = double.tryParse(v.trim());
                              if (n == null || n < 0) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current charge summary', style: AppText.label),
                      const SizedBox(height: 6),
                      ..._ctrls.entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '${e.key}: PKR ${_moneyFmt.format(double.tryParse(e.value.text.trim()) ?? 0)}',
                            style: AppText.bodySmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 16),
                  label: Text(_saving ? 'Saving...' : 'Save Charges'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

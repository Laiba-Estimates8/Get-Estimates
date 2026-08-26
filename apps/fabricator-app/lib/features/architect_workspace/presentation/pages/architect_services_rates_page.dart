import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_form_widgets.dart';
import 'package:flutter/material.dart';

class ArchitectServicesRatesPage extends StatefulWidget {
  const ArchitectServicesRatesPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  State<ArchitectServicesRatesPage> createState() =>
      _ArchitectServicesRatesPageState();
}

class _ArchitectServicesRatesPageState
    extends State<ArchitectServicesRatesPage> {
  final _store = ArchitectWorkspaceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
    _load();
  }

  Future<void> _load() async {
    await _store.load();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _showServiceEditor({int? index}) async {
    final existing = index == null ? null : _store.additionalServices[index];
    final result = await showModalBottomSheet<ArchitectServiceItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ServiceEditorSheet(service: existing),
    );
    if (result == null) return;
    try {
      if (index == null) {
        await _store.addAdditionalService(result);
      } else {
        await _store.updateAdditionalService(index, result);
      }
      if (!mounted) return;
      if (index == null) {
        await _showServiceAddedPopup(result);
      } else {
        _message('Service updated.');
      }
    } catch (error) {
      if (mounted) _message('Service could not be saved: $error');
    }
  }

  Future<void> _showServiceAddedPopup(ArchitectServiceItem service) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5ED),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.primaryGrEnd,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Service added',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textFor(dialogContext),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                service.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mutedFor(dialogContext),
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground(dialogContext),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderFor(dialogContext)),
                ),
                child: Text(
                  'Rs. ${service.rate} / sq. ft.',
                  style: const TextStyle(
                    color: AppColors.primaryGrEnd,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ArchitectPrimaryButton(
                label: 'Done',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteService(int index) async {
    final service = _store.additionalServices[index];
    final confirmed = await showArchitectDeleteSheet(
      context,
      title: 'Delete ${service.name}?',
      message: 'This service and its rate will be removed from your profile.',
    );
    if (!confirmed) return;
    await _store.deleteAdditionalService(index);
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ArchitectFormPage(
      title: 'My Services',
      subtitle: 'Show clients what you offer and what each service costs.',
      onBack: widget.onBack,
      centerTitle: true,
      children: [
        _ServicesOverview(
          serviceCount: _store.additionalServices.length,
          onAdd: () => _showServiceEditor(),
        ),
        const SizedBox(height: 14),
        ArchitectFormSection(
          title: 'Your service list',
          subtitle: 'Add each professional service with its starting rate.',
          child: Column(
            children: [
              if (_store.additionalServices.isEmpty)
                _EmptyServices(onAdd: () => _showServiceEditor())
              else ...[
                for (
                  var index = 0;
                  index < _store.additionalServices.length;
                  index++
                ) ...[
                  _ServiceRow(
                    service: _store.additionalServices[index],
                    onEdit: () => _showServiceEditor(index: index),
                    onDelete: () => _deleteService(index),
                  ),
                  if (index < _store.additionalServices.length - 1)
                    const SizedBox(height: 10),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _showServiceEditor(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add another service'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGrEnd,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ServicesOverview extends StatelessWidget {
  const _ServicesOverview({required this.serviceCount, required this.onAdd});

  final int serviceCount;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF285B47), Color(0xFF438565)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x263F7F62),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.design_services_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$serviceCount active services',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Keep your profile pricing up to date',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Add service',
            onPressed: onAdd,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryGrEnd,
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _ServiceEditorSheet extends StatefulWidget {
  const _ServiceEditorSheet({this.service});

  final ArchitectServiceItem? service;

  @override
  State<_ServiceEditorSheet> createState() => _ServiceEditorSheetState();
}

class _ServiceEditorSheetState extends State<_ServiceEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _rate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.service?.name ?? '');
    _rate = TextEditingController(text: widget.service?.rate ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final rate = _rate.text.trim();
    if (name.isEmpty || !_isValidRate(rate)) {
      setState(() => _error = 'Add a service name and a valid rate.');
      return;
    }
    Navigator.pop(context, ArchitectServiceItem(name: name, rate: rate));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.service != null;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.pageBackground(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderFor(context),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                editing ? 'Edit service' : 'Add a service',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textFor(context),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              ArchitectFormField(
                controller: _name,
                label: 'Service name',
                hint: '3D interior visualization',
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              ArchitectFormField(
                controller: _rate,
                label: 'Rate',
                hint: 'Starting rate',
                keyboardType: TextInputType.number,
                prefixText: 'Rs. ',
                suffixText: '/ sq. ft.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFB5473C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ArchitectPrimaryButton(
                label: editing ? 'Save service' : 'Add service',
                icon: editing ? Icons.check_rounded : Icons.add_rounded,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _isValidRate(String value) {
  final parsed = double.tryParse(value.replaceAll(',', '').trim());
  return parsed != null && parsed > 0;
}

class _EmptyServices extends StatelessWidget {
  const _EmptyServices({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          Icons.design_services_outlined,
          size: 38,
          color: AppColors.primaryGrStart,
        ),
        const SizedBox(height: 8),
        Text(
          'No additional services',
          style: TextStyle(
            color: AppColors.textFor(context),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Add only the services you offer separately.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.mutedFor(context), fontSize: 12),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Create your first service'),
        ),
      ],
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.service,
    required this.onEdit,
    required this.onDelete,
  });

  final ArchitectServiceItem service;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.pageBackground(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5ED),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.architecture_rounded,
              color: AppColors.primaryGrEnd,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Rs. ${service.rate} / sq. ft.',
                  style: const TextStyle(
                    color: AppColors.primaryGrEnd,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit service',
            onPressed: onEdit,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Delete service',
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

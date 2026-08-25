import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class ArchitectServicesRatesPage extends StatefulWidget {
  const ArchitectServicesRatesPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<ArchitectServicesRatesPage> createState() =>
      _ArchitectServicesRatesPageState();
}

class _ArchitectServicesRatesPageState
    extends State<ArchitectServicesRatesPage> {
  final store = ArchitectWorkspaceStore.instance;
  late final TextEditingController packageController;
  late final TextEditingController drawingsController;

  @override
  void initState() {
    super.initState();
    packageController = TextEditingController(text: store.completePackageRate);
    drawingsController = TextEditingController(text: store.drawingsRate);
    store.addListener(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_refresh);
    packageController.dispose();
    drawingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: ArchitectReveal(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _BoardBackButton(onTap: widget.onBack),
                  const Expanded(
                    child: Text(
                      'Services & rates',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 52),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'Set clear pricing homeowners can understand.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, height: 1.3),
              ),
              const SizedBox(height: 22),
              _ServiceBoard(
                customCount: store.additionalServices.length,
                onAdd: _showAddService,
              ),
              const SizedBox(height: 26),
              const Text(
                'Your signature rates',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'These two rates are shown to homeowners on your public architect profile.',
                style: TextStyle(color: Colors.grey.shade600, height: 1.4),
              ),
              const SizedBox(height: 16),
              _RateCard(
                icon: Icons.architecture_rounded,
                title: 'Complete architectural package',
                description:
                    'Concept, drawings, 3D views, and professional support.',
                controller: packageController,
              ),
              const SizedBox(height: 14),
              _RateCard(
                icon: Icons.draw_rounded,
                title: 'Architectural drawings',
                description:
                    'Plans, elevations, sections, and detailed documentation.',
                controller: drawingsController,
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Save rates'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
              ),
              if (store.additionalServices.isNotEmpty) ...[
                const SizedBox(height: 26),
                const Text(
                  'Additional services',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                for (
                  var index = 0;
                  index < store.additionalServices.length;
                  index++
                )
                  _AdditionalServiceRow(
                    service: store.additionalServices[index],
                    onEdit: () => _showServiceEditor(index: index),
                    onDelete: () => store.deleteAdditionalService(index),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (packageController.text.trim().isEmpty ||
        drawingsController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add both service rates before saving.')),
      );
      return;
    }
    await store.updateServiceRates(
      completeRate: packageController.text,
      drawingsRate: drawingsController.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Services and rates updated everywhere.')),
    );
  }

  Future<void> _showAddService() => _showServiceEditor();

  Future<void> _showServiceEditor({int? index}) async {
    final existing = index == null ? null : store.additionalServices[index];
    final name = TextEditingController(text: existing?.name ?? '');
    final rate = TextEditingController(text: existing?.rate ?? '');
    String? error;
    final result = await showModalBottomSheet<ArchitectServiceItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF7FBF9),
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1E5D48), Color(0xFF4F9A75)],
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 42,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .16),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            index == null ? 'Add a service' : 'Edit service',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Create a clear price point homeowners can trust.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SERVICE DETAILS',
                            style: TextStyle(
                              color: Color(0xFF4F806B),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _LuxuryServiceField(
                            controller: name,
                            autofocus: true,
                            label: 'Service name',
                            hint: 'e.g. 3D interior visualization',
                            icon: Icons.design_services_rounded,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 13),
                          _LuxuryServiceField(
                            controller: rate,
                            label: 'Rate per square foot',
                            hint: 'Enter your starting rate',
                            icon: Icons.payments_rounded,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            prefix: 'Rs. ',
                            suffix: '/ sq. ft.',
                          ),
                          if (error != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: Color(0xFFB85D50),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  error!,
                                  style: const TextStyle(
                                    color: Color(0xFFB85D50),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                if (name.text.trim().isEmpty ||
                                    rate.text.trim().isEmpty) {
                                  setSheetState(
                                    () => error =
                                        'Add a service name and rate to continue.',
                                  );
                                  return;
                                }
                                Navigator.pop(
                                  sheetContext,
                                  ArchitectServiceItem(
                                    name: name.text.trim(),
                                    rate: rate.text.trim(),
                                  ),
                                );
                              },
                              icon: Icon(
                                index == null
                                    ? Icons.add_rounded
                                    : Icons.check_rounded,
                              ),
                              label: Text(
                                index == null ? 'Add service' : 'Save changes',
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(57),
                                 backgroundColor: AppColors.primaryGrStart,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    name.dispose();
    rate.dispose();
    if (result == null) return;
    if (index == null) {
      await store.addAdditionalService(result);
    } else {
      await store.updateAdditionalService(index, result);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('New service added and synced.')),
    );
  }
}

class _LuxuryServiceField extends StatelessWidget {
  const _LuxuryServiceField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.prefix,
    this.suffix,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? prefix;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      style: const TextStyle(
        color: Color(0xFF17232A),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF3F8065), size: 21),
        prefixText: prefix,
        suffixText: suffix,
        prefixStyle: const TextStyle(
          color: Color(0xFF3F8065),
          fontWeight: FontWeight.w800,
        ),
        suffixStyle: const TextStyle(
          color: Color(0xFF71827C),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(color: Color(0xFFD7E8DE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(color: Color(0xFFD7E8DE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(color: Color(0xFF3F8065), width: 1.8),
        ),
        floatingLabelStyle: const TextStyle(
          color: Color(0xFF3F8065),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BoardBackButton extends StatelessWidget {
  const _BoardBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF3F8062),
    elevation: 3,
    shadowColor: const Color(0x330F5138),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: const SizedBox(
        width: 52,
        height: 52,
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 19,
          color: Colors.white,
        ),
      ),
    ),
  );
}

class _ServiceBoard extends StatelessWidget {
  const _ServiceBoard({required this.customCount, required this.onAdd});

  final int customCount;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Container(
    height: 390,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(34),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D14352A),
          blurRadius: 22,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onAdd,
          child: Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF66B88E), Color(0xFF3F8A68)],
              ),
              border: Border.all(color: const Color(0xFFBDE2CD), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x443F8A68),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
                BoxShadow(
                  color: Color(0x55306D52),
                  blurRadius: 0,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, size: 64, color: Colors.white),
          ),
        ),
        const SizedBox(height: 34),
        Text(
          customCount == 0
              ? 'Create your first service'
              : 'Add another service',
          style: const TextStyle(
            color: Color(0xFF17232A),
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          child: Text(
            customCount == 0
                ? 'Set a clear rate for every specialist service you offer homeowners.'
                : '$customCount custom service${customCount == 1 ? '' : 's'} already added to your studio.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF697B84),
              fontSize: 15,
              height: 1.45,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AdditionalServiceRow extends StatelessWidget {
  const _AdditionalServiceRow({
    required this.service,
    required this.onEdit,
    required this.onDelete,
  });

  final ArchitectServiceItem service;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFEAF4EF),
        child: Icon(Icons.add_business_rounded, color: Color(0xFF3F7F62)),
      ),
      title: Text(
        service.name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text('Rs. ${service.rate} / sq. ft.'),
      trailing: PopupMenuButton<String>(
        onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit service')),
          PopupMenuItem(value: 'delete', child: Text('Delete service')),
        ],
      ),
    ),
  );
}

class _RateCard extends StatelessWidget {
  const _RateCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.controller,
  });

  final IconData icon;
  final String title;
  final String description;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFDCEBE2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x101F5B43),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEAF7F0), Color(0xFFD4EBDD)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFC2DFCE)),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, color: const Color(0xFF3F7F62), size: 29),
                    const Positioned(
                      right: 7,
                      top: 7,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFF66A984),
                        size: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF7F0),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'FEATURED SERVICE',
                        style: TextStyle(
                          color: Color(0xFF3F7F62),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF17232A),
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        height: 1.12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF65777F),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: Color(0xFF17232A),
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              labelText: 'Your rate per sq. ft.',
              labelStyle: const TextStyle(
                color: Color(0xFF6B7D83),
                fontSize: 12,
              ),
              prefixText: 'Rs. ',
              prefixStyle: const TextStyle(
                color: Color(0xFF3F7F62),
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
              suffixText: '/ sq. ft.',
              suffixStyle: const TextStyle(
                color: Color(0xFF6B7D83),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              filled: true,
              fillColor: const Color(0xFFF6FAF8),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFDCEBE2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Color(0xFF4F9672),
                  width: 1.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

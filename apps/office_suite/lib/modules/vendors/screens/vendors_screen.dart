import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:office_suite/models/vendor_model.dart';
import 'package:office_suite/services/vendors_service.dart';
import 'package:office_suite/services/storage_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kFabColor = Color(0xFF0F766E); // teal

// ─────────────────────────────────────────────────────────────────────────────
// Main screen
// ─────────────────────────────────────────────────────────────────────────────

class VendorsScreen extends StatefulWidget {
  const VendorsScreen({super.key});

  @override
  State<VendorsScreen> createState() => _VendorsScreenState();
}

class _VendorsScreenState extends State<VendorsScreen> {
  final _service = VendorsService();
  String _search = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: adaptivePagePadding(context),
              vertical: 16,
            ),
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _kFabColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.precision_manufacturing_outlined,
                          color: _kFabColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Fabricators',
                              style: AppText.h3),
                          Text('KYC management & project tracking',
                              style: AppText.bodySmall),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _showCreateDialog(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Fabricator'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _kFabColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Search + filter row
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search fabricators…',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppColors.border),
                          ),
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FilterBar(
                      selected: _filter,
                      onChanged: (v) => setState(() => _filter = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _service.getVendorsStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var fabs = (snap.data?.docs ?? [])
                    .map(FabricatorModel.fromFirestore)
                    .toList();

                if (_filter != 'All') {
                  fabs = fabs
                      .where((f) => f.kycStatus == _filter)
                      .toList();
                }
                if (_search.isNotEmpty) {
                  final q = _search.toLowerCase();
                  fabs = fabs
                      .where((f) =>
                          f.businessName.toLowerCase().contains(q) ||
                          (f.ownerName?.toLowerCase().contains(q) ?? false) ||
                          (f.phone?.contains(q) ?? false))
                      .toList();
                }

                if (fabs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.precision_manufacturing_outlined,
                            size: 56,
                            color: AppColors.textHint
                                .withValues(alpha: 0.5)),
                        const SizedBox(height: 12),
                        Text('No fabricators found',
                            style: AppText.body.copyWith(
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text('Tap "Add Fabricator" to register one.',
                            style: AppText.bodySmall),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: fabs.length,
                  itemBuilder: (context, i) => _FabricatorCard(
                    fabricator: fabs[i],
                    service: _service,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FabricatorFormDialog(service: _service),
    );
  }
}

// ─── Filter bar ───────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.selected, required this.onChanged});
  final String selected;
  final ValueChanged<String> onChanged;

  static const _options = ['All', 'Pending', 'Approved', 'Rejected'];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _options
            .map((o) => Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(o),
                    selected: selected == o,
                    onSelected: (_) => onChanged(o),
                    selectedColor: _kFabColor,
                    labelStyle: TextStyle(
                      color: selected == o
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    side: BorderSide(
                        color: selected == o
                            ? _kFabColor
                            : AppColors.border),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

// ─── Fabricator Card (list item) ─────────────────────────────────────────────

class _FabricatorCard extends StatelessWidget {
  const _FabricatorCard({
    required this.fabricator,
    required this.service,
  });
  final FabricatorModel fabricator;
  final VendorsService service;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HoverCard(
        padding: const EdgeInsets.all(16),
        onTap: () => _showProfile(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _kFabColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.precision_manufacturing_outlined,
                  color: _kFabColor, size: 24),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          fabricator.businessName,
                          style: AppText.body
                              .copyWith(fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _KycChip(status: fabricator.kycStatus),
                    ],
                  ),
                  if (fabricator.ownerName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Owner: ${fabricator.ownerName}',
                        style: AppText.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (fabricator.phone != null)
                        _MiniInfo(
                            icon: Icons.phone_outlined,
                            text: fabricator.phone!),
                      if (fabricator.businessAddress != null)
                        _MiniInfo(
                            icon: Icons.location_on_outlined,
                            text: fabricator.businessAddress!),
                      if (fabricator.agreedSharePercent != null)
                        _MiniInfo(
                            icon: Icons.percent,
                            text:
                                '${fabricator.agreedSharePercent!.toStringAsFixed(1)}% share'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // KYC quick-action buttons
            if (fabricator.kycStatus == FabricatorKycStatus.pending)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ActionBtn(
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    tooltip: 'Approve KYC',
                    onTap: () async {
                      await service.verifyVendor(fabricator.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('KYC Approved'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  _ActionBtn(
                    icon: Icons.cancel_outlined,
                    color: AppColors.error,
                    tooltip: 'Reject KYC',
                    onTap: () async {
                      await service.rejectVendor(fabricator.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('KYC Rejected'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _showProfile(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _FabricatorProfileDialog(
        fabricator: fabricator,
        service: service,
      ),
    );
  }
}

// ─── Fabricator Profile Dialog (tabs: Profile | Documents | Projects) ─────────

class _FabricatorProfileDialog extends StatefulWidget {
  const _FabricatorProfileDialog({
    required this.fabricator,
    required this.service,
  });
  final FabricatorModel fabricator;
  final VendorsService service;

  @override
  State<_FabricatorProfileDialog> createState() =>
      _FabricatorProfileDialogState();
}

class _FabricatorProfileDialogState
    extends State<_FabricatorProfileDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late FabricatorModel _fab;

  @override
  void initState() {
    super.initState();
    _fab = widget.fabricator;
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: isMobile
          ? const EdgeInsets.all(10)
          : const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 680),
        child: Column(
          children: [
            // Dialog header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
              decoration: const BoxDecoration(
                color: _kFabColor,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                          Icons.precision_manufacturing_outlined,
                          color: Colors.white,
                          size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _fab.businessName,
                          style: AppText.h3
                              .copyWith(color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _KycChip(
                          status: _fab.kycStatus,
                          light: true),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TabBar(
                    controller: _tab,
                    indicatorColor: Colors.white,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white60,
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: const [
                      Tab(text: 'Profile'),
                      Tab(text: 'Documents'),
                      Tab(text: 'Projects'),
                    ],
                  ),
                ],
              ),
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  // ── Profile tab ────────────────────────────────────────
                  _ProfileTab(
                    fabricator: _fab,
                    service: widget.service,
                    onUpdated: (f) => setState(() => _fab = f),
                  ),
                  // ── Documents tab ──────────────────────────────────────
                  _DocumentsTab(
                    fabricator: _fab,
                    service: widget.service,
                    onUpdated: (f) => setState(() => _fab = f),
                  ),
                  // ── Projects tab ───────────────────────────────────────
                  _ProjectsTab(
                    fabricator: _fab,
                    service: widget.service,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Profile Tab ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatefulWidget {
  const _ProfileTab({
    required this.fabricator,
    required this.service,
    required this.onUpdated,
  });
  final FabricatorModel fabricator;
  final VendorsService service;
  final ValueChanged<FabricatorModel> onUpdated;

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _editing = false;

  late final _bizName = TextEditingController(
      text: widget.fabricator.businessName);
  late final _owner = TextEditingController(
      text: widget.fabricator.ownerName ?? '');
  late final _phone = TextEditingController(
      text: widget.fabricator.phone ?? '');
  late final _email = TextEditingController(
      text: widget.fabricator.email ?? '');
  late final _whatsapp = TextEditingController(
      text: widget.fabricator.whatsapp ?? '');
  late final _address = TextEditingController(
      text: widget.fabricator.businessAddress ?? '');
  late final _share = TextEditingController(
      text: widget.fabricator.agreedSharePercent
              ?.toStringAsFixed(1) ??
          '');
  late final _notes = TextEditingController(
      text: widget.fabricator.notes ?? '');

  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _bizName, _owner, _phone, _email, _whatsapp, _address, _share, _notes
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.service.updateVendor(widget.fabricator.id, {
        'businessName':       _bizName.text.trim(),
        'ownerName':          _owner.text.trim().isEmpty
            ? null
            : _owner.text.trim(),
        'phone':              _phone.text.trim().isEmpty
            ? null
            : _phone.text.trim(),
        'email':              _email.text.trim().isEmpty
            ? null
            : _email.text.trim(),
        'whatsapp':           _whatsapp.text.trim().isEmpty
            ? null
            : _whatsapp.text.trim(),
        'businessAddress':    _address.text.trim().isEmpty
            ? null
            : _address.text.trim(),
        'agreedSharePercent': double.tryParse(_share.text.trim()),
        'notes':              _notes.text.trim().isEmpty
            ? null
            : _notes.text.trim(),
      });
      final updated = widget.fabricator.copyWith(
        businessName:       _bizName.text.trim(),
        ownerName:          _owner.text.trim().isEmpty ? null : _owner.text.trim(),
        phone:              _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        email:              _email.text.trim().isEmpty ? null : _email.text.trim(),
        whatsapp:           _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        businessAddress:    _address.text.trim().isEmpty ? null : _address.text.trim(),
        agreedSharePercent: double.tryParse(_share.text.trim()),
        notes:              _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      widget.onUpdated(updated);
      setState(() { _editing = false; _saving = false; });
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Business Details',
                  style: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _kFabColor)),
              if (!_editing)
                TextButton.icon(
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  label: const Text('Edit'),
                )
              else
                Row(
                  children: [
                    TextButton(
                        onPressed: () => setState(() => _editing = false),
                        child: const Text('Cancel')),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                          backgroundColor: _kFabColor),
                      child: _saving
                          ? const SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : const Text('Save'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_editing) ...[
            _EditField(
                label: 'Business Name',
                ctrl: _bizName,
                icon: Icons.business_outlined),
            _EditField(
                label: 'Owner / Contact Person',
                ctrl: _owner,
                icon: Icons.person_outline),
            _EditField(
                label: 'Business Address',
                ctrl: _address,
                icon: Icons.location_on_outlined,
                maxLines: 2),
            _EditField(
                label: 'Phone',
                ctrl: _phone,
                icon: Icons.phone_outlined,
                keyboard: TextInputType.phone),
            _EditField(
                label: 'Email',
                ctrl: _email,
                icon: Icons.email_outlined,
                keyboard: TextInputType.emailAddress),
            _EditField(
                label: 'WhatsApp',
                ctrl: _whatsapp,
                icon: Icons.chat_bubble_outline,
                keyboard: TextInputType.phone),
            _EditField(
                label: 'Agreed Share %',
                ctrl: _share,
                icon: Icons.percent,
                keyboard: TextInputType.number),
            _EditField(
                label: 'Notes',
                ctrl: _notes,
                icon: Icons.notes_outlined,
                maxLines: 3),
          ] else ...[
            _ProfileRow(
                icon: Icons.business_outlined,
                label: 'Business Name',
                value: widget.fabricator.businessName),
            if (widget.fabricator.ownerName != null)
              _ProfileRow(
                  icon: Icons.person_outline,
                  label: 'Owner',
                  value: widget.fabricator.ownerName!),
            if (widget.fabricator.businessAddress != null)
              _ProfileRow(
                  icon: Icons.location_on_outlined,
                  label: 'Address',
                  value: widget.fabricator.businessAddress!),
            if (widget.fabricator.phone != null)
              _ProfileRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: widget.fabricator.phone!),
            if (widget.fabricator.email != null)
              _ProfileRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: widget.fabricator.email!),
            if (widget.fabricator.whatsapp != null)
              _ProfileRow(
                  icon: Icons.chat_bubble_outline,
                  label: 'WhatsApp',
                  value: widget.fabricator.whatsapp!),
            if (widget.fabricator.agreedSharePercent != null)
              _ProfileRow(
                  icon: Icons.percent,
                  label: 'Agreed Share',
                  value:
                      '${widget.fabricator.agreedSharePercent!.toStringAsFixed(1)}%',
                  valueColor: _kFabColor),
            if (widget.fabricator.notes != null)
              _ProfileRow(
                  icon: Icons.notes_outlined,
                  label: 'Notes',
                  value: widget.fabricator.notes!),
            const Divider(height: 24),
            _ProfileRow(
                icon: Icons.verified_user_outlined,
                label: 'KYC Status',
                value: widget.fabricator.kycStatus,
                valueColor: _kycStatusColor(widget.fabricator.kycStatus)),
            if (widget.fabricator.verifiedAt != null)
              _ProfileRow(
                  icon: Icons.check_circle_outline,
                  label: 'Approved On',
                  value: DateFormat('dd MMM yyyy')
                      .format(widget.fabricator.verifiedAt!)),
            _ProfileRow(
                icon: Icons.calendar_today_outlined,
                label: 'Registered',
                value: DateFormat('dd MMM yyyy')
                    .format(widget.fabricator.createdAt)),
          ],
        ],
      ),
    );
  }
}

// ── Documents Tab ─────────────────────────────────────────────────────────────

class _DocumentsTab extends StatefulWidget {
  const _DocumentsTab({
    required this.fabricator,
    required this.service,
    required this.onUpdated,
  });
  final FabricatorModel fabricator;
  final VendorsService service;
  final ValueChanged<FabricatorModel> onUpdated;

  @override
  State<_DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<_DocumentsTab> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _uploading = true);
    try {
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) throw Exception('Could not read file');

      final url = await StorageService().uploadFile(
        path:
            'fabricators/${widget.fabricator.id}/docs/${DateTime.now().millisecondsSinceEpoch}_${file.name}',
        bytes: bytes,
        mimeType: _guessMime(file.name),
      );

      final newUrls = [...widget.fabricator.legalDocumentUrls, url];
      await widget.service
          .updateVendor(widget.fabricator.id, {'legalDocumentUrls': newUrls});
      final updated =
          widget.fabricator.copyWith(legalDocumentUrls: newUrls);
      widget.onUpdated(updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String _guessMime(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      _ => 'image/jpeg',
    };
  }

  @override
  Widget build(BuildContext context) {
    final docs = widget.fabricator.legalDocumentUrls;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Legal Registration Documents',
                  style: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _kFabColor)),
              OutlinedButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                icon: _uploading
                    ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2))
                    : const Icon(Icons.upload_file_outlined, size: 16),
                label: const Text('Upload'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kFabColor,
                  side: const BorderSide(color: _kFabColor),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (docs.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.border,
                    style: BorderStyle.solid),
              ),
              child: Column(
                children: [
                  Icon(Icons.folder_open_outlined,
                      size: 40,
                      color: AppColors.textHint.withValues(alpha: 0.6)),
                  const SizedBox(height: 8),
                  Text('No documents uploaded yet.',
                      style: AppText.bodySmall),
                ],
              ),
            )
          else
            ...docs.asMap().entries.map((e) => _DocTile(
                  index: e.key + 1,
                  url: e.value,
                )),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.index, required this.url});
  final int index;
  final String url;

  bool get _isPdf => url.toLowerCase().contains('.pdf');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              _isPdf
                  ? Icons.picture_as_pdf_outlined
                  : Icons.image_outlined,
              color: _isPdf ? AppColors.error : _kFabColor,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Document $index',
                style: AppText.body
                    .copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.open_in_new_outlined,
                  size: 16),
              color: _kFabColor,
              tooltip: 'Open',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}

// ── Projects Tab ──────────────────────────────────────────────────────────────

class _ProjectsTab extends StatefulWidget {
  const _ProjectsTab({
    required this.fabricator,
    required this.service,
  });
  final FabricatorModel fabricator;
  final VendorsService service;

  @override
  State<_ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends State<_ProjectsTab> {
  String _statusFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final fmtNum = NumberFormat('#,##0', 'en_US');

    return Column(
      children: [
        // Summary stats + add button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: widget.service
                      .getProjectsStream(widget.fabricator.id),
                  builder: (context, snap) {
                    final projects = (snap.data?.docs ?? [])
                        .map(FabricatorProjectModel.fromFirestore)
                        .toList();
                    final total = projects.fold<double>(
                        0, (a, p) => a + p.amount);
                    final byStatus = {
                      for (final s in FabricatorProjectStatus.all)
                        s: projects
                            .where((p) => p.status == s)
                            .length
                    };
                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ...FabricatorProjectStatus.all.map((s) =>
                            _MiniStatChip(
                              label: s,
                              count: byStatus[s] ?? 0,
                              color: _projColor(s),
                            )),
                        _MiniStatChip(
                          label: 'Total',
                          count: 0,
                          extra:
                              'PKR ${fmtNum.format(total)}',
                          color: _kFabColor,
                        ),
                      ],
                    );
                  },
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddProject(context),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                style: FilledButton.styleFrom(
                  backgroundColor: _kFabColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Status filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: ['All', ...FabricatorProjectStatus.all]
                .map((s) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _statusFilter == s,
                        onSelected: (_) =>
                            setState(() => _statusFilter = s),
                        selectedColor: _projColor(s),
                        labelStyle: TextStyle(
                          color: _statusFilter == s
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        side: BorderSide(
                            color: _statusFilter == s
                                ? _projColor(s)
                                : AppColors.border),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        // Project list
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: widget.service
                .getProjectsStream(widget.fabricator.id),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator());
              }
              var projects = (snap.data?.docs ?? [])
                  .map(FabricatorProjectModel.fromFirestore)
                  .toList();

              if (_statusFilter != 'All') {
                projects = projects
                    .where((p) => p.status == _statusFilter)
                    .toList();
              }

              if (projects.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.work_outline,
                          size: 48,
                          color: AppColors.textHint
                              .withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      Text('No projects found',
                          style: AppText.bodySmall),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 4),
                itemCount: projects.length,
                itemBuilder: (context, i) => _ProjectTile(
                  project: projects[i],
                  fabricatorId: widget.fabricator.id,
                  service: widget.service,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showAddProject(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddProjectDialog(
        fabricatorId: widget.fabricator.id,
        service: widget.service,
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({
    required this.project,
    required this.fabricatorId,
    required this.service,
  });
  final FabricatorProjectModel project;
  final String fabricatorId;
  final VendorsService service;

  @override
  Widget build(BuildContext context) {
    final fmtNum = NumberFormat('#,##0', 'en_US');
    final fmtDate = DateFormat('dd MMM yyyy');
    final color = _projColor(project.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.work_outline, size: 16, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.projectTitle,
                    style: AppText.body
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (project.clientName != null)
                    Text(project.clientName!,
                        style: AppText.bodySmall),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _StatusPill(
                          label: project.status, color: color),
                      const SizedBox(width: 8),
                      Text(
                        'PKR ${fmtNum.format(project.amount)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _kFabColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        fmtDate.format(project.createdAt),
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert,
                  size: 18, color: AppColors.textSecondary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              itemBuilder: (_) => FabricatorProjectStatus.all
                  .where((s) => s != project.status)
                  .map((s) => PopupMenuItem(
                        value: s,
                        child: Row(
                          children: [
                            CircleAvatar(
                                radius: 5,
                                backgroundColor: _projColor(s)),
                            const SizedBox(width: 8),
                            Text('→ $s'),
                          ],
                        ),
                      ))
                  .toList(),
              onSelected: (s) async {
                await service.updateProject(
                    fabricatorId, project.id, {'status': s});
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Add Project Dialog ────────────────────────────────────────────────────────

class _AddProjectDialog extends StatefulWidget {
  const _AddProjectDialog({
    required this.fabricatorId,
    required this.service,
  });
  final String fabricatorId;
  final VendorsService service;

  @override
  State<_AddProjectDialog> createState() => _AddProjectDialogState();
}

class _AddProjectDialogState extends State<_AddProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _client = TextEditingController();
  final _amount = TextEditingController();
  final _bidId = TextEditingController();
  String _status = FabricatorProjectStatus.pending;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _client.dispose();
    _amount.dispose();
    _bidId.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final proj = FabricatorProjectModel(
        id: '',
        fabricatorId: widget.fabricatorId,
        projectTitle: _title.text.trim(),
        clientName: _client.text.trim().isEmpty
            ? null
            : _client.text.trim(),
        status: _status,
        amount: double.tryParse(_amount.text.trim()) ?? 0,
        bidId: _bidId.text.trim().isEmpty ? null : _bidId.text.trim(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await widget.service.addProject(widget.fabricatorId, proj);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 100, vertical: 60),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              decoration: const BoxDecoration(
                color: _kFabColor,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.work_outline,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Add Project',
                        style: AppText.h3
                            .copyWith(color: Colors.white)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _EditField(
                        label: 'Project Title',
                        ctrl: _title,
                        icon: Icons.work_outline,
                        required: true),
                    const SizedBox(height: 12),
                    _EditField(
                        label: 'Client Name',
                        ctrl: _client,
                        icon: Icons.person_outline),
                    const SizedBox(height: 12),
                    _EditField(
                        label: 'Project Amount (PKR)',
                        ctrl: _amount,
                        icon: Icons.payments_outlined,
                        keyboard: TextInputType.number,
                        required: true),
                    const SizedBox(height: 12),
                    _EditField(
                        label: 'Bid ID (optional)',
                        ctrl: _bidId,
                        icon: Icons.gavel_outlined),
                    const SizedBox(height: 12),
                    // Status
                    _FLabel(label: 'Status'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                              color: AppColors.border),
                        ),
                      ),
                      items: FabricatorProjectStatus.all
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _status = v);
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: _kFabColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : const Text('Add Project'),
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

// ─── Create Fabricator Dialog ─────────────────────────────────────────────────

class _FabricatorFormDialog extends StatefulWidget {
  const _FabricatorFormDialog({required this.service});
  final VendorsService service;

  @override
  State<_FabricatorFormDialog> createState() => _FabricatorFormDialogState();
}

class _FabricatorFormDialogState extends State<_FabricatorFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _bizName = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  final _share = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _bizName, _owner, _phone, _email, _whatsapp, _address, _share, _notes
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final fab = FabricatorModel(
        id: '',
        businessName: _bizName.text.trim(),
        ownerName:
            _owner.text.trim().isEmpty ? null : _owner.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        whatsapp: _whatsapp.text.trim().isEmpty
            ? null
            : _whatsapp.text.trim(),
        businessAddress: _address.text.trim().isEmpty
            ? null
            : _address.text.trim(),
        agreedSharePercent:
            double.tryParse(_share.text.trim()),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        kycStatus: FabricatorKycStatus.pending,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await widget.service.createVendor(fab);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fabricator profile created'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: isMobile
          ? const EdgeInsets.all(12)
          : const EdgeInsets.symmetric(horizontal: 120, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: const BoxDecoration(
                color: _kFabColor,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.precision_manufacturing_outlined,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Register Fabricator',
                        style: AppText.h3
                            .copyWith(color: Colors.white)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _FLabel(label: 'Business Name *'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _bizName,
                        decoration: _inputDec(
                            'e.g. Al-Rehman Fabricators',
                            Icons.business_outlined),
                        validator: (v) =>
                            v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                      ),
                      const SizedBox(height: 14),
                      _EditField(
                          label: 'Owner / Contact Person',
                          ctrl: _owner,
                          icon: Icons.person_outline),
                      const SizedBox(height: 14),
                      _EditField(
                          label: 'Business Address',
                          ctrl: _address,
                          icon: Icons.location_on_outlined,
                          maxLines: 2),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _EditField(
                                label: 'Phone',
                                ctrl: _phone,
                                icon: Icons.phone_outlined,
                                keyboard: TextInputType.phone),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EditField(
                                label: 'WhatsApp',
                                ctrl: _whatsapp,
                                icon: Icons.chat_bubble_outline,
                                keyboard: TextInputType.phone),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _EditField(
                                label: 'Email',
                                ctrl: _email,
                                icon: Icons.email_outlined,
                                keyboard:
                                    TextInputType.emailAddress),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EditField(
                                label: 'Agreed Share %',
                                ctrl: _share,
                                icon: Icons.percent,
                                keyboard: TextInputType.number),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _EditField(
                          label: 'Notes',
                          ctrl: _notes,
                          icon: Icons.notes_outlined,
                          maxLines: 2),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: _kFabColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                        ),
                        child: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white))
                            : const Text('Create Profile',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Small reusable widgets ───────────────────────────────────────────────────

class _FLabel extends StatelessWidget {
  const _FLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Text(label,
      style: AppText.bodySmall.copyWith(
          color: AppColors.textSecondary, fontWeight: FontWeight.w600));
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.ctrl,
    required this.icon,
    this.keyboard,
    this.maxLines = 1,
    this.required = false,
  });
  final String label;
  final TextEditingController ctrl;
  final IconData icon;
  final TextInputType? keyboard;
  final int maxLines;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FLabel(label: label),
        const SizedBox(height: 5),
        TextFormField(
          controller: ctrl,
          maxLines: maxLines,
          keyboardType: keyboard,
          validator: required
              ? (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null
              : null,
          decoration: _inputDec('', icon),
        ),
      ],
    );
  }
}

InputDecoration _inputDec(String hint, IconData icon) => InputDecoration(
      hintText: hint,
      prefixIcon:
          Icon(icon, size: 18, color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.background,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _kFabColor, width: 1.5),
      ),
    );

class _KycChip extends StatelessWidget {
  const _KycChip({required this.status, this.light = false});
  final String status;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final c = _kycStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: light
            ? Colors.white.withValues(alpha: 0.2)
            : c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: light ? Colors.white : c,
        ),
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text,
            style: AppText.bodySmall,
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _kFabColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: _kFabColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppText.bodySmall
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 1),
                Text(value,
                    style: AppText.body.copyWith(
                        fontWeight: FontWeight.w500,
                        color: valueColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({
    required this.label,
    required this.count,
    required this.color,
    this.extra,
  });
  final String label;
  final int count;
  final Color color;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        extra ?? '$count $label',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color)),
    );
  }
}

// ─── Colour helpers ───────────────────────────────────────────────────────────

Color _kycStatusColor(String s) => switch (s) {
      FabricatorKycStatus.approved => AppColors.success,
      FabricatorKycStatus.rejected => AppColors.error,
      _ => AppColors.warning,
    };

Color _projColor(String s) => switch (s) {
      FabricatorProjectStatus.active    => AppColors.info,
      FabricatorProjectStatus.completed => AppColors.success,
      FabricatorProjectStatus.rejected  => AppColors.error,
      _                                 => AppColors.warning,
    };

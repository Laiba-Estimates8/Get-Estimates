import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:intl/intl.dart';
import 'package:office_suite/models/lead_model.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/features/estimation_inquiry/presentation/inquiry_panel.dart';

final _dateFmt = DateFormat('dd/MM/yyyy');

class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key, this.role, this.filterByAssigned = false});

  final String? role;
  final bool filterByAssigned;

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen>
    with TickerProviderStateMixin {
  final LeadsService _service = LeadsService();
  final AuthService _auth = AuthService();

  late TabController _tabCtrl;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  final _searchCtrl = TextEditingController();
  String _search = '';

  static const _tabs = ['All', ...LeadStatus.all];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase()),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _canCreate() {
    final r = _roleKey(widget.role);
    return hasFullOfficeSuiteAccess(r) ||
        r == 'admin' ||
        r == 'operationsmanager' ||
        _isMagRole(r);
  }

  bool _canUpdateLeadStatus() {
    final r = _roleKey(widget.role);
    return r == 'salesmanager' || _isMagRole(r);
  }

  String _roleKey(String? role) {
    return (role ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _isMagRole(String roleKey) {
    return roleKey == 'mag' || roleKey == 'magmanager';
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.filterByAssigned ? _auth.currentUser?.uid : null;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          _LeadsHero(
            entrance: _entranceController,
            ambient: _ambientController,
            canCreate: _canCreate(),
            onCreate: () => _openCreateSheet(context),
            onImport: _canCreate() ? _importExcel : null,
          ),
          _LeadsHeader(
            canCreate: false,
            onCreate: () => _openCreateSheet(context),
            onImportExcel: null,
            searchCtrl: _searchCtrl,
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadow.card,
            ),
            child: TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF155A46), AppColors.primary],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              labelStyle: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
              tabs: _tabs.map((t) => Tab(text: t, height: 40)).toList(),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: _tabs.map((tab) {
                final statusFilter = tab == 'All' ? null : tab;
                return _LeadsList(
                  stream: _service.getLeadsStream(assignedTo: uid),
                  statusFilter: statusFilter,
                  search: _search,
                  role: widget.role,
                  onTap: (lead) => _openDetailSheet(context, lead),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _openCreateSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: _CreateLeadSheet(
            service: _service,
            createdBy: _auth.currentUser?.uid,
          ),
        ),
      ),
    );
  }

  void _openDetailSheet(BuildContext context, LeadModel lead) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: _LeadDetailSheet(
            lead: lead,
            service: _service,
            canEdit: _canUpdateLeadStatus(),
          ),
        ),
      ),
    );
  }

  // ── Excel Import ────────────────────────────────────────────────────────────

  Future<void> _importExcel() async {
    // Capture context-dependent objects before any async gap.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final bytes = result.files.first.bytes;
    if (bytes == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not read file bytes')),
      );
      return;
    }

    late final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Invalid Excel file: $e'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final sheet = excel.tables.values.first;
    if (sheet.rows.length < 2) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Excel file has no data rows')),
      );
      return;
    }

    // Parse header row to map column indices
    final headerRow = sheet.rows.first;
    final headers = headerRow
        .map((c) => (c?.value?.toString() ?? '').trim().toLowerCase())
        .toList();

    int col(List<String> names) =>
        headers.indexWhere((h) => names.any((n) => h.contains(n)));

    final iPlot = col(['plot']);
    final iBlock = col(['block']);
    final iSector = col(['sector']);
    final iArea = col(['area']);
    final iScheme = col(['scheme']);
    final iDate = col(['apply', 'date']);
    final iSource = col(['source', 'lead source', 'load source']);
    final iName = col(['name', 'customer']);
    final iPhone = col(['phone', 'mobile', 'contact']);

    if (iName == -1 && iPhone == -1) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not find Name or Phone column in Excel header row',
          ),
        ),
      );
      return;
    }

    // Show confirmation dialog
    final rowCount = sheet.rows.length - 1;
    if (!mounted) return;
    // ignore: use_build_context_synchronously
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Leads'),
        content: Text(
          'Found $rowCount rows in the Excel file.\nImport all as new leads?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (proceed != true) return;

    // Process rows
    if (!mounted) return;
    // ignore: use_build_context_synchronously
    _showImportProgress(context, rowCount);

    int imported = 0, failed = 0;
    final uid = _auth.currentUser?.uid;

    for (int r = 1; r < sheet.rows.length; r++) {
      final row = sheet.rows[r];
      String cell(int idx) => idx >= 0 && idx < row.length
          ? (row[idx]?.value?.toString() ?? '').trim()
          : '';

      final name = cell(iName);
      final phone = cell(iPhone);
      if (name.isEmpty && phone.isEmpty) continue;

      DateTime? applyDate;
      final dateStr = cell(iDate);
      final sourceRaw = cell(iSource);
      final leadSource = LeadSource.all.firstWhere(
        (s) => s.toLowerCase() == sourceRaw.toLowerCase(),
        orElse: () => LeadSource.referral,
      );
      if (dateStr.isNotEmpty) {
        try {
          applyDate = _dateFmt.parse(dateStr);
        } catch (_) {
          try {
            applyDate = DateTime.parse(dateStr);
          } catch (_) {}
        }
      }

      final plotNo = cell(iPlot);
      final block = cell(iBlock);
      final sector = cell(iSector);
      final area = cell(iArea);
      final scheme = cell(iScheme);

      final addressParts = <String>[];
      if (plotNo.isNotEmpty) addressParts.add('Plot $plotNo');
      if (block.isNotEmpty) addressParts.add('Block $block');
      if (sector.isNotEmpty) addressParts.add('Sector $sector');
      if (area.isNotEmpty) addressParts.add(area);
      if (scheme.isNotEmpty) addressParts.add(scheme);

      try {
        await _service.createLead(
          LeadModel(
            id: '',
            customerName: name,
            phone: phone,
            address: addressParts.join(', '),
            status: LeadStatus.newLead,
            createdBy: uid,
            createdAt: DateTime.now(),
            plotNo: plotNo.isNotEmpty ? plotNo : null,
            block: block.isNotEmpty ? block : null,
            sector: sector.isNotEmpty ? sector : null,
            area: area.isNotEmpty ? area : null,
            schemeName: scheme.isNotEmpty ? scheme : null,
            applyDate: applyDate,
            leadSource: leadSource,
          ),
        );
        imported++;
      } catch (_) {
        failed++;
      }
    }

    if (mounted) {
      navigator.pop(); // close progress dialog
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Import complete: $imported leads imported${failed > 0 ? ', $failed failed' : ''}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showImportProgress(BuildContext context, int total) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Text('Importing $total leads…'),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _LeadsHero extends StatelessWidget {
  const _LeadsHero({
    required this.entrance,
    required this.ambient,
    required this.canCreate,
    required this.onCreate,
    required this.onImport,
  });

  final AnimationController entrance;
  final AnimationController ambient;
  final bool canCreate;
  final VoidCallback onCreate;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final reveal = CurvedAnimation(
      parent: entrance,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: reveal,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.08),
          end: Offset.zero,
        ).animate(reveal),
        child: Container(
          height: 132,
          margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0C4638), Color(0xFF26775D)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33155A46),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: ambient,
                builder: (context, child) => Positioned(
                  right: 20 + (ambient.value * 42),
                  top: -78 + (ambient.value * 14),
                  child: Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: const Icon(
                        Icons.hub_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lead Pipeline',
                            style: AppText.h1.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Capture, qualify and move every opportunity forward',
                            style: AppText.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'LIVE SALES WORKSPACE',
                              style: AppText.label.copyWith(
                                color: const Color(0xFFD9F7E9),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canCreate) ...[
                      OutlinedButton.icon(
                        onPressed: onImport,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.40),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Import Excel'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: onCreate,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF155A46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: const Text('New Lead'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeadsHeader extends StatelessWidget {
  const _LeadsHeader({
    required this.canCreate,
    required this.onCreate,
    required this.searchCtrl,
    this.onImportExcel,
  });

  final bool canCreate;
  final VoidCallback onCreate;
  final VoidCallback? onImportExcel;
  final TextEditingController searchCtrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 780;
          final searchField = TextField(
            controller: searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search by name, phone, plot, scheme…',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: searchCtrl.clear,
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          );
          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: 'Import from Excel',
                child: OutlinedButton.icon(
                  onPressed: onImportExcel,
                  icon: const Icon(Icons.upload_file, size: 16),
                  label: const Text('Import Excel'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New Lead'),
              ),
            ],
          );
          if (!canCreate) return searchField;
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 8),
                Tooltip(
                  message: 'Import from Excel',
                  child: OutlinedButton.icon(
                    onPressed: onImportExcel,
                    icon: const Icon(Icons.upload_file, size: 16),
                    label: const Text('Import Excel'),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New Lead'),
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: searchField),
              const SizedBox(width: 8),
              actions,
            ],
          );
        },
      ),
    );
  }
}

// ── Leads list ────────────────────────────────────────────────────────────────

class _LeadsList extends StatelessWidget {
  const _LeadsList({
    required this.stream,
    required this.statusFilter,
    required this.search,
    required this.role,
    required this.onTap,
  });

  final Stream<QuerySnapshot> stream;
  final String? statusFilter;
  final String search;
  final String? role;
  final void Function(LeadModel) onTap;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }

        var leads = (snap.data?.docs ?? [])
            .map(LeadModel.fromFirestore)
            .toList();

        if (statusFilter != null) {
          leads = leads.where((l) => l.status == statusFilter).toList();
        }

        if (search.isNotEmpty) {
          leads = leads
              .where(
                (l) =>
                    l.customerName.toLowerCase().contains(search) ||
                    l.phone.toLowerCase().contains(search) ||
                    l.address.toLowerCase().contains(search) ||
                    (l.plotNo ?? '').toLowerCase().contains(search) ||
                    (l.schemeName ?? '').toLowerCase().contains(search) ||
                    (l.block ?? '').toLowerCase().contains(search) ||
                    (l.sector ?? '').toLowerCase().contains(search) ||
                    (l.area ?? '').toLowerCase().contains(search),
              )
              .toList();
        }

        if (leads.isEmpty) {
          return _EmptyState(
            statusFilter: statusFilter,
            hasSearch: search.isNotEmpty,
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(adaptivePagePadding(context)),
          itemCount: leads.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LeadCard(lead: leads[i], onTap: () => onTap(leads[i])),
          ),
        );
      },
    );
  }
}

// ── Lead card ─────────────────────────────────────────────────────────────────

class _LeadCard extends StatelessWidget {
  const _LeadCard({required this.lead, required this.onTap});
  final LeadModel lead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(lead.status);

    return HoverCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.person_outline, color: statusColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        lead.customerName.isEmpty
                            ? 'Unnamed Lead'
                            : lead.customerName,
                        style: AppText.h3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppStatusBadge(label: lead.status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 6),
                if (lead.phone.isNotEmpty)
                  _InfoRow(icon: Icons.phone_outlined, text: lead.phone),

                // Structured address info
                if (lead.plotNo != null && lead.plotNo!.isNotEmpty)
                  _InfoRow(
                    icon: Icons.grid_view_outlined,
                    text:
                        'Plot ${lead.plotNo}${lead.block != null && lead.block!.isNotEmpty ? ', Block ${lead.block}' : ''}${lead.sector != null && lead.sector!.isNotEmpty ? ', Sector ${lead.sector}' : ''}',
                  ),
                if (lead.area != null && lead.area!.isNotEmpty)
                  _InfoRow(
                    icon: Icons.location_city_outlined,
                    text: lead.area!,
                  ),
                if (lead.schemeName != null && lead.schemeName!.isNotEmpty)
                  _InfoRow(icon: Icons.map_outlined, text: lead.schemeName!),
                if (lead.applyDate != null)
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    text: 'Applied: ${_dateFmt.format(lead.applyDate!)}',
                  ),
                if (lead.leadSource != null && lead.leadSource!.isNotEmpty)
                  _InfoRow(
                    icon: Icons.hub_outlined,
                    text: 'Source: ${lead.leadSource!}',
                  ),

                // Fallback: show plain address if no structured fields
                if ((lead.plotNo == null || lead.plotNo!.isEmpty) &&
                    lead.address.isNotEmpty)
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: lead.address,
                  ),

                Row(
                  children: [
                    if (lead.assignedTo != null) ...[
                      Icon(
                        Icons.assignment_ind_outlined,
                        size: 12,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Assigned: ${lead.assignedTo}',
                          style: AppText.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else
                      Text('Unassigned', style: AppText.label),
                    if (lead.hasLocation) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.gps_fixed, size: 11, color: AppColors.success),
                      const SizedBox(width: 3),
                      Text(
                        'GPS',
                        style: AppText.label.copyWith(color: AppColors.success),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint, size: 18),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.textHint),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              style: AppText.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.statusFilter, required this.hasSearch});
  final String? statusFilter;
  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final title = hasSearch
        ? 'No leads match your search'
        : statusFilter != null
        ? 'No “$statusFilter” leads'
        : 'Your pipeline is ready';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 26 * (1 - value)),
          child: child,
        ),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.all(28),
          padding: const EdgeInsets.symmetric(horizontal: 42, vertical: 36),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFD2E7DC)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x16155A46),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF155A46), AppColors.primary],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x334A8B6D),
                      blurRadius: 22,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_search_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 22),
              Text(title, style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                hasSearch
                    ? 'Try another customer name, phone number, plot, or scheme.'
                    : statusFilter != null
                    ? 'New leads entering this stage will appear here automatically.'
                    : 'Create a lead manually or import your Excel pipeline to begin.',
                style: AppText.bodySmall.copyWith(height: 1.55),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 8,
                children: const [
                  _LeadTrustItem(icon: Icons.bolt_rounded, label: 'Real-time'),
                  _LeadTrustItem(
                    icon: Icons.filter_alt_rounded,
                    label: 'Stage focused',
                  ),
                  _LeadTrustItem(
                    icon: Icons.insights_rounded,
                    label: 'Sales ready',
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

class _LeadTrustItem extends StatelessWidget {
  const _LeadTrustItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(label, style: AppText.label),
      ],
    );
  }
}

// ── Create lead sheet ─────────────────────────────────────────────────────────

class _CreateLeadSheet extends StatefulWidget {
  const _CreateLeadSheet({required this.service, this.createdBy});
  final LeadsService service;
  final String? createdBy;

  @override
  State<_CreateLeadSheet> createState() => _CreateLeadSheetState();
}

class _CreateLeadSheetState extends State<_CreateLeadSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _plotCtrl = TextEditingController();
  final _blockCtrl = TextEditingController();
  final _sectorCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _schemeCtrl = TextEditingController();
  DateTime? _applyDate;
  String _leadSource = LeadSource.socialMedia;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _plotCtrl.dispose();
    _blockCtrl.dispose();
    _sectorCtrl.dispose();
    _areaCtrl.dispose();
    _schemeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _applyDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _applyDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final addressParts = <String>[];
    if (_plotCtrl.text.trim().isNotEmpty) {
      addressParts.add('Plot ${_plotCtrl.text.trim()}');
    }
    if (_blockCtrl.text.trim().isNotEmpty) {
      addressParts.add('Block ${_blockCtrl.text.trim()}');
    }
    if (_sectorCtrl.text.trim().isNotEmpty) {
      addressParts.add('Sector ${_sectorCtrl.text.trim()}');
    }
    if (_areaCtrl.text.trim().isNotEmpty) {
      addressParts.add(_areaCtrl.text.trim());
    }
    if (_schemeCtrl.text.trim().isNotEmpty) {
      addressParts.add(_schemeCtrl.text.trim());
    }

    try {
      await widget.service.createLead(
        LeadModel(
          id: '',
          customerName: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: addressParts.join(', '),
          status: LeadStatus.newLead,
          createdBy: widget.createdBy,
          createdAt: DateTime.now(),
          plotNo: _plotCtrl.text.trim().isNotEmpty
              ? _plotCtrl.text.trim()
              : null,
          block: _blockCtrl.text.trim().isNotEmpty
              ? _blockCtrl.text.trim()
              : null,
          sector: _sectorCtrl.text.trim().isNotEmpty
              ? _sectorCtrl.text.trim()
              : null,
          area: _areaCtrl.text.trim().isNotEmpty ? _areaCtrl.text.trim() : null,
          schemeName: _schemeCtrl.text.trim().isNotEmpty
              ? _schemeCtrl.text.trim()
              : null,
          applyDate: _applyDate,
          leadSource: _leadSource,
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Lead created successfully'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheet(
      title: 'Create New Lead',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetField(
              controller: _nameCtrl,
              label: 'NAME',
              hint: 'Customer / Applicant name',
              icon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            _SheetField(
              controller: _phoneCtrl,
              label: 'PHONE',
              hint: '+92 3XX XXX XXXX',
              icon: Icons.phone_outlined,
              keyboard: TextInputType.phone,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 14),

            // Plot / Block / Sector row
            Row(
              children: [
                Expanded(
                  child: _SheetField(
                    controller: _plotCtrl,
                    label: 'PLOT NO',
                    hint: 'e.g. 123-A',
                    icon: Icons.grid_view_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetField(
                    controller: _blockCtrl,
                    label: 'BLOCK',
                    hint: 'e.g. D',
                    icon: Icons.view_module_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetField(
                    controller: _sectorCtrl,
                    label: 'SECTOR',
                    hint: 'e.g. C-1',
                    icon: Icons.widgets_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SheetField(
              controller: _areaCtrl,
              label: 'AREA',
              hint: 'e.g. DHA Phase 6, Lahore',
              icon: Icons.location_city_outlined,
            ),
            const SizedBox(height: 14),
            _SheetField(
              controller: _schemeCtrl,
              label: 'SCHEME NAME',
              hint: 'e.g. Bahria Town, LDA City',
              icon: Icons.map_outlined,
            ),
            const SizedBox(height: 14),

            // Apply Date picker
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('APPLY DATE', style: AppText.label),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _applyDate != null
                              ? _dateFmt.format(_applyDate!)
                              : 'Select date',
                          style: _applyDate != null
                              ? AppText.body
                              : AppText.bodySmall.copyWith(
                                  color: AppColors.textHint,
                                ),
                        ),
                        const Spacer(),
                        if (_applyDate != null)
                          GestureDetector(
                            onTap: () => setState(() => _applyDate = null),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: AppColors.textHint,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Lead Source selector
            Text('LOAD SOURCE', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: LeadSource.all.map((source) {
                final selected = source == _leadSource;
                return GestureDetector(
                  onTap: () => setState(() => _leadSource = source),
                  child: AnimatedContainer(
                    duration: AppDuration.fast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      source,
                      style: AppText.bodySmall.copyWith(
                        color: selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Lead Status is auto-set to "${LeadStatus.newLead}" at upload.',
                      style: AppText.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Create Lead'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Lead detail sheet ─────────────────────────────────────────────────────────

class _LeadDetailSheet extends StatefulWidget {
  const _LeadDetailSheet({
    required this.lead,
    required this.service,
    required this.canEdit,
  });
  final LeadModel lead;
  final LeadsService service;
  final bool canEdit;

  @override
  State<_LeadDetailSheet> createState() => _LeadDetailSheetState();
}

class _LeadDetailSheetState extends State<_LeadDetailSheet> {
  late String _status;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _status = widget.lead.status;
  }

  Future<void> _changeStatus(String s) async {
    setState(() => _updating = true);
    await widget.service.updateStatus(widget.lead.id, s);
    setState(() {
      _status = s;
      _updating = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to $s'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _openEditLeadDialog() async {
    final lead = widget.lead;
    final nameCtrl = TextEditingController(text: lead.customerName);
    final phoneCtrl = TextEditingController(text: lead.phone);
    final plotCtrl = TextEditingController(text: lead.plotNo ?? '');
    final blockCtrl = TextEditingController(text: lead.block ?? '');
    final sectorCtrl = TextEditingController(text: lead.sector ?? '');
    final areaCtrl = TextEditingController(text: lead.area ?? '');
    final schemeCtrl = TextEditingController(text: lead.schemeName ?? '');
    final addressCtrl = TextEditingController(text: lead.address);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Lead'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: plotCtrl,
                        decoration: const InputDecoration(labelText: 'Plot No'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: blockCtrl,
                        decoration: const InputDecoration(labelText: 'Block'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: sectorCtrl,
                        decoration: const InputDecoration(labelText: 'Sector'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: areaCtrl,
                  decoration: const InputDecoration(labelText: 'Area'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: schemeCtrl,
                  decoration: const InputDecoration(labelText: 'Scheme Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await widget.service.updateLead(lead.id, {
                'customerName': nameCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'plotNo': plotCtrl.text.trim().isEmpty
                    ? null
                    : plotCtrl.text.trim(),
                'block': blockCtrl.text.trim().isEmpty
                    ? null
                    : blockCtrl.text.trim(),
                'sector': sectorCtrl.text.trim().isEmpty
                    ? null
                    : sectorCtrl.text.trim(),
                'area': areaCtrl.text.trim().isEmpty
                    ? null
                    : areaCtrl.text.trim(),
                'schemeName': schemeCtrl.text.trim().isEmpty
                    ? null
                    : schemeCtrl.text.trim(),
                'address': addressCtrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    plotCtrl.dispose();
    blockCtrl.dispose();
    sectorCtrl.dispose();
    areaCtrl.dispose();
    schemeCtrl.dispose();
    addressCtrl.dispose();

    if (saved == true && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lead updated successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.lead;
    final statusColor = _statusColor(_status);

    return _BottomSheet(
      title: lead.customerName.isEmpty ? 'Lead Details' : lead.customerName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppStatusBadge(label: _status, color: statusColor),
              const Spacer(),
              if (widget.canEdit)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _openEditLeadDialog,
                      icon: const Icon(Icons.edit_note, size: 14),
                      label: const Text('Edit Lead'),
                    ),
                    const SizedBox(width: 8),
                    _updating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : PopupMenuButton<String>(
                            tooltip: 'Change status',
                            itemBuilder: (_) => LeadStatus.all
                                .map(
                                  (s) => PopupMenuItem(
                                    value: s,
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 5,
                                          backgroundColor: _statusColor(s),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(s),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                            onSelected: _changeStatus,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.track_changes_outlined,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Update Status',
                                    style: AppText.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 20),
          _DetailRow(
            label: 'Phone',
            value: lead.phone,
            icon: Icons.phone_outlined,
            canCopy: true,
          ),
          if (lead.plotNo != null && lead.plotNo!.isNotEmpty)
            _DetailRow(
              label: 'Plot No',
              value: lead.plotNo!,
              icon: Icons.grid_view_outlined,
            ),
          if (lead.block != null && lead.block!.isNotEmpty)
            _DetailRow(
              label: 'Block',
              value: lead.block!,
              icon: Icons.view_module_outlined,
            ),
          if (lead.sector != null && lead.sector!.isNotEmpty)
            _DetailRow(
              label: 'Sector',
              value: lead.sector!,
              icon: Icons.widgets_outlined,
            ),
          if (lead.area != null && lead.area!.isNotEmpty)
            _DetailRow(
              label: 'Area',
              value: lead.area!,
              icon: Icons.location_city_outlined,
            ),
          if (lead.schemeName != null && lead.schemeName!.isNotEmpty)
            _DetailRow(
              label: 'Scheme Name',
              value: lead.schemeName!,
              icon: Icons.map_outlined,
            ),
          if (lead.applyDate != null)
            _DetailRow(
              label: 'Apply Date',
              value: _dateFmt.format(lead.applyDate!),
              icon: Icons.calendar_today_outlined,
            ),
          if (lead.leadSource != null && lead.leadSource!.isNotEmpty)
            _DetailRow(
              label: 'Lead Source',
              value: lead.leadSource!,
              icon: Icons.hub_outlined,
            ),
          if (lead.address.isNotEmpty)
            _DetailRow(
              label: 'Address',
              value: lead.address,
              icon: Icons.location_on_outlined,
            ),
          if (RegExp(r'^GE-[A-F0-9]{16}$').hasMatch(lead.id))
            InquiryPanel(leadId: lead.id, canEdit: widget.canEdit),
          _DetailRow(
            label: 'Assigned To',
            value: lead.assignedTo ?? 'Unassigned',
            icon: Icons.assignment_ind_outlined,
          ),
          _DetailRow(
            label: 'Created By',
            value: lead.createdBy ?? '-',
            icon: Icons.person_outline,
          ),
          _DetailRow(
            label: 'Created At',
            value: _formatDate(lead.createdAt),
            icon: Icons.access_time_outlined,
          ),
          if (lead.hasLocation)
            _DetailRow(
              label: 'GPS Location',
              value:
                  '${lead.latitude!.toStringAsFixed(6)}, ${lead.longitude!.toStringAsFixed(6)}',
              icon: Icons.gps_fixed,
              canCopy: true,
              valueColor: AppColors.success,
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.canCopy = false,
    this.valueColor,
  });
  final String label, value;
  final IconData icon;
  final bool canCopy;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.label),
                const SizedBox(height: 2),
                Text(value, style: AppText.body.copyWith(color: valueColor)),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              icon: const Icon(Icons.copy, size: 14),
              color: AppColors.textHint,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

// ── Shared bottom sheet container ─────────────────────────────────────────────

class _BottomSheet extends StatelessWidget {
  const _BottomSheet({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.9;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text(title, style: AppText.h2)),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared field widget ───────────────────────────────────────────────────────

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboard = TextInputType.text,
    this.validator,
  });

  final TextEditingController controller;
  final String label, hint;
  final IconData icon;
  final TextInputType keyboard;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 16),
          ),
          validator: validator,
        ),
      ],
    );
  }
}

// ── Status colour helper ──────────────────────────────────────────────────────

Color _statusColor(String status) {
  switch (status) {
    case LeadStatus.assigned:
      return AppColors.statusAssigned;
    case LeadStatus.inProgress:
      return AppColors.statusInterested;
    case LeadStatus.visitComplete:
      return AppColors.statusVetting;
    case LeadStatus.quotationSent:
      return AppColors.statusBidSent;
    case LeadStatus.orderGenerated:
      return AppColors.statusApproved;
    case LeadStatus.junkLead:
      return AppColors.statusRejected;
    default:
      return AppColors.statusNew;
  }
}

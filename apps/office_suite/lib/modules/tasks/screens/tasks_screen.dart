import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/lead_model.dart';
import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/storage_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/modules/site_visits/widgets/site_visit_form_sheet.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    this.role,
    this.filterByAssigned = false,
    this.fixedTypeFilter,
  });

  final String? role;
  final bool filterByAssigned;
  final String? fixedTypeFilter;
  static String? _queuedFseStatus;
  static String? _queuedManagerStatus;

  static void queueFseStatus(String status) {
    _queuedFseStatus = status;
  }

  static void queueManagerStatus(String status) {
    _queuedManagerStatus = status;
  }

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen>
    with TickerProviderStateMixin {
  final TasksService _service = TasksService();
  final AuthService _auth = AuthService();
  final AttendanceService _attendanceService = AttendanceService();
  Set<String> _assignedKeys = <String>{};

  late TabController _tabCtrl;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  String _typeFilter = 'All';
  final _searchCtrl = TextEditingController();
  String _search = '';
  DateTime? _selectedDate;
  int _siteVisitWorkspaceTab = 0;

  List<_TaskTab> get _tabs => _isFSE
      ? const [
          _TaskTab(label: 'Completed Tasks', status: TaskStatus.completed),
          _TaskTab(label: 'Active Tasks', status: TaskStatus.inProgress),
          _TaskTab(label: 'Pending Tasks', status: TaskStatus.pending),
        ]
      : const [
          _TaskTab(label: 'All', status: null),
          _TaskTab(label: TaskStatus.pending, status: TaskStatus.pending),
          _TaskTab(label: TaskStatus.inProgress, status: TaskStatus.inProgress),
          _TaskTab(label: TaskStatus.completed, status: TaskStatus.completed),
        ];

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
    if (_isFSE) {
      final queued = TasksScreen._queuedFseStatus;
      final index = switch (queued) {
        TaskStatus.completed => 0,
        TaskStatus.inProgress => 1,
        TaskStatus.pending => 2,
        _ => null,
      };
      if (index != null) {
        _tabCtrl.index = index;
      }
      TasksScreen._queuedFseStatus = null;
    } else {
      final queued = TasksScreen._queuedManagerStatus;
      final index = switch (queued) {
        TaskStatus.pending => 1,
        TaskStatus.inProgress => 2,
        TaskStatus.completed => 3,
        _ => null,
      };
      if (index != null) {
        _tabCtrl.index = index;
      }
      TasksScreen._queuedManagerStatus = null;
    }
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase()),
    );
    _loadAssignedKeys();
  }

  Future<void> _loadAssignedKeys() async {
    final uid = _auth.currentUser?.uid.trim() ?? '';
    final email = _auth.currentUser?.email?.trim() ?? '';
    final emailLocal = email.contains('@') ? email.split('@').first : email;
    final keys = <String>{};
    void addKey(String? v) {
      final x = (v ?? '').trim();
      if (x.isEmpty) return;
      keys.add(x);
      keys.add(x.toLowerCase());
      keys.add(x.toUpperCase());
    }

    addKey(uid);
    addKey(emailLocal);
    if (uid.isNotEmpty) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final data = doc.data() ?? <String, dynamic>{};
      addKey(data['employeeId']?.toString());
      addKey(data['uid']?.toString());
    }
    if (mounted) {
      setState(() => _assignedKeys = keys);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _canAssignTasks {
    final r = (widget.role ?? '').toLowerCase();
    return r == 'salesmanager';
  }

  bool get _isFSE => (widget.role ?? '').toLowerCase() == 'fse';

  bool get _isMAG {
    final role = (widget.role ?? '').toLowerCase();
    return role == 'mag' || role == 'magmanager';
  }

  bool get _canCreateSiteVisit =>
      _isFSE && widget.fixedTypeFilter == TaskType.siteVisit;

  @override
  Widget build(BuildContext context) {
    final assignedTo = widget.filterByAssigned ? null : null;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          _TaskCommandHero(
            entrance: _entranceController,
            ambient: _ambientController,
            isFse: _isFSE,
            fixedTypeFilter: widget.fixedTypeFilter,
            canAssign: _canAssignTasks,
            onAssign: () => _openAssignSheet(context),
          ),
          if (_canCreateSiteVisit)
            Expanded(
              child: Column(
                children: [
                  _SiteVisitWorkspaceTabs(
                    selectedIndex: _siteVisitWorkspaceTab,
                    onChanged: (index) =>
                        setState(() => _siteVisitWorkspaceTab = index),
                  ),
                  Expanded(
                    child: _siteVisitWorkspaceTab == 0
                        ? SiteVisitFormSheet(
                            tasksService: _service,
                            attendanceService: _attendanceService,
                            auth: FirebaseAuth.instance,
                            inline: true,
                          )
                        : _TaskList(
                            stream: _service.getTasksStream(),
                            statusFilter: null,
                            typeFilter: TaskType.siteVisit,
                            search: '',
                            selectedDate: null,
                            assignedToKeys: _assignedKeys,
                            isSalesManager: false,
                            isFSE: true,
                            service: _service,
                            followUpsOnly: _siteVisitWorkspaceTab == 1,
                            onTap: (task) => _openDetailSheet(context, task),
                          ),
                  ),
                ],
              ),
            )
          else ...[
            // ── Header ─────────────────────────────────────────────────────────
            _TasksHeader(
              searchCtrl: _searchCtrl,
              canAssign: false,
              onAssign: () => _openAssignSheet(context),
              showDateFilter: _isFSE,
              selectedDate: _selectedDate,
              onPickDate: _pickDate,
              onClearDate: () => setState(() => _selectedDate = null),
            ),

            // ── Status tabs ─────────────────────────────────────────────────────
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
                tabs: _tabs.map((t) => Tab(text: t.label, height: 38)).toList(),
              ),
            ),

            // ── Task Type chips ─────────────────────────────────────────────────
            if (!_isFSE)
              Container(
                margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final types = ['All', ...TaskType.all];
                    final columns = c.maxWidth >= 900
                        ? types.length
                        : c.maxWidth >= 560
                        ? 3
                        : 2;
                    final itemWidth =
                        (c.maxWidth - ((columns - 1) * 8)) / columns;

                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: types.map((type) {
                        final selected = _typeFilter == type;
                        return SizedBox(
                          width: itemWidth,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _typeFilter = type),
                            child: AnimatedContainer(
                              duration: AppDuration.normal,
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _typeColor(type).withValues(alpha: 0.12)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? _typeColor(type)
                                      : AppColors.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    type == 'All'
                                        ? Icons.grid_view_rounded
                                        : _typeIcon(type),
                                    size: 12,
                                    color: selected
                                        ? _typeColor(type)
                                        : AppColors.textHint,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      type,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: AppText.bodySmall.copyWith(
                                        color: selected
                                            ? _typeColor(type)
                                            : AppColors.textSecondary,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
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
              ),
            const SizedBox(height: 4),

            // ── Content ─────────────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: _tabs.map((tab) {
                  return _TaskList(
                    stream: _service.getTasksStream(assignedTo: assignedTo),
                    statusFilter: tab.status,
                    typeFilter: _isFSE
                        ? widget.fixedTypeFilter
                        : (_typeFilter == 'All' ? null : _typeFilter),
                    search: _search,
                    selectedDate: _selectedDate,
                    assignedToKeys: widget.filterByAssigned
                        ? _assignedKeys
                        : null,
                    isSalesManager: _canAssignTasks,
                    isFSE: _isFSE,
                    service: _service,
                    onTap: (task) => _openDetailSheet(context, task),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Assign task sheet ────────────────────────────────────────────────────

  void _openAssignSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: _AssignTaskSheet(
            service: _service,
            createdBy: _auth.currentUser?.uid,
          ),
        ),
      ),
    );
  }

  // ── Task detail sheet ────────────────────────────────────────────────────

  void _openDetailSheet(BuildContext context, TaskModel task) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: _TaskDetailSheet(
            task: task,
            service: _service,
            isSalesManager: _canAssignTasks,
            isFSE: _isFSE,
            isMAG: _isMAG,
            onEdit: _isFSE && task.taskType == TaskType.siteVisit
                ? () {
                    Navigator.of(context).pop();
                    _openSiteVisitEditor(context, task);
                  }
                : null,
          ),
        ),
      ),
    );
  }

  void _openSiteVisitEditor(BuildContext context, TaskModel task) {
    showDialog<void>(
      context: context,
      builder: (_) => SiteVisitFormSheet(
        tasksService: _service,
        attendanceService: _attendanceService,
        auth: FirebaseAuth.instance,
        existingTask: task,
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _selectedDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    setState(
      () => _selectedDate = DateTime(picked.year, picked.month, picked.day),
    );
  }
}

class _SiteVisitWorkspaceTabs extends StatelessWidget {
  const _SiteVisitWorkspaceTabs({
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = [
      (label: 'Site Visit', icon: Icons.add_location_alt_outlined),
      (label: 'Follow Up', icon: Icons.event_repeat_outlined),
      (label: 'Site Visit Leads', icon: Icons.reviews_outlined),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.card,
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final selected = selectedIndex == index;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: AppDuration.normal,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  gradient: selected
                      ? const LinearGradient(
                          colors: [Color(0xFF155A46), AppColors.primary],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      size: 17,
                      color: selected ? Colors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySmall.copyWith(
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _TaskCommandHero extends StatelessWidget {
  const _TaskCommandHero({
    required this.entrance,
    required this.ambient,
    required this.isFse,
    this.fixedTypeFilter,
    required this.canAssign,
    required this.onAssign,
  });

  final AnimationController entrance;
  final AnimationController ambient;
  final bool isFse;
  final String? fixedTypeFilter;
  final bool canAssign;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: entrance, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.08),
          end: Offset.zero,
        ).animate(fade),
        child: Container(
          height: 126,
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
                  right: 30 + (ambient.value * 35),
                  top: -52 + (ambient.value * 8),
                  child: Container(
                    width: 190,
                    height: 190,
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
                        Icons.task_alt_rounded,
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
                            fixedTypeFilter == TaskType.siteVisit
                                ? 'Site Visit Workspace'
                                : isFse
                                ? 'My Task Workspace'
                                : 'Task Command Center',
                            style: AppText.h1.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            fixedTypeFilter == TaskType.siteVisit
                                ? 'Track today’s assigned site visits'
                                : isFse
                                ? 'Stay focused on today’s field assignments'
                                : 'Plan, assign and track every field workflow',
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
                              'LIVE WORKFLOW',
                              style: AppText.label.copyWith(
                                color: const Color(0xFFD9F7E9),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canAssign)
                      FilledButton.icon(
                        onPressed: onAssign,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF155A46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(Icons.add_task_rounded, size: 18),
                        label: const Text('Assign Task'),
                      ),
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

class _TasksHeader extends StatelessWidget {
  const _TasksHeader({
    required this.searchCtrl,
    required this.canAssign,
    required this.onAssign,
    required this.showDateFilter,
    required this.selectedDate,
    required this.onPickDate,
    required this.onClearDate,
  });

  final TextEditingController searchCtrl;
  final bool canAssign;
  final VoidCallback onAssign;
  final bool showDateFilter;
  final DateTime? selectedDate;
  final VoidCallback onPickDate;
  final VoidCallback onClearDate;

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
          final compact = constraints.maxWidth < 760;
          final search = TextField(
            controller: searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search by lead ID or FSE…',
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
          if (!canAssign && !showDateFilter) return search;
          final dateButton = OutlinedButton.icon(
            onPressed: onPickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 15),
            label: Text(
              selectedDate == null
                  ? 'Filter by date'
                  : '${selectedDate!.day.toString().padLeft(2, '0')}/${selectedDate!.month.toString().padLeft(2, '0')}/${selectedDate!.year}',
            ),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                if (showDateFilter) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: dateButton),
                      if (selectedDate != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: onClearDate,
                          tooltip: 'Clear date filter',
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                if (canAssign)
                  FilledButton.icon(
                    onPressed: onAssign,
                    icon: const Icon(Icons.assignment_add, size: 16),
                    label: const Text('Assign Task'),
                  ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: search),
              if (showDateFilter) ...[
                const SizedBox(width: 12),
                dateButton,
                if (selectedDate != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onClearDate,
                    tooltip: 'Clear date filter',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ],
              const SizedBox(width: 12),
              if (canAssign)
                FilledButton.icon(
                  onPressed: onAssign,
                  icon: const Icon(Icons.assignment_add, size: 16),
                  label: const Text('Assign Task'),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Task list ─────────────────────────────────────────────────────────────────

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.stream,
    required this.statusFilter,
    required this.typeFilter,
    required this.search,
    required this.selectedDate,
    required this.assignedToKeys,
    required this.isSalesManager,
    required this.isFSE,
    required this.service,
    required this.onTap,
    this.followUpsOnly = false,
  });

  final Stream<QuerySnapshot> stream;
  final String? statusFilter;
  final String? typeFilter;
  final String search;
  final DateTime? selectedDate;
  final Set<String>? assignedToKeys;
  final bool isSalesManager;
  final bool isFSE;
  final TasksService service;
  final void Function(TaskModel) onTap;
  final bool followUpsOnly;

  @override
  Widget build(BuildContext context) {
    String norm(String s) => s.toLowerCase().replaceAll(' ', '');
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }

        var tasks = (snap.data?.docs ?? [])
            .map(TaskModel.fromFirestore)
            .toList();

        if (assignedToKeys != null && assignedToKeys!.isNotEmpty) {
          tasks = tasks
              .where(
                (t) =>
                    assignedToKeys!.contains(t.assignedTo.trim()) ||
                    assignedToKeys!.contains(
                      t.assignedToUserId?.trim() ?? '',
                    ) ||
                    assignedToKeys!.contains(t.createdById?.trim() ?? ''),
              )
              .toList();
        }

        if (statusFilter != null) {
          tasks = tasks
              .where((t) => norm(t.status) == norm(statusFilter!))
              .toList();
        }
        if (typeFilter != null) {
          tasks = tasks.where((t) => t.taskType == typeFilter).toList();
        }
        if (followUpsOnly) {
          tasks = tasks.where((t) => t.needsAnotherVisit == true).toList()
            ..sort((a, b) {
              final aDate = a.nextVisitDate ?? a.createdAt;
              final bDate = b.nextVisitDate ?? b.createdAt;
              return aDate.compareTo(bDate);
            });
        }
        if (search.isNotEmpty) {
          tasks = tasks
              .where(
                (t) =>
                    t.leadId.toLowerCase().contains(search) ||
                    t.assignedTo.toLowerCase().contains(search),
              )
              .toList();
        }
        if (selectedDate != null) {
          tasks = tasks
              .where(
                (t) =>
                    t.createdAt.year == selectedDate!.year &&
                    t.createdAt.month == selectedDate!.month &&
                    t.createdAt.day == selectedDate!.day,
              )
              .toList();
        }

        if (tasks.isEmpty) {
          if (followUpsOnly) {
            return const _FollowUpEmptyState();
          }
          return _EmptyState(
            statusFilter: statusFilter,
            typeFilter: typeFilter,
            hasSearch: search.isNotEmpty,
            isSalesManager: isSalesManager,
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(adaptivePagePadding(context)),
          itemCount: tasks.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TaskCard(task: tasks[i], onTap: () => onTap(tasks[i])),
          ),
        );
      },
    );
  }
}

class _FollowUpEmptyState extends StatelessWidget {
  const _FollowUpEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 470),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 30),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD6E8DF)),
          boxShadow: AppShadow.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_available_outlined,
              size: 46,
              color: AppColors.primary,
            ),
            const SizedBox(height: 14),
            Text('No follow-ups scheduled', style: AppText.h2),
            const SizedBox(height: 7),
            Text(
              'Visits marked “Need another visit” will appear here automatically.',
              style: AppText.bodySmall.copyWith(height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Task card ─────────────────────────────────────────────────────────────────

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.onTap});
  final TaskModel task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typeColor = _typeColor(task.taskType);
    final statusColor = _statusColor(task.status);

    return HoverCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Task type icon block
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_typeIcon(task.taskType), color: typeColor, size: 20),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Type label + status badge
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.taskType,
                        style: AppText.h3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppStatusBadge(label: task.status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 6),

                // Lead ID
                _InfoRow(
                  icon: Icons.person_search_outlined,
                  label: 'Lead',
                  value: task.leadId.isEmpty ? '—' : task.leadId,
                ),

                if (task.taskType == TaskType.siteVisit &&
                    task.clientName?.trim().isNotEmpty == true)
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Customer',
                    value: task.clientName!,
                  ),

                if (task.taskType == TaskType.siteVisit &&
                    task.siteLatitude != null &&
                    task.siteLongitude != null)
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value:
                        '${task.siteLatitude!.toStringAsFixed(5)}, ${task.siteLongitude!.toStringAsFixed(5)}',
                  ),

                // Assigned FSE
                _InfoRow(
                  icon: Icons.engineering_outlined,
                  label: 'FSE',
                  value: task.assignedTo.isEmpty
                      ? 'Unassigned'
                      : task.assignedTo,
                ),

                // Indicators row
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _Badge(
                      icon: task.geoVerified
                          ? Icons.gps_fixed
                          : Icons.gps_not_fixed,
                      label: task.geoVerified ? 'Geo OK' : 'No GPS',
                      color: task.geoVerified
                          ? AppColors.success
                          : AppColors.textHint,
                    ),
                    if (task.attachmentUrl != null &&
                        task.attachmentUrl!.isNotEmpty)
                      _Badge(
                        icon: Icons.attach_file,
                        label: 'Attached',
                        color: AppColors.info,
                      ),
                    if (task.needsAnotherVisit == true)
                      _Badge(
                        icon: Icons.event_repeat_outlined,
                        label: task.nextVisitDate == null
                            ? 'Follow-up needed'
                            : 'Follow-up ${DateFormat('dd MMM yyyy').format(task.nextVisitDate!)}',
                        color: const Color(0xFFB66A00),
                      ),
                  ],
                ),
                if (task.taskType == TaskType.siteVisit && task.id.isNotEmpty)
                  _TaskReviewPreview(taskId: task.id),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint, size: 18),
        ],
      ),
    );
  }
}

class _TaskReviewPreview extends StatelessWidget {
  const _TaskReviewPreview({required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tasks')
          .doc(taskId)
          .collection('reviews')
          .orderBy('reviewedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        QueryDocumentSnapshot? latestFeedback;
        for (final doc in snapshot.data?.docs ?? <QueryDocumentSnapshot>[]) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['eventType'] == 'fse_feedback') {
            latestFeedback = doc;
            break;
          }
        }
        if (latestFeedback == null) return const SizedBox.shrink();
        final data = latestFeedback.data() as Map<String, dynamic>;
        final rating = ((data['rating'] as num?)?.toInt() ?? 0).clamp(0, 5);
        final feedback = (data['remarks'] ?? '').toString().trim();
        return Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAED),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE9D79F)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                List.generate(5, (index) => index < rating ? '★' : '☆').join(),
                style: const TextStyle(
                  color: Color(0xFFE0A11B),
                  fontSize: 18,
                  height: 1,
                  fontFamily: 'Arial',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  feedback.isEmpty ? 'MAG review submitted' : feedback,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.textHint),
          const SizedBox(width: 5),
          Text('$label: ', style: AppText.label),
          Expanded(
            child: Text(
              value,
              style: AppText.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(label, style: AppText.label.copyWith(color: color)),
      ],
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    this.statusFilter,
    this.typeFilter,
    required this.hasSearch,
    required this.isSalesManager,
  });
  final String? statusFilter;
  final String? typeFilter;
  final bool hasSearch;
  final bool isSalesManager;

  @override
  Widget build(BuildContext context) {
    final msg = hasSearch
        ? 'No tasks match your search'
        : (statusFilter != null || typeFilter != null)
        ? 'No tasks in this filter'
        : 'No tasks yet';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - value)),
          child: child,
        ),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 470),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 30),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD6E8DF)),
            boxShadow: AppShadow.card,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE1F3EA), Color(0xFFF4FAF7)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFCBE5D8)),
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  size: 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(msg, style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 7),
              Text(
                hasSearch
                    ? 'Try a different lead ID or employee name.'
                    : 'This view is clear. New matching tasks will appear here automatically.',
                style: AppText.bodySmall.copyWith(height: 1.5),
                textAlign: TextAlign.center,
              ),
              if (isSalesManager &&
                  !hasSearch &&
                  statusFilter == null &&
                  typeFilter == null) ...[
                const SizedBox(height: 12),
                Text(
                  'Use Assign Task to create and route work to an FSE.',
                  style: AppText.label.copyWith(color: AppColors.primary),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTab {
  const _TaskTab({required this.label, required this.status});
  final String label;
  final String? status;
}

// ── Assign task sheet (Sales Manager) ────────────────────────────────────────

class _AssignTaskSheet extends StatefulWidget {
  const _AssignTaskSheet({required this.service, this.createdBy});
  final TasksService service;
  final String? createdBy;

  @override
  State<_AssignTaskSheet> createState() => _AssignTaskSheetState();
}

class _AssignTaskSheetState extends State<_AssignTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final LeadsService _leadsService = LeadsService();
  final AuthService _auth = AuthService();
  final _leadIdCtrl = TextEditingController();
  final _fseCtrl = TextEditingController();
  String _taskType = TaskType.siteVisit;
  bool _saving = false;

  // FSE list from Firestore `users` collection
  List<Map<String, dynamic>> _fseUsers = [];
  bool _loadingFSE = true;
  String? _selectedFseId;
  String? _selectedFseName;

  @override
  void initState() {
    super.initState();
    _loadFSEUsers();
  }

  Future<void> _loadFSEUsers() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'fse')
          .get();
      setState(() {
        _fseUsers = snap.docs
            .map(
              (d) => {
                'id': d.id,
                'employeeId': d['employeeId'] ?? d.id,
                'name': d['name'] ?? 'Unknown',
                'role': d['role'] ?? 'fse',
              },
            )
            .toList();
        _loadingFSE = false;
      });
    } catch (_) {
      setState(() => _loadingFSE = false);
    }
  }

  @override
  void dispose() {
    _leadIdCtrl.dispose();
    _fseCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an FSE to assign.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final leadId = _leadIdCtrl.text.trim();
      final assigner = _auth.currentUser;
      final assignerEmail = assigner?.email?.trim();
      final assignerName =
          (assignerEmail != null && assignerEmail.contains('@'))
          ? assignerEmail.split('@').first
          : (assignerEmail ?? widget.createdBy ?? 'Sales Manager');
      await widget.service.createTask(
        TaskModel(
          id: '',
          leadId: leadId,
          assignedTo: _selectedFseId!,
          assignedById: widget.createdBy ?? assigner?.uid,
          assignedByName: assignerName,
          assignedByRole: 'Sales Manager',
          assignedAt: DateTime.now(),
          taskType: _taskType,
          status: TaskStatus.pending,
          createdAt: DateTime.now(),
          createdById: widget.createdBy ?? assigner?.uid,
          createdByRole: 'SalesManager',
        ),
      );
      try {
        await _leadsService.updateLead(leadId, {
          'assignedTo': _selectedFseId!,
          'status': LeadStatus.assigned,
        });
      } catch (_) {
        // Keep task assignment successful even if lead doc ID is invalid.
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Task assigned to ${_selectedFseName ?? _selectedFseId}',
            ),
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
      title: 'Assign Task to FSE',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Lead ID
            _SheetLabel('LEAD ID'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _leadIdCtrl,
              decoration: const InputDecoration(
                hintText: 'Enter lead document ID',
                prefixIcon: Icon(Icons.person_search_outlined, size: 16),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            // Task Type selector
            _SheetLabel('TASK TYPE'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TaskType.all.map((t) {
                final selected = t == _taskType;
                final color = _typeColor(t);
                return GestureDetector(
                  onTap: () => setState(() => _taskType = t),
                  child: AnimatedContainer(
                    duration: AppDuration.fast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? color : AppColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _typeIcon(t),
                          size: 15,
                          color: selected ? color : AppColors.textHint,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t,
                          style: AppText.body.copyWith(
                            color: selected ? color : AppColors.textSecondary,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Assign to FSE
            _SheetLabel('ASSIGN TO FSE'),
            const SizedBox(height: 8),
            if (_loadingFSE)
              const Center(child: CircularProgressIndicator(strokeWidth: 2))
            else if (_fseUsers.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.warning),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_outlined,
                      color: AppColors.warning,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'No FSE users found.',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._fseUsers.map((fse) {
                final selected = _selectedFseId == fse['id'];
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedFseId = fse['id'] as String;
                    _selectedFseName = fse['name'] as String;
                  }),
                  child: AnimatedContainer(
                    duration: AppDuration.fast,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.06)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.1,
                          ),
                          child: Text(
                            (fse['name'] as String)
                                .substring(0, 1)
                                .toUpperCase(),
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fse['name'] as String,
                                style: AppText.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                fse['employeeId'] as String,
                                style: AppText.label,
                              ),
                            ],
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle,
                            color: AppColors.primary,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              }),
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
                  : const Text('Assign Task'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MagFseFeedbackPanel extends StatelessWidget {
  const _MagFseFeedbackPanel({
    required this.rating,
    required this.controller,
    required this.submitting,
    required this.onRatingChanged,
    required this.onSubmit,
  });

  final int rating;
  final TextEditingController controller;
  final bool submitting;
  final ValueChanged<int> onRatingChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBF1), Color(0xFFF5FAF7)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8D9AF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                color: Color(0xFFB7791F),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text('MAG Review for FSE', style: AppText.h3)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Rate the FSE’s lead handling and share clear coaching feedback.',
            style: AppText.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...List.generate(5, (index) {
                final value = index + 1;
                final selected = value <= rating;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: '$value star${value == 1 ? '' : 's'}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: submitting ? null : () => onRatingChanged(value),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: Center(
                        child: Text(
                          selected ? '★' : '☆',
                          style: const TextStyle(
                            color: Color(0xFFE0A11B),
                            fontSize: 34,
                            height: 1,
                            fontFamily: 'Arial',
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              Text(
                rating == 0 ? 'Select rating' : '$rating / 5',
                style: AppText.label.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            enabled: !submitting,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Feedback for FSE',
              hintText:
                  'Mention strengths, issues, and the expected next action…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: submitting ? null : onSubmit,
              icon: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_outlined),
              label: const Text('Submit FSE Review'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FseFeedbackHistory extends StatelessWidget {
  const _FseFeedbackHistory({required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tasks')
          .doc(taskId)
          .collection('reviews')
          .orderBy('reviewedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? const <QueryDocumentSnapshot>[])
            .where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['eventType'] == 'fse_feedback';
            })
            .toList();
        if (docs.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8D9AF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.rate_review_outlined,
                    color: Color(0xFFB7791F),
                  ),
                  const SizedBox(width: 8),
                  Text('MAG Feedback', style: AppText.h3),
                ],
              ),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final rating = (data['rating'] as num?)?.toInt() ?? 0;
                final reviewer =
                    (data['reviewerName'] ?? data['reviewerId'] ?? 'MAG')
                        .toString();
                final feedback = (data['remarks'] ?? '').toString();
                final reviewedAt = (data['reviewedAt'] as Timestamp?)?.toDate();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (index) => Text(
                              index < rating ? '★' : '☆',
                              style: const TextStyle(
                                color: Color(0xFFE0A11B),
                                fontSize: 21,
                                height: 1,
                                fontFamily: 'Arial',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$reviewer${reviewedAt == null ? '' : ' • ${DateFormat('dd MMM yyyy, hh:mm a').format(reviewedAt)}'}',
                              style: AppText.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        feedback,
                        style: AppText.bodySmall.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _SiteVisitReviewHistory extends StatelessWidget {
  const _SiteVisitReviewHistory({required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tasks')
          .doc(taskId)
          .collection('reviews')
          .orderBy('reviewedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? const <QueryDocumentSnapshot>[])
            .where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['eventType'] != 'fse_feedback';
            })
            .toList();
        if (docs.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Audit history',
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final reviewedAt = (data['reviewedAt'] as Timestamp?)?.toDate();
                final eventType = (data['eventType'] ?? 'review').toString();
                final isContactAttempt = eventType == 'contact_attempt';
                final status = (data['status'] ?? 'Reviewed').toString();
                final reviewer =
                    (data['reviewerName'] ?? data['reviewerId'] ?? 'MAG')
                        .toString();
                final remarks = (data['remarks'] ?? '').toString().trim();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isContactAttempt
                            ? Icons.contact_phone_outlined
                            : status == TaskStatus.approved
                            ? Icons.check_circle
                            : Icons.cancel,
                        size: 16,
                        color: isContactAttempt
                            ? AppColors.primary
                            : status == TaskStatus.approved
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${isContactAttempt ? '${(data['channel'] ?? 'Contact').toString().replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m.group(0)!.toUpperCase())} contact attempt' : status} by $reviewer${reviewedAt == null ? '' : ' • ${DateFormat('dd MMM yyyy, hh:mm a').format(reviewedAt)}'}${remarks.isEmpty ? '' : '\n$remarks'}',
                          style: AppText.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _ContactLeadCard extends StatelessWidget {
  const _ContactLeadCard({
    required this.contactNumber,
    required this.whatsappNumber,
    required this.loading,
    required this.onPressed,
  });
  final String contactNumber;
  final String whatsappNumber;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hasPhone = contactNumber.isNotEmpty || whatsappNumber.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F9F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5E9DD)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          final icon = Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFDFF2E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.contact_phone_outlined,
              color: AppColors.primary,
            ),
          );
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lead contact',
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                loading
                    ? 'Loading linked lead…'
                    : hasPhone
                    ? 'Phone number available'
                    : 'Phone number not available',
                style: AppText.bodySmall,
              ),
            ],
          );
          final action = FilledButton.icon(
            onPressed: loading || !hasPhone ? null : onPressed,
            icon: const Icon(Icons.forum_outlined, size: 17),
            label: const Text('Contact Lead'),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: 12),
                action,
              ],
            );
          }
          return Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(child: details),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _SiteVisitDetailHero extends StatelessWidget {
  const _SiteVisitDetailHero({required this.task, required this.status});
  final TaskModel task;
  final String status;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(status);
    final customer = task.clientName?.trim().isNotEmpty == true
        ? task.clientName!
        : 'Unnamed site visit';
    final location = task.siteAddress?.trim().isNotEmpty == true
        ? task.siteAddress!
        : 'Location not provided';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D4D3D), Color(0xFF2D8065)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24155A46),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h2.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.93),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              status,
              style: AppText.label.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Task detail sheet ─────────────────────────────────────────────────────────

class _TaskDetailSheet extends StatefulWidget {
  const _TaskDetailSheet({
    required this.task,
    required this.service,
    required this.isSalesManager,
    required this.isFSE,
    required this.isMAG,
    this.onEdit,
  });
  final TaskModel task;
  final TasksService service;
  final bool isSalesManager;
  final bool isFSE;
  final bool isMAG;
  final VoidCallback? onEdit;

  @override
  State<_TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<_TaskDetailSheet> {
  final LeadsService _leadsService = LeadsService();
  final TextEditingController _fseFeedbackController = TextEditingController();
  LeadModel? _lead;
  bool _loadingLead = false;
  int _fseRating = 0;
  bool _submittingFseFeedback = false;
  late String _status;
  late bool _geoVerified;
  bool _updating = false;

  String _assignedByDisplay(TaskModel task) {
    final by =
        (task.assignedByName ?? task.assignedById ?? task.createdById ?? '')
            .trim();
    return by.isEmpty ? '—' : by;
  }

  String _assignmentFlow(TaskModel task) {
    final from = _assignedByDisplay(task);
    final to = task.assignedTo.trim().isEmpty
        ? 'Unassigned'
        : task.assignedTo.trim();
    return '$from -> $to';
  }

  @override
  void initState() {
    super.initState();
    _status = widget.task.status;
    _geoVerified = widget.task.geoVerified;
    if (widget.task.taskType == TaskType.siteVisit &&
        widget.task.leadId.trim().isNotEmpty) {
      _loadLead();
    }
  }

  @override
  void dispose() {
    _fseFeedbackController.dispose();
    super.dispose();
  }

  Future<void> _loadLead() async {
    setState(() => _loadingLead = true);
    try {
      final lead = await _leadsService.getLead(widget.task.leadId.trim());
      if (mounted) setState(() => _lead = lead);
    } finally {
      if (mounted) setState(() => _loadingLead = false);
    }
  }

  Future<void> _openContactLead() async {
    if (_loadingLead) return;
    if (_lead == null &&
        widget.task.clientPhone?.trim().isEmpty != false &&
        widget.task.clientWhatsapp?.trim().isEmpty != false &&
        widget.task.leadId.trim().isNotEmpty) {
      await _loadLead();
    }
    if (!mounted) return;
    final lead = _lead;
    final contactNumber =
        (widget.task.clientPhone?.trim().isNotEmpty == true
                ? widget.task.clientPhone
                : lead?.phone)
            ?.trim() ??
        '';
    final whatsappNumber =
        (widget.task.clientWhatsapp?.trim().isNotEmpty == true
                ? widget.task.clientWhatsapp
                : contactNumber)
            ?.trim() ??
        '';
    if (contactNumber.isEmpty && whatsappNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contact number is available.')),
      );
      return;
    }
    final channel = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.task.clientName?.trim().isNotEmpty == true
              ? widget.task.clientName!
              : lead?.customerName.isNotEmpty == true
              ? lead!.customerName
              : 'Contact Lead',
        ),
        content: Text(
          '${widget.task.siteAddress?.trim().isNotEmpty == true ? widget.task.siteAddress : lead?.fullAddress ?? 'Address not available'}\n\nContact: ${contactNumber.isEmpty ? 'Not available' : contactNumber}\nWhatsApp: ${whatsappNumber.isEmpty ? 'Not available' : whatsappNumber}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (contactNumber.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, 'call'),
              icon: const Icon(Icons.call_outlined),
              label: const Text('Call'),
            ),
          if (whatsappNumber.isNotEmpty)
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, 'whatsapp'),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp'),
            ),
        ],
      ),
    );
    if (channel == null) return;
    final selectedNumber = channel == 'call' ? contactNumber : whatsappNumber;
    final phone = selectedNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final normalized = phone.startsWith('0')
        ? '92${phone.substring(1)}'
        : phone;
    final uri = channel == 'call'
        ? Uri.parse('tel:$phone')
        : Uri.parse('https://wa.me/$normalized');
    final launched = await launchUrl(uri, webOnlyWindowName: '_blank');
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await widget.service.recordSiteVisitContactAttempt(
        taskId: widget.task.id,
        channel: channel,
        actorId: user.uid,
        actorName: user.displayName ?? user.email ?? 'MAG reviewer',
        launched: launched,
      );
    }
    if (mounted && !launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the selected contact action.'),
        ),
      );
    }
  }

  Future<void> _changeStatus(String s) async {
    setState(() => _updating = true);
    await widget.service.updateStatus(widget.task.id, s);
    final mappedLeadStatus = switch (s) {
      TaskStatus.pending => LeadStatus.assigned,
      TaskStatus.inProgress => LeadStatus.inProgress,
      TaskStatus.completed => LeadStatus.visitComplete,
      _ => null,
    };
    if (mappedLeadStatus != null && widget.task.leadId.isNotEmpty) {
      try {
        await _leadsService.updateStatus(widget.task.leadId, mappedLeadStatus);
      } catch (_) {}
    }
    setState(() {
      _status = s;
      _updating = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to $s'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _markGeoVerified() async {
    setState(() => _updating = true);
    await widget.service.verifyGeo(widget.task.id);
    setState(() {
      _geoVerified = true;
      _updating = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GPS location verified'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _reviewSiteVisit(String status) async {
    final remarksController = TextEditingController();
    final remarks = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          status == TaskStatus.approved
              ? 'Approve Site Visit'
              : 'Reject Site Visit',
        ),
        content: TextField(
          controller: remarksController,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Review remarks (optional)',
            hintText: 'Add feedback for the FSE',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, remarksController.text),
            child: Text(status == TaskStatus.approved ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    remarksController.dispose();
    if (remarks == null) return;
    if (status == TaskStatus.rejected && remarks.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A rejection reason is required.')),
        );
      }
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _updating = true);
    try {
      await widget.service.reviewSiteVisit(
        taskId: widget.task.id,
        status: status,
        reviewerId: user.uid,
        reviewerName: user.displayName ?? user.email ?? 'MAG reviewer',
        remarks: remarks,
      );
      if (!mounted) return;
      setState(() {
        _status = status;
        _updating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Site Visit ${status.toLowerCase()} successfully.'),
          backgroundColor: status == TaskStatus.approved
              ? AppColors.success
              : AppColors.error,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update Site Visit: $error')),
      );
    }
  }

  Future<void> _submitFseFeedback() async {
    final feedback = _fseFeedbackController.text.trim();
    if (_fseRating == 0 || feedback.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a rating and add feedback for the FSE.'),
        ),
      );
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _submittingFseFeedback = true);
    try {
      await widget.service.submitFseFeedback(
        taskId: widget.task.id,
        rating: _fseRating,
        feedback: feedback,
        reviewerId: user.uid,
        reviewerName: user.displayName ?? user.email ?? 'MAG reviewer',
      );
      if (!mounted) return;
      setState(() {
        _fseRating = 0;
        _submittingFseFeedback = false;
        _fseFeedbackController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('FSE review submitted successfully.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submittingFseFeedback = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit FSE review: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final typeColor = _typeColor(task.taskType);
    final statusColor = _statusColor(_status);

    return _BottomSheet(
      title: task.taskType == TaskType.siteVisit
          ? 'Site Visit Review'
          : task.taskType,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (task.taskType == TaskType.siteVisit)
            _SiteVisitDetailHero(task: task, status: _status),
          if (task.taskType == TaskType.siteVisit) const SizedBox(height: 16),
          if (task.taskType == TaskType.siteVisit)
            _ContactLeadCard(
              contactNumber:
                  (task.clientPhone?.trim().isNotEmpty == true
                          ? task.clientPhone
                          : _lead?.phone)
                      ?.trim() ??
                  '',
              whatsappNumber:
                  (task.clientWhatsapp?.trim().isNotEmpty == true
                          ? task.clientWhatsapp
                          : task.clientPhone?.trim().isNotEmpty == true
                          ? task.clientPhone
                          : _lead?.phone)
                      ?.trim() ??
                  '',
              loading: _loadingLead,
              onPressed: _openContactLead,
            ),
          if (task.taskType == TaskType.siteVisit) const SizedBox(height: 16),
          // ── Header: type badge + status + edit status ─────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_typeIcon(task.taskType), size: 14, color: typeColor),
                    const SizedBox(width: 6),
                    Text(
                      task.taskType,
                      style: AppText.bodySmall.copyWith(
                        color: typeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(label: _status, color: statusColor),
              const Spacer(),
              if (_updating)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (widget.isSalesManager)
                PopupMenuButton<String>(
                  tooltip: 'Change status',
                  itemBuilder: (_) => TaskStatus.all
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
                        const Icon(Icons.edit_outlined, size: 14),
                        const SizedBox(width: 6),
                        Text('Status', style: AppText.bodySmall),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (widget.onEdit != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.onEdit,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit visit'),
            ),
          ],
          const SizedBox(height: 16),

          // ── Basic info ────────────────────────────────────────────────
          // ── CX-generated vetting details ─────────────────────────────
          if (task.taskType == TaskType.vetting &&
              task.createdByRole == 'CX') ...[
            _VettingInfoBanner(task: task),
            const SizedBox(height: 8),
          ],

          if (task.taskType != TaskType.vetting || task.createdByRole != 'CX')
            _DetailRow(
              label: 'Lead ID',
              value: task.leadId.isEmpty ? '—' : task.leadId,
              icon: Icons.person_search_outlined,
            ),
          _DetailRow(
            label: 'Assigned To',
            value: task.assignedTo.isEmpty ? 'Unassigned' : task.assignedTo,
            icon: Icons.engineering_outlined,
          ),
          _DetailRow(
            label: 'Assigned By',
            value: _assignedByDisplay(task),
            icon: Icons.manage_accounts_outlined,
          ),
          _DetailRow(
            label: 'Assignment Flow',
            value: _assignmentFlow(task),
            icon: Icons.swap_horiz_outlined,
          ),
          _DetailRow(
            label: 'Created',
            value: _fmtDate(task.createdAt),
            icon: Icons.calendar_today_outlined,
          ),
          _DetailRow(
            label: 'GPS Verified',
            value: task.geoVerified ? 'Yes ✓' : 'Not yet',
            icon: Icons.gps_fixed,
            valueColor: task.geoVerified
                ? AppColors.success
                : AppColors.textHint,
          ),
          if (task.taskType == TaskType.siteVisit) ...[
            _DetailRow(
              label: 'Customer',
              value: task.clientName?.trim().isEmpty ?? true
                  ? '—'
                  : task.clientName!,
              icon: Icons.person_outline,
            ),
            _DetailRow(
              label: 'Plot Size',
              value: task.plotSize?.trim().isEmpty ?? true
                  ? '—'
                  : task.plotSize!,
              icon: Icons.square_foot_outlined,
            ),
            _DetailRow(
              label: 'Contact Number',
              value: task.clientPhone?.trim().isEmpty ?? true
                  ? '—'
                  : task.clientPhone!,
              icon: Icons.phone_outlined,
            ),
            _DetailRow(
              label: 'WhatsApp Number',
              value: task.clientWhatsapp?.trim().isEmpty ?? true
                  ? '—'
                  : task.clientWhatsapp!,
              icon: Icons.chat_outlined,
            ),
            _DetailRow(
              label: 'Site Address',
              value: task.siteAddress?.trim().isEmpty ?? true
                  ? '—'
                  : task.siteAddress!,
              icon: Icons.location_city_outlined,
            ),
            _DetailRow(
              label: 'Visit Date',
              value: task.availabilityDate == null
                  ? '—'
                  : _fmtDate(task.availabilityDate!),
              icon: Icons.calendar_today_outlined,
            ),
            _DetailRow(
              label: 'Construction Stage',
              value: task.constructionStage?.trim().isEmpty ?? true
                  ? '—'
                  : task.constructionStage!,
              icon: Icons.construction_outlined,
            ),
            _DetailRow(
              label: 'Meeting Person',
              value: task.meetingPerson?.trim().isEmpty ?? true
                  ? '—'
                  : task.meetingPerson!,
              icon: Icons.groups_outlined,
            ),
            _DetailRow(
              label: 'App Installed',
              value: task.appInstalled == true ? 'Yes' : 'No',
              icon: Icons.phone_android_outlined,
            ),
            _DetailRow(
              label: 'Another Visit',
              value: task.needsAnotherVisit == true
                  ? (task.nextVisitDate == null
                        ? 'Yes'
                        : 'Yes — ${_fmtDate(task.nextVisitDate!)}')
                  : 'No',
              icon: Icons.event_repeat_outlined,
            ),
            if (task.siteLatitude != null && task.siteLongitude != null)
              _DetailRow(
                label: 'Captured Coordinates',
                value:
                    '${task.siteLatitude!.toStringAsFixed(5)}, ${task.siteLongitude!.toStringAsFixed(5)}',
                icon: Icons.gps_fixed,
              ),
            if (task.siteLocationAccuracy != null)
              _DetailRow(
                label: 'GPS Accuracy',
                value: '${task.siteLocationAccuracy!.toStringAsFixed(1)} m',
                icon: Icons.track_changes_outlined,
              ),
            if (task.notes?.trim().isNotEmpty ?? false)
              _DetailRow(
                label: 'Notes',
                value: task.notes!,
                icon: Icons.notes_outlined,
              ),
            if (task.reviewedAt != null) ...[
              _DetailRow(
                label: 'Reviewed By',
                value: task.reviewedByName ?? task.reviewedById ?? 'MAG',
                icon: Icons.verified_user_outlined,
              ),
              if (task.reviewRemarks?.trim().isNotEmpty ?? false)
                _DetailRow(
                  label: 'Review Remarks',
                  value: task.reviewRemarks!,
                  icon: Icons.rate_review_outlined,
                ),
            ],
            if (task.assignedToUserId?.trim().isNotEmpty ?? false)
              _DetailRow(
                label: 'Assigned MAG Reviewer',
                value: task.assignedToUserId!,
                icon: Icons.person_pin_outlined,
              ),
          ],

          const SizedBox(height: 8),

          if (widget.isMAG &&
              task.taskType == TaskType.siteVisit &&
              _status == TaskStatus.pending) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8F5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCFE5D8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.fact_check_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text('MAG Review', style: AppText.h3)),
                      Text(
                        'Pending review',
                        style: AppText.label.copyWith(color: AppColors.warning),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Review the visit details and decide whether MAG accepts this submission.',
                    style: AppText.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _updating
                              ? null
                              : () => _reviewSiteVisit(TaskStatus.rejected),
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _updating
                              ? null
                              : () => _reviewSiteVisit(TaskStatus.approved),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Approve'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (widget.isMAG &&
              task.taskType == TaskType.siteVisit &&
              task.id.isNotEmpty) ...[
            _MagFseFeedbackPanel(
              rating: _fseRating,
              controller: _fseFeedbackController,
              submitting: _submittingFseFeedback,
              onRatingChanged: (rating) => setState(() => _fseRating = rating),
              onSubmit: _submitFseFeedback,
            ),
            const SizedBox(height: 16),
          ],

          if (task.taskType == TaskType.siteVisit && task.id.isNotEmpty)
            _FseFeedbackHistory(taskId: task.id),

          if (task.taskType == TaskType.siteVisit && task.id.isNotEmpty)
            _SiteVisitReviewHistory(taskId: task.id),

          // ── Assign FSE button (Sales Manager, CX vetting task, unassigned)
          if (widget.isSalesManager &&
              task.taskType == TaskType.vetting &&
              task.createdByRole == 'CX' &&
              task.assignedTo.isEmpty) ...[
            _AssignVettingFseButton(task: task, service: widget.service),
            const SizedBox(height: 12),
          ],

          // ── GPS verify button (FSE only, before verified) ─────────────
          if (widget.isFSE && !_geoVerified) ...[
            OutlinedButton.icon(
              onPressed: _updating ? null : _markGeoVerified,
              icon: const Icon(Icons.gps_fixed, size: 16),
              label: const Text('Mark GPS Verified'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.success,
                side: const BorderSide(color: AppColors.success),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── FSE Completion form ───────────────────────────────────────
          if (widget.isFSE) ...[
            if (task.completionSubmitted)
              // Read-only view of submitted data
              _FSECompletionReadOnly(task: task)
            else if (_status == TaskStatus.inProgress ||
                _status == TaskStatus.pending)
              // Editable completion form
              _FSECompletionForm(
                taskId: task.id,
                service: widget.service,
                leadsService: _leadsService,
                leadId: task.leadId,
                onSubmitted: () {
                  setState(() => _status = TaskStatus.completed);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Task submitted successfully!'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
              )
            else if (_status == TaskStatus.completed)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This task has been marked as completed.',
                        style: AppText.body.copyWith(color: AppColors.success),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _fmtDate(DateTime dt) {
    final m = [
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
    return '${dt.day} ${m[dt.month - 1]} ${dt.year}';
  }
}

// ── FSE Completion Form ───────────────────────────────────────────────────────

class _FSECompletionForm extends StatefulWidget {
  const _FSECompletionForm({
    required this.taskId,
    required this.service,
    required this.leadsService,
    required this.leadId,
    required this.onSubmitted,
  });
  final String taskId;
  final TasksService service;
  final LeadsService leadsService;
  final String leadId;
  final VoidCallback onSubmitted;

  @override
  State<_FSECompletionForm> createState() => _FSECompletionFormState();
}

class _FSECompletionFormState extends State<_FSECompletionForm> {
  final _storage = StorageService();

  String _constructionStage = ConstructionStage.lentilInProcess;
  bool _guardGift = false;
  bool _ownerGift = false;
  bool _meetingWithOwner = false;
  bool _windowsRequired = false;
  String? _windowsType;
  bool _gatesRequired = false;
  bool _panelsRequired = false;
  DateTime? _reminderDate;
  final _notesCtrl = TextEditingController();

  // Attachments
  final List<_AttachFile> _attachments = [];
  _AttachFile? _quotationFile;

  bool _saving = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Pick general attachments ─────────────────────────────────────────────

  Future<void> _pickAttachments() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.bytes != null) {
          _attachments.add(
            _AttachFile(
              name: f.name,
              bytes: f.bytes!,
              mimeType: _guessMime(f.name),
            ),
          );
        }
      }
    });
  }

  // ── Pick quotation file ──────────────────────────────────────────────────

  Future<void> _pickQuotation() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    if (f.bytes == null) return;
    setState(() {
      _quotationFile = _AttachFile(
        name: f.name,
        bytes: f.bytes!,
        mimeType: _guessMime(f.name),
      );
    });
  }

  // ── Pick reminder date ───────────────────────────────────────────────────

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _reminderDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      helpText: 'Select follow-up date',
    );
    if (picked != null) setState(() => _reminderDate = picked);
  }

  // ── Submit ───────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (_constructionStage == ConstructionStage.quotationSent &&
        _quotationFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please attach the quotation document.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_windowsRequired && _windowsType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select window type (Aluminium or uPVC).'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Upload general attachments
      final List<String> attachmentUrls = [];
      for (final f in _attachments) {
        final url = await _storage.uploadTaskAttachment(
          taskId: widget.taskId,
          fileName: f.name,
          bytes: f.bytes,
          mimeType: f.mimeType,
        );
        attachmentUrls.add(url);
      }

      // Upload quotation
      String? quotationUrl;
      if (_quotationFile != null) {
        quotationUrl = await _storage.uploadQuotation(
          taskId: widget.taskId,
          fileName: _quotationFile!.name,
          bytes: _quotationFile!.bytes,
          mimeType: _quotationFile!.mimeType,
        );
      }

      await widget.service.submitTaskCompletion(
        taskId: widget.taskId,
        constructionStage: _constructionStage,
        guardGift: _guardGift,
        ownerGift: _ownerGift,
        meetingWithOwner: _meetingWithOwner,
        windowsRequired: _windowsRequired,
        windowsType: _windowsRequired ? _windowsType : null,
        gatesRequired: _gatesRequired,
        panelsRequired: _panelsRequired,
        reminderDate: _reminderDate,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        attachmentUrls: attachmentUrls,
        quotationUrl: quotationUrl,
      );

      // Update lead status
      if (widget.leadId.isNotEmpty) {
        try {
          await widget.leadsService.updateStatus(
            widget.leadId,
            LeadStatus.visitComplete,
          );
        } catch (_) {}
      }

      widget.onSubmitted();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isQuotation = _constructionStage == ConstructionStage.quotationSent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Section divider ────────────────────────────────────────────
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'TASK COMPLETION FORM',
                style: AppText.label.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),

        // ── Construction Stage ─────────────────────────────────────────
        _FormLabel(
          icon: Icons.construction_outlined,
          label: 'Construction Stage',
          required: true,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _constructionStage,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.layers_outlined, size: 18),
          ),
          items: ConstructionStage.all.map((s) {
            return DropdownMenuItem(value: s, child: Text(s));
          }).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _constructionStage = v);
          },
        ),

        // ── Quotation attachment (only when Quotation Sent) ────────────
        if (isQuotation) ...[
          const SizedBox(height: 14),
          _FormLabel(
            icon: Icons.receipt_long_outlined,
            label: 'Quotation Document',
            required: true,
          ),
          const SizedBox(height: 8),
          _FilePickerButton(
            file: _quotationFile,
            placeholder: 'Attach quotation (PDF / image)',
            icon: Icons.upload_file_outlined,
            color: AppColors.primary,
            onPick: _pickQuotation,
            onRemove: () => setState(() => _quotationFile = null),
          ),
        ],

        const SizedBox(height: 16),

        // ── Toggle fields ──────────────────────────────────────────────
        _ToggleRow(
          label: 'Guard Gift',
          icon: Icons.card_giftcard_outlined,
          value: _guardGift,
          onChanged: (v) => setState(() => _guardGift = v),
        ),
        _ToggleRow(
          label: 'Owner Gift',
          icon: Icons.redeem_outlined,
          value: _ownerGift,
          onChanged: (v) => setState(() => _ownerGift = v),
        ),
        _ToggleRow(
          label: 'Meeting with Owner',
          icon: Icons.handshake_outlined,
          value: _meetingWithOwner,
          onChanged: (v) => setState(() => _meetingWithOwner = v),
        ),

        // Windows Required + type sub-selector
        _ToggleRow(
          label: 'Windows Required',
          icon: Icons.window_outlined,
          value: _windowsRequired,
          onChanged: (v) {
            setState(() {
              _windowsRequired = v;
              if (!v) _windowsType = null;
            });
          },
        ),
        if (_windowsRequired) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 46),
            child: Row(
              children: WindowsType.all.map((type) {
                final selected = _windowsType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () => setState(() => _windowsType = type),
                    child: AnimatedContainer(
                      duration: AppDuration.fast,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        type,
                        style: AppText.body.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
        ],

        _ToggleRow(
          label: 'Gates Required',
          icon: Icons.door_back_door_outlined,
          value: _gatesRequired,
          onChanged: (v) => setState(() => _gatesRequired = v),
        ),
        _ToggleRow(
          label: 'Panels Required',
          icon: Icons.view_compact_outlined,
          value: _panelsRequired,
          onChanged: (v) => setState(() => _panelsRequired = v),
        ),

        const SizedBox(height: 16),

        // ── Reminder date ──────────────────────────────────────────────
        _FormLabel(icon: Icons.alarm_outlined, label: 'Follow-Up Reminder'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickReminder,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
              color: AppColors.background,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _reminderDate == null
                        ? 'Select follow-up date (optional)'
                        : DateFormat('dd MMM yyyy').format(_reminderDate!),
                    style: AppText.body.copyWith(
                      color: _reminderDate == null
                          ? AppColors.textHint
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (_reminderDate != null)
                  GestureDetector(
                    onTap: () => setState(() => _reminderDate = null),
                    child: const Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.textHint,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── Notes ──────────────────────────────────────────────────────
        _FormLabel(icon: Icons.notes_outlined, label: 'Remarks / Notes'),
        const SizedBox(height: 8),
        TextField(
          controller: _notesCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Add any additional remarks or observations…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),

        // ── Multiple attachments ───────────────────────────────────────
        _FormLabel(icon: Icons.attach_file_outlined, label: 'Attachments'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickAttachments,
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
          label: const Text('Add Files (Photos / Docs)'),
        ),
        if (_attachments.isNotEmpty) ...[
          const SizedBox(height: 8),
          ..._attachments.asMap().entries.map(
            (e) => _AttachmentChip(
              name: e.value.name,
              onRemove: () => setState(() => _attachments.removeAt(e.key)),
            ),
          ),
        ],

        const SizedBox(height: 24),

        // ── Submit button ──────────────────────────────────────────────
        FilledButton.icon(
          onPressed: _saving ? null : _submit,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_circle_outline, size: 18),
          label: Text(_saving ? 'Submitting…' : 'Submit & Complete Task'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ── FSE Completion Read-Only view ─────────────────────────────────────────────

class _FSECompletionReadOnly extends StatelessWidget {
  const _FSECompletionReadOnly({required this.task});
  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'SUBMITTED COMPLETION DATA',
                style: AppText.label.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 12),
        if (task.constructionStage != null)
          _ReadRow(
            icon: Icons.layers_outlined,
            label: 'Construction Stage',
            value: task.constructionStage!,
          ),
        _ReadRow(
          icon: Icons.card_giftcard_outlined,
          label: 'Guard Gift',
          value: _yesNo(task.guardGift),
        ),
        _ReadRow(
          icon: Icons.redeem_outlined,
          label: 'Owner Gift',
          value: _yesNo(task.ownerGift),
        ),
        _ReadRow(
          icon: Icons.handshake_outlined,
          label: 'Meeting with Owner',
          value: _yesNo(task.meetingWithOwner),
        ),
        _ReadRow(
          icon: Icons.window_outlined,
          label: 'Windows Required',
          value: task.windowsRequired == true
              ? 'Yes — ${task.windowsType ?? ''}'
              : 'No',
        ),
        _ReadRow(
          icon: Icons.door_back_door_outlined,
          label: 'Gates Required',
          value: _yesNo(task.gatesRequired),
        ),
        _ReadRow(
          icon: Icons.view_compact_outlined,
          label: 'Panels Required',
          value: _yesNo(task.panelsRequired),
        ),
        if (task.reminderDate != null)
          _ReadRow(
            icon: Icons.alarm_outlined,
            label: 'Follow-Up Reminder',
            value: DateFormat('dd MMM yyyy').format(task.reminderDate!),
          ),
        if (task.notes != null && task.notes!.isNotEmpty)
          _ReadRow(
            icon: Icons.notes_outlined,
            label: 'Remarks',
            value: task.notes!,
          ),
        if (task.quotationUrl != null) ...[
          const SizedBox(height: 4),
          _ReadRow(
            icon: Icons.receipt_long_outlined,
            label: 'Quotation',
            value: 'Attached',
            valueColor: AppColors.info,
          ),
        ],
        if (task.attachmentUrls.isNotEmpty) ...[
          const SizedBox(height: 4),
          _ReadRow(
            icon: Icons.attach_file,
            label: 'Attachments',
            value: '${task.attachmentUrls.length} file(s)',
            valueColor: AppColors.info,
          ),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Task completed and submitted.',
                style: AppText.body.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _yesNo(bool? v) => v == true
      ? 'Yes'
      : v == false
      ? 'No'
      : '—';
}

class _ReadRow extends StatelessWidget {
  const _ReadRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String label, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(width: 140, child: Text(label, style: AppText.label)),
          Expanded(
            child: Text(
              value,
              style: AppText.body.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Form helpers ──────────────────────────────────────────────────────────────

class _FormLabel extends StatelessWidget {
  const _FormLabel({
    required this.icon,
    required this.label,
    this.required = false,
  });
  final IconData icon;
  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(label, style: AppText.label),
        if (required)
          Text(' *', style: AppText.label.copyWith(color: AppColors.error)),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppText.body)),
          // Yes / No segmented buttons
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SegButton(
                  label: 'Yes',
                  selected: value,
                  selectedColor: AppColors.success,
                  onTap: () => onChanged(true),
                  isLeft: true,
                ),
                Container(width: 1, height: 32, color: AppColors.border),
                _SegButton(
                  label: 'No',
                  selected: !value,
                  selectedColor: AppColors.error,
                  onTap: () => onChanged(false),
                  isLeft: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
    required this.isLeft,
  });
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;
  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDuration.fast,
        width: 48,
        height: 32,
        decoration: BoxDecoration(
          color: selected
              ? selectedColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isLeft ? 7 : 0),
            bottomLeft: Radius.circular(isLeft ? 7 : 0),
            topRight: Radius.circular(isLeft ? 0 : 7),
            bottomRight: Radius.circular(isLeft ? 0 : 7),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              color: selected ? selectedColor : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilePickerButton extends StatelessWidget {
  const _FilePickerButton({
    required this.file,
    required this.placeholder,
    required this.icon,
    required this.color,
    required this.onPick,
    required this.onRemove,
  });
  final _AttachFile? file;
  final String placeholder;
  final IconData icon;
  final Color color;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: Icon(icon, size: 16),
        label: Text(placeholder),
        style: OutlinedButton.styleFrom(foregroundColor: color),
      );
    }
    return _AttachmentChip(name: file!.name, onRemove: onRemove);
  }
}

class _AttachmentChip extends StatelessWidget {
  const _AttachmentChip({required this.name, required this.onRemove});
  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.insert_drive_file_outlined,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: AppText.bodySmall.copyWith(color: AppColors.primary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 15, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

/// Internal model for a picked file pending upload.
class _AttachFile {
  _AttachFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });
  final String name;
  final Uint8List bytes;
  final String mimeType;
}

String _guessMime(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'pdf':
      return 'application/pdf';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    default:
      return 'application/octet-stream';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });
  final String label, value;
  final IconData icon;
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
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF4EF), Color(0xFFF7FBF9)],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD7E8DE)),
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
        ],
      ),
    );
  }
}

// ── Shared bottom sheet ───────────────────────────────────────────────────────

class _BottomSheet extends StatelessWidget {
  const _BottomSheet({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.92;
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

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: AppText.label);
}

// ── Type helpers ──────────────────────────────────────────────────────────────

IconData _typeIcon(String type) {
  switch (type) {
    case TaskType.siteVisit:
      return Icons.location_on_outlined;
    case TaskType.vetting:
      return Icons.verified_user_outlined;
    case TaskType.followUp:
      return Icons.phone_callback_outlined;
    case TaskType.fabricatorKyc:
      return Icons.factory_outlined;
    default:
      return Icons.task_outlined;
  }
}

Color _typeColor(String type) {
  switch (type) {
    case TaskType.siteVisit:
      return const Color(0xFF1565C0); // blue
    case TaskType.vetting:
      return const Color(0xFF6A1B9A); // purple
    case TaskType.followUp:
      return const Color(0xFF00838F); // teal
    case TaskType.fabricatorKyc:
      return const Color(0xFFE65100); // deep orange
    default:
      return AppColors.textSecondary;
  }
}

Color _statusColor(String status) {
  switch (status) {
    case TaskStatus.inProgress:
      return AppColors.warning;
    case TaskStatus.completed:
      return AppColors.success;
    case TaskStatus.approved:
      return AppColors.success;
    case TaskStatus.rejected:
      return AppColors.error;
    default:
      return AppColors.textHint;
  }
}

// ── Assign Vetting FSE Button (Sales Manager, CX vetting tasks) ──────────────

class _AssignVettingFseButton extends StatefulWidget {
  const _AssignVettingFseButton({required this.task, required this.service});
  final TaskModel task;
  final TasksService service;

  @override
  State<_AssignVettingFseButton> createState() =>
      _AssignVettingFseButtonState();
}

class _AssignVettingFseButtonState extends State<_AssignVettingFseButton> {
  final _auth = AuthService();
  List<Map<String, dynamic>> _assignableUsers = [];
  bool _loading = true;
  String? _selectedId;
  String? _selectedName;
  String? _selectedRoleLabel;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadAssignableUsers();
  }

  String _roleKey(String? raw) =>
      (raw ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Future<void> _loadAssignableUsers() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('users').get();
      if (mounted) {
        final users = snap.docs
            .where((d) {
              final rk = _roleKey(d.data()['role'] as String?);
              return rk == 'fse' || rk == 'vettingofficer';
            })
            .map((d) {
              final rk = _roleKey(d.data()['role'] as String?);
              return {
                'id': d.id,
                'name': (d.data()['name'] as String?) ?? 'Unknown',
                'employeeId': (d.data()['employeeId'] as String?) ?? d.id,
                'roleLabel': rk == 'vettingofficer' ? 'Vetting Officer' : 'FSE',
              };
            })
            .toList();
        users.sort((a, b) {
          final ra = a['roleLabel'] as String;
          final rb = b['roleLabel'] as String;
          if (ra != rb) return ra.compareTo(rb);
          return (a['name'] as String).compareTo(b['name'] as String);
        });
        setState(() {
          _assignableUsers = users;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assign() async {
    if (_selectedId == null) return;
    setState(() => _saving = true);
    try {
      final assigner = _auth.currentUser;
      final assignerEmail = assigner?.email?.trim();
      final assignerName =
          (assignerEmail != null && assignerEmail.contains('@'))
          ? assignerEmail.split('@').first
          : (assignerEmail ?? assigner?.uid ?? 'Sales Manager');
      await widget.service.assignTask(
        widget.task.id,
        _selectedId!,
        assignedById: assigner?.uid,
        assignedByName: assignerName,
        assignedByRole: 'Sales Manager',
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Assigned vetting task to ${_selectedName ?? _selectedId} (${_selectedRoleLabel ?? 'User'})',
            ),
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
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: SizedBox(
          height: 32,
          width: 32,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.person_add_outlined,
                size: 15,
                color: AppColors.warning,
              ),
              const SizedBox(width: 6),
              Text(
                'Assign Vetting Officer / FSE',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedId,
            hint: const Text('Select assignee'),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: _assignableUsers
                .map(
                  (u) => DropdownMenuItem<String>(
                    value: u['id'] as String,
                    child: Text(
                      '${u['name']} (${u['employeeId']}) • ${u['roleLabel']}',
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              final user = _assignableUsers.firstWhere((u) => u['id'] == v);
              setState(() {
                _selectedId = v;
                _selectedName = user['name'] as String?;
                _selectedRoleLabel = user['roleLabel'] as String?;
              });
            },
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: (_saving || _selectedId == null) ? null : _assign,
            icon: _saving
                ? const SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.assignment_ind_outlined, size: 16),
            label: const Text('Assign Task'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Vetting Info Banner (shown inside task detail when task came from CX) ─────

class _VettingInfoBanner extends StatelessWidget {
  const _VettingInfoBanner({required this.task});
  final TaskModel task;

  static const _color = Color(0xFF0284C7);

  @override
  Widget build(BuildContext context) {
    final fmtNum = NumberFormat('#,##0', 'en_US');
    final fmtDate = DateFormat('dd MMM yyyy');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_outlined, size: 15, color: _color),
              const SizedBox(width: 6),
              Text(
                'Vetting Request Details',
                style: AppText.bodySmall.copyWith(
                  color: _color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (task.vettingCharges != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PKR ${fmtNum.format(task.vettingCharges!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (task.clientName != null)
            _VRow(
              icon: Icons.person_outline,
              label: 'Client',
              value: task.clientName!,
            ),
          if (task.clientPhone != null)
            _VRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: task.clientPhone!,
            ),
          if (task.siteAddress != null)
            _VRow(
              icon: Icons.location_on_outlined,
              label: 'Site',
              value: task.siteAddress!,
            ),
          if (task.availabilityDate != null)
            _VRow(
              icon: Icons.calendar_today_outlined,
              label: 'Date',
              value: fmtDate.format(task.availabilityDate!),
            ),
          if (task.availabilityFrom != null && task.availabilityTill != null)
            _VRow(
              icon: Icons.access_time_outlined,
              label: 'Time',
              value: '${task.availabilityFrom}  →  ${task.availabilityTill}',
            ),
          if (task.vettingNote != null && task.vettingNote!.isNotEmpty)
            _VRow(
              icon: Icons.notes_outlined,
              label: 'Note',
              value: task.vettingNote!,
            ),
        ],
      ),
    );
  }
}

class _VRow extends StatelessWidget {
  const _VRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF0284C7)),
          const SizedBox(width: 6),
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: AppText.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppText.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

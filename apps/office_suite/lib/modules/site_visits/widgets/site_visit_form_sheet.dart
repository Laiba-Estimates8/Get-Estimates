import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class SiteVisitFormSheet extends StatefulWidget {
  const SiteVisitFormSheet({
    super.key,
    required this.tasksService,
    required this.attendanceService,
    required this.auth,
    this.inline = false,
    this.existingTask,
  });

  final TasksService tasksService;
  final AttendanceService attendanceService;
  final FirebaseAuth auth;
  final bool inline;
  final TaskModel? existingTask;

  @override
  State<SiteVisitFormSheet> createState() => _SiteVisitFormSheetState();
}

class _SiteVisitFormSheetState extends State<SiteVisitFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _leadId = TextEditingController();
  final _clientName = TextEditingController();
  final _contactNumber = TextEditingController();
  final _whatsappNumber = TextEditingController();
  final _plotSize = TextEditingController();
  final _siteAddress = TextEditingController();
  final _notes = TextEditingController();
  final _scrollController = ScrollController();
  DateTime _visitDate = DateTime.now();
  DateTime? _nextVisitDate;
  String? _constructionStage;
  String? _meetingPerson;
  String? _assignedMagUserId;
  List<Map<String, String>> _magReviewers = const [];
  bool _needsAnotherVisit = false;
  bool _appInstalled = false;
  String _employeeName = 'Loading employee profile…';
  String _employeeId = '';
  double? _latitude;
  double? _longitude;
  double? _locationAccuracy;
  bool _loadingProfile = true;
  bool _capturingLocation = false;
  bool _saving = false;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    if (task == null) {
      _leadId.text = _generateLeadProjectId();
    } else {
      _leadId.text = task.leadId;
      _clientName.text = task.clientName ?? '';
      _contactNumber.text = task.clientPhone ?? '';
      _whatsappNumber.text = task.clientWhatsapp ?? '';
      _plotSize.text = task.plotSize ?? '';
      _siteAddress.text = task.siteAddress ?? '';
      _notes.text = task.notes ?? '';
      _visitDate = task.availabilityDate ?? task.createdAt;
      _nextVisitDate = task.nextVisitDate;
      _constructionStage = task.constructionStage;
      _meetingPerson = task.meetingPerson;
      final reviewerId = task.assignedToUserId;
      if (reviewerId != null && reviewerId.isNotEmpty) {
        _assignedMagUserId = reviewerId;
        _magReviewers = [
          {'id': reviewerId, 'name': 'Current reviewer'},
        ];
      }
      _needsAnotherVisit = task.needsAnotherVisit ?? false;
      _appInstalled = task.appInstalled ?? false;
      _latitude = task.siteLatitude;
      _longitude = task.siteLongitude;
      _locationAccuracy = task.siteLocationAccuracy;
    }
    _loadProfile();
    _loadMagReviewers();
  }

  String _generateLeadProjectId() {
    final now = DateTime.now();
    final timestamp = DateFormat('yyyyMMdd-HHmmss').format(now);
    final milliseconds = now.millisecond.toString().padLeft(3, '0');
    return 'SV-$timestamp-$milliseconds';
  }

  Future<void> _loadMagReviewers() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where(
            'role',
            whereIn: const ['mag', 'MAG', 'magmanager', 'MAGManager'],
          )
          .get();
      if (!mounted) return;
      setState(() {
        final reviewers = snap.docs.map((doc) {
          final data = doc.data();
          return <String, String>{
            'id': doc.id,
            'name': (data['name'] ?? data['fullName'] ?? doc.id).toString(),
          };
        }).toList();
        final existingReviewerId = widget.existingTask?.assignedToUserId;
        if (existingReviewerId != null &&
            existingReviewerId.isNotEmpty &&
            !reviewers.any(
              (reviewer) => reviewer['id'] == existingReviewerId,
            )) {
          reviewers.add({'id': existingReviewerId, 'name': 'Current reviewer'});
        }
        _magReviewers = reviewers;
        _assignedMagUserId = existingReviewerId;
      });
    } catch (_) {
      // Department routing remains available even if the optional reviewer
      // directory cannot be loaded.
    }
  }

  Future<void> _loadProfile() async {
    final user = widget.auth.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data() ?? const <String, dynamic>{};
    if (!mounted) return;
    setState(() {
      _employeeName =
          (data['name'] ??
                  data['fullName'] ??
                  user.displayName ??
                  user.email ??
                  'Unknown employee')
              .toString();
      _employeeId = (data['employeeId'] ?? data['employeeID'] ?? '').toString();
      _loadingProfile = false;
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _leadId,
      _clientName,
      _contactNumber,
      _whatsappNumber,
      _plotSize,
      _siteAddress,
      _notes,
    ]) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _resetForNextSiteVisit() {
    _formKey.currentState?.reset();
    _clientName.clear();
    _contactNumber.clear();
    _whatsappNumber.clear();
    _plotSize.clear();
    _siteAddress.clear();
    _notes.clear();

    setState(() {
      _leadId.text = _generateLeadProjectId();
      _visitDate = DateTime.now();
      _nextVisitDate = null;
      _constructionStage = null;
      _meetingPerson = null;
      _assignedMagUserId = null;
      _needsAnotherVisit = false;
      _appInstalled = false;
      _latitude = null;
      _longitude = null;
      _locationAccuracy = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: _isEditing ? DateTime(now.year - 2) : now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _visitDate = picked);
  }

  Future<void> _pickNextVisitDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextVisitDate ?? _visitDate,
      firstDate: _visitDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _nextVisitDate = picked);
  }

  Future<void> _captureLocation() async {
    setState(() => _capturingLocation = true);
    try {
      final position = await widget.attendanceService.readCurrentLocation();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationAccuracy = position.accuracy;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Site location captured.')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _capturingLocation = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = widget.auth.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final existing = widget.existingTask;
      final task = TaskModel(
        id: existing?.id ?? '',
        leadId: _leadId.text.trim(),
        assignedTo: existing?.assignedTo ?? 'MAG',
        assignedToDepartment: existing?.assignedToDepartment ?? 'MAG',
        assignedToUserId: _assignedMagUserId ?? existing?.assignedToUserId,
        assignedToName: existing?.assignedToName ?? _employeeName,
        assignedById: existing?.assignedById ?? user.uid,
        assignedByName: existing?.assignedByName ?? _employeeName,
        assignedByRole: existing?.assignedByRole ?? 'FSE',
        assignedAt: existing?.assignedAt ?? DateTime.now(),
        taskType: TaskType.siteVisit,
        status: existing?.status ?? TaskStatus.pending,
        createdAt: existing?.createdAt ?? DateTime.now(),
        createdById: existing?.createdById ?? user.uid,
        createdByRole: existing?.createdByRole ?? 'FSE',
        geoVerified: _latitude != null,
        clientName: _clientName.text.trim(),
        clientPhone: _contactNumber.text.trim(),
        clientWhatsapp: _whatsappNumber.text.trim(),
        plotSize: _plotSize.text.trim(),
        siteAddress: _siteAddress.text.trim(),
        siteLatitude: _latitude,
        siteLongitude: _longitude,
        siteLocationAccuracy: _locationAccuracy,
        constructionStage: _constructionStage,
        needsAnotherVisit: _needsAnotherVisit,
        nextVisitDate: _nextVisitDate,
        appInstalled: _appInstalled,
        meetingPerson: _meetingPerson,
        availabilityDate: _visitDate,
        notes: _notes.text.trim(),
      );
      if (existing == null) {
        await widget.tasksService.createTask(task);
      } else {
        await widget.tasksService.updateSiteVisit(task);
      }
      if (mounted) {
        if (!_isEditing) {
          _resetForNextSiteVisit();
        }
        if (!widget.inline || _isEditing) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Site visit updated successfully.'
                  : 'Site visit created successfully. The form is ready for another entry.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not ${_isEditing ? 'update' : 'create'} site visit: $error',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon));

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            elevation: 18,
            shadowColor: const Color(0x40155A46),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFFEFC), Color(0xFFF6FBF8)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFFE3EFE8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F155A46),
                    blurRadius: 32,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFDDF3E7),
                                    Color(0xFFF4FBF6),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFBFDCCA),
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _isEditing
                                    ? 'Edit Site Visit'
                                    : 'New Site Visit',
                                style: AppText.h2,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        InputDecorator(
                          decoration: _decoration(
                            'Employee',
                            Icons.badge_outlined,
                          ),
                          child: Text(
                            _loadingProfile
                                ? 'Loading…'
                                : '$_employeeName${_employeeId.isEmpty ? '' : ' ($_employeeId)'}',
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _assignedMagUserId,
                          decoration: _decoration(
                            'Assign MAG reviewer (optional)',
                            Icons.person_pin_outlined,
                          ),
                          items: _magReviewers
                              .map(
                                (reviewer) => DropdownMenuItem(
                                  value: reviewer['id'],
                                  child: Text(reviewer['name']!),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() {
                            _assignedMagUserId = value;
                          }),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _contactNumber,
                                keyboardType: TextInputType.phone,
                                decoration: _decoration(
                                  'Contact number (optional)',
                                  Icons.phone_outlined,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _whatsappNumber,
                                keyboardType: TextInputType.phone,
                                decoration: _decoration(
                                  'WhatsApp number (optional)',
                                  Icons.chat_outlined,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _clientName,
                                decoration: _decoration(
                                  'Name (optional)',
                                  Icons.person_outline,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _plotSize,
                                decoration: _decoration(
                                  'Plot size',
                                  Icons.square_foot_outlined,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _leadId,
                                readOnly: true,
                                decoration:
                                    _decoration(
                                      'Lead / project ID',
                                      Icons.folder_outlined,
                                    ).copyWith(
                                      helperText: 'Generated automatically',
                                      suffixIcon: const Tooltip(
                                        message: 'Auto-generated ID',
                                        child: Icon(Icons.auto_awesome),
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _constructionStage,
                                decoration: _decoration(
                                  'Construction stage',
                                  Icons.construction_outlined,
                                ),
                                items:
                                    const [
                                          'Planning',
                                          'Foundation',
                                          'Grey Structure',
                                          'Finishing',
                                          'Completed',
                                        ]
                                        .map(
                                          (stage) => DropdownMenuItem(
                                            value: stage,
                                            child: Text(stage),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (value) =>
                                    setState(() => _constructionStage = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _siteAddress,
                          decoration: _decoration(
                            'Site address (optional)',
                            Icons.location_city_outlined,
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickDate,
                                icon: const Icon(Icons.calendar_today_outlined),
                                label: Text(
                                  'Visit date: ${DateFormat('dd MMM yyyy').format(_visitDate)}',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _meetingPerson,
                                decoration: _decoration(
                                  'Meeting person',
                                  Icons.groups_outlined,
                                ),
                                items: const ['Guard', 'Thaikedar', 'Owner']
                                    .map(
                                      (person) => DropdownMenuItem(
                                        value: person,
                                        child: Text(person),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _meetingPerson = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile.adaptive(
                          title: const Text('Need another visit?'),
                          value: _needsAnotherVisit,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) => setState(() {
                            _needsAnotherVisit = value;
                            if (!value) _nextVisitDate = null;
                          }),
                        ),
                        if (_needsAnotherVisit) ...[
                          OutlinedButton.icon(
                            onPressed: _pickNextVisitDate,
                            icon: const Icon(Icons.event_repeat_outlined),
                            label: Text(
                              _nextVisitDate == null
                                  ? 'Select next visit date'
                                  : 'Next visit: ${DateFormat('dd MMM yyyy').format(_nextVisitDate!)}',
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        SwitchListTile.adaptive(
                          title: const Text('App installed'),
                          value: _appInstalled,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) =>
                              setState(() => _appInstalled = value),
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: _latitude == null
                                ? Colors.transparent
                                : const Color(0xFFEAF8EF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: OutlinedButton.icon(
                            onPressed: _capturingLocation
                                ? null
                                : _captureLocation,
                            icon: _capturingLocation
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    _latitude == null
                                        ? Icons.my_location
                                        : Icons.check_circle_outline,
                                  ),
                            label: Text(
                              _latitude == null
                                  ? 'Capture site location'
                                  : 'Location captured (${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)})',
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _notes,
                          decoration: _decoration(
                            'Remarks',
                            Icons.notes_outlined,
                          ),
                          maxLines: 6,
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          label: Text(
                            _saving
                                ? (_isEditing ? 'Saving…' : 'Submitting…')
                                : (_isEditing ? 'Save changes' : 'Submit'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

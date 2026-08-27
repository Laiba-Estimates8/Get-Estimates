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
  });

  final TasksService tasksService;
  final AttendanceService attendanceService;
  final FirebaseAuth auth;

  @override
  State<SiteVisitFormSheet> createState() => _SiteVisitFormSheetState();
}

class _SiteVisitFormSheetState extends State<SiteVisitFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _leadId = TextEditingController();
  final _clientName = TextEditingController();
  final _clientPhone = TextEditingController();
  final _siteAddress = TextEditingController();
  final _purpose = TextEditingController();
  final _time = TextEditingController();
  final _notes = TextEditingController();
  DateTime _visitDate = DateTime.now();
  String _employeeName = 'Loading employee profile…';
  String _employeeId = '';
  double? _latitude;
  double? _longitude;
  bool _loadingProfile = true;
  bool _capturingLocation = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _time.text = DateFormat('hh:mm a').format(DateTime.now());
    _loadProfile();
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
      _clientPhone,
      _siteAddress,
      _purpose,
      _time,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _visitDate = picked);
  }

  Future<void> _captureLocation() async {
    setState(() => _capturingLocation = true);
    try {
      final position = await widget.attendanceService.readCurrentLocation();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Site location captured.')));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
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
      await widget.tasksService.createTask(
        TaskModel(
          id: '',
          leadId: _leadId.text.trim(),
          assignedTo: user.uid,
          assignedToName: _employeeName,
          assignedById: user.uid,
          assignedByName: _employeeName,
          assignedByRole: 'FSE',
          assignedAt: DateTime.now(),
          taskType: TaskType.siteVisit,
          status: TaskStatus.pending,
          createdAt: DateTime.now(),
          createdById: user.uid,
          createdByRole: 'FSE',
          geoVerified: _latitude != null,
          clientName: _clientName.text.trim(),
          clientPhone: _clientPhone.text.trim(),
          siteAddress: _siteAddress.text.trim(),
          siteLatitude: _latitude,
          siteLongitude: _longitude,
          visitPurpose: _purpose.text.trim(),
          availabilityDate: _visitDate,
          availabilityFrom: _time.text.trim(),
          notes: _notes.text.trim(),
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Site visit created successfully.')),
        );
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create site visit: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon));

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('New Site Visit', style: AppText.h2),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    InputDecorator(
                      decoration: _decoration('Employee', Icons.badge_outlined),
                      child: Text(
                        _loadingProfile
                            ? 'Loading…'
                            : '$_employeeName${_employeeId.isEmpty ? '' : ' ($_employeeId)'}',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _clientName,
                            decoration: _decoration(
                              'Customer name',
                              Icons.person_outline,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _clientPhone,
                            decoration: _decoration(
                              'Customer phone',
                              Icons.phone_outlined,
                            ),
                            keyboardType: TextInputType.phone,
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
                            decoration: _decoration(
                              'Lead / project ID',
                              Icons.folder_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _purpose,
                            decoration: _decoration(
                              'Visit purpose',
                              Icons.flag_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _siteAddress,
                      decoration: _decoration(
                        'Site address',
                        Icons.location_city_outlined,
                      ),
                      maxLines: 2,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Site address is required'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(
                              DateFormat('dd MMM yyyy').format(_visitDate),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _time,
                            decoration: _decoration(
                              'Visit time',
                              Icons.schedule_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _capturingLocation ? null : _captureLocation,
                      icon: _capturingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(
                        _latitude == null
                            ? 'Capture current site location'
                            : 'Location captured (${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)})',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _notes,
                      decoration: _decoration(
                        'Notes / next action',
                        Icons.notes_outlined,
                      ),
                      maxLines: 3,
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
                          : const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Saving…' : 'Save Site Visit'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

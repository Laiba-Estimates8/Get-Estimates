import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/employee_profile_pdf_service.dart';
import 'package:office_suite/services/storage_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';

final _moneyFmt = NumberFormat('#,##0');
final _dayFmt = DateFormat('dd MMM yyyy');
final _timeFmt = DateFormat('hh:mm a');

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({
    super.key,
    required this.userId,
    required this.name,
    required this.role,
    required this.employeeId,
    this.overrideBaseSalary,
    this.canEdit = false,
    this.canEditJoinDate = false,
    this.isSelf = false,
  });

  final String userId;
  final String name;
  final String role;
  final String employeeId;
  final double? overrideBaseSalary;
  final bool canEdit;
  final bool canEditJoinDate;
  final bool isSelf;

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  DateTime _month = DateTime.now();

  bool get _allowEdit => widget.canEdit || widget.isSelf;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        toolbarHeight: 70,
        backgroundColor: const Color(0xFF123C32),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF123C32), Color(0xFF2F765F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Text(
                widget.name.trim().isEmpty
                    ? '?'
                    : widget.name.trim()[0].toUpperCase(),
                style: AppText.h3.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: AppText.h3.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Employee profile  •  ${widget.employeeId}',
                  style: AppText.label.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 7, 20, 13),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C2D25).withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33071712),
                        blurRadius: 16,
                        offset: Offset(0, 7),
                      ),
                    ],
                  ),
                  child: TabBar(
                    controller: _tab,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2410221C),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    labelColor: AppColors.primary,
                    unselectedLabelColor: Colors.white70,
                    dividerColor: Colors.transparent,
                    labelStyle: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    unselectedLabelStyle: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    tabs: const [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_outline_rounded, size: 17),
                            SizedBox(width: 7),
                            Text('Profile'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_available_outlined, size: 17),
                            SizedBox(width: 7),
                            Text('Attendance'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.insights_outlined, size: 17),
                            SizedBox(width: 7),
                            Text('Performance'),
                          ],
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
      body: TabBarView(
        controller: _tab,
        children: [
          _ProfileTab(
            userId: widget.userId,
            seedName: widget.name,
            role: widget.role,
            employeeId: widget.employeeId,
            allowEdit: _allowEdit,
            canEditSalary: widget.canEdit,
            canEditJoinDate: widget.canEditJoinDate,
            baseSalary: widget.overrideBaseSalary,
          ),
          _AttendanceTab(
            userId: widget.userId,
            month: _month,
            onMonthChanged: (m) => setState(() => _month = m),
          ),
          _PerformanceTab(
            userId: widget.userId,
            employeeId: widget.employeeId,
            role: widget.role,
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab({
    required this.userId,
    required this.seedName,
    required this.role,
    required this.employeeId,
    required this.allowEdit,
    required this.canEditSalary,
    required this.canEditJoinDate,
    this.baseSalary,
  });

  final String userId;
  final String seedName;
  final String role;
  final String employeeId;
  final bool allowEdit;
  final bool canEditSalary;
  final bool canEditJoinDate;
  final double? baseSalary;

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final UserManagementService _userService = UserManagementService();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _cnic = TextEditingController();
  final _address = TextEditingController();
  final _dob = TextEditingController();
  final _bankName = TextEditingController();
  final _accountNumber = TextEditingController();
  final _employeeId = TextEditingController();
  final _salary = TextEditingController();
  bool _editMode = false;
  bool _saving = false;
  bool _photoLoading = false;
  bool _exportingPdf = false;
  String? _photoUrl;

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _cnic.dispose();
    _address.dispose();
    _dob.dispose();
    _bankName.dispose();
    _accountNumber.dispose();
    _employeeId.dispose();
    _salary.dispose();
    super.dispose();
  }

  void _fill(Map<String, dynamic> d) {
    if (_editMode) return;
    _fullName.text = ((d['fullName'] as String?)?.trim().isNotEmpty ?? false)
        ? (d['fullName'] as String).trim()
        : ((d['name'] as String?)?.trim().isNotEmpty ?? false)
        ? (d['name'] as String).trim()
        : widget.seedName;
    _phone.text = _formatPakistanPhone((d['phone'] as String?) ?? '');
    _cnic.text = _formatCnic(d['cnic']);
    _address.text = (d['address'] as String?) ?? '';
    _bankName.text = _firstProfileText(d, ['bankName', 'bank', 'bankTitle']);
    _accountNumber.text = _firstProfileText(d, [
      'accountNumber',
      'accountNo',
      'iban',
    ]);
    _employeeId.text =
        (d['employeeId'] as String?)?.trim() ?? widget.employeeId;
    final dob =
        _asDate(d['dateOfBirth']) ??
        _asDate(d['dob']) ??
        _asDate(d['birthday']);
    _dob.text = dob == null ? '' : DateFormat('yyyy-MM-dd').format(dob);
    final salary =
        (d['baseSalary'] as num?)?.toDouble() ?? widget.baseSalary ?? 0;
    _salary.text = salary.toStringAsFixed(0);
    _photoUrl = d['photoUrl'] as String?;
  }

  Future<void> _uploadPhoto() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null ||
        result.files.isEmpty ||
        result.files.first.bytes == null) {
      return;
    }

    setState(() => _photoLoading = true);
    try {
      final url = await StorageService().uploadFile(
        path: 'profile_photos/${widget.userId}.jpg',
        bytes: result.files.first.bytes!,
        mimeType: 'image/jpeg',
      );
      await UserManagementService().updateUserProfile(widget.userId, {
        'photoUrl': url,
      });
      if (!mounted) return;
      setState(() => _photoUrl = url);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Photo upload failed: $e')));
    } finally {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'fullName': _fullName.text.trim(),
        'name': _fullName.text.trim(),
        'phone': _normalizePakistanPhone(_phone.text),
        'cnic': _formatCnic(_cnic.text),
        'address': _address.text.trim(),
        'bankName': _bankName.text.trim(),
        'accountNumber': _accountNumber.text.trim(),
      };
      final dob = _dob.text.trim();
      if (dob.isNotEmpty) {
        final parsed = DateTime.tryParse(dob);
        if (parsed != null) {
          payload['dateOfBirth'] = parsed;
          payload['dob'] = parsed;
          payload['birthday'] = parsed;
        }
      } else {
        payload['dateOfBirth'] = FieldValue.delete();
        payload['dob'] = FieldValue.delete();
        payload['birthday'] = FieldValue.delete();
      }
      if (widget.canEditSalary) {
        payload['baseSalary'] = double.tryParse(_salary.text.trim()) ?? 0.0;
        final editedEmployeeId = _employeeId.text.trim().toUpperCase();
        payload['employeeId'] =
            looksLikeGeneratedOfficeEmployeeId(editedEmployeeId, widget.role)
            ? editedEmployeeId
            : generateEmployeeId(widget.role);
      }
      await UserManagementService().updateUserProfile(widget.userId, payload);
      if (!mounted) return;
      setState(() => _editMode = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _exportProfilePdf({
    required Map<String, dynamic> data,
    required String profileName,
    required DateTime? joined,
    required double salary,
    required bool isActive,
    required int completedFields,
    required int totalFields,
  }) async {
    setState(() => _exportingPdf = true);
    try {
      await const EmployeeProfilePdfService().download(
        EmployeeProfilePdfData(
          name: profileName,
          employeeId: _textOrDash(data['employeeId']).isEmpty
              ? widget.employeeId
              : _textOrDash(data['employeeId']),
          role: widget.role,
          email: _textOrDash(data['email']),
          phone: _formatPakistanPhone(data['phone']),
          cnic: _formatCnic(data['cnic']),
          address: _textOrDash(data['address']),
          bankName: _firstProfileText(data, ['bankName', 'bank', 'bankTitle']),
          accountNumber: _firstProfileText(data, [
            'accountNumber',
            'accountNo',
            'iban',
          ]),
          dateOfBirth: _formatDob(
            _asDate(data['dateOfBirth']) ??
                _asDate(data['dob']) ??
                _asDate(data['birthday']),
          ),
          joinedDate: _formatDob(joined),
          baseSalary: salary,
          status: isActive ? 'Active' : 'Inactive',
          completedFields: completedFields,
          totalFields: totalFields,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile PDF is ready to export')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userService.watchUser(widget.userId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final d = snap.data?.data() ?? <String, dynamic>{};
        _fill(d);

        final profileName =
            ((d['fullName'] as String?)?.trim().isNotEmpty ?? false)
            ? (d['fullName'] as String).trim()
            : ((d['name'] as String?)?.trim().isNotEmpty ?? false)
            ? (d['name'] as String).trim()
            : widget.seedName;
        final employmentName = _employmentNameOrDash(
          data: d,
          fallbackName: profileName,
          employeeId: widget.employeeId,
        );
        final joined = _asDate(d['joinedAt']) ?? _asDate(d['createdAt']);
        final salary =
            (d['baseSalary'] as num?)?.toDouble() ?? widget.baseSalary ?? 0;
        final isActive = d['isActive'] as bool? ?? true;
        final profileFields = <Object?>[
          d['phone'],
          d['email'],
          d['cnic'],
          d['address'],
          _firstProfileText(d, ['bankName', 'bank', 'bankTitle']),
          _firstProfileText(d, ['accountNumber', 'accountNo', 'iban']),
          _asDate(d['dateOfBirth']) ??
              _asDate(d['dob']) ??
              _asDate(d['birthday']),
        ];
        final completedFields = profileFields
            .where(
              (value) =>
                  value != null &&
                  (value is! String || value.trim().isNotEmpty),
            )
            .length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroCard(
                name: profileName,
                role: widget.role,
                isActive: isActive,
                photoUrl: _photoUrl,
                photoLoading: _photoLoading,
                onTapPhoto: widget.allowEdit ? _uploadPhoto : null,
                employeeId: widget.employeeId,
                completedFields: completedFields,
                totalFields: profileFields.length,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _exportingPdf
                          ? null
                          : () => _exportProfilePdf(
                              data: d,
                              profileName: profileName,
                              joined: joined,
                              salary: salary,
                              isActive: isActive,
                              completedFields: completedFields,
                              totalFields: profileFields.length,
                            ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                      ),
                      icon: _exportingPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                      label: Text(
                        _exportingPdf ? 'Exporting...' : 'Export PDF',
                      ),
                    ),
                    if (widget.allowEdit)
                      FilledButton.tonalIcon(
                        onPressed: _editMode
                            ? null
                            : () => setState(() => _editMode = true),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit profile'),
                      ),
                  ],
                ),
              ),
              if (_editMode) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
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
                        label: Text(_saving ? 'Saving...' : 'Save'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => setState(() => _editMode = false),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Contact Details',
                icon: Icons.contact_phone_outlined,
                child: _editMode
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _EditInput(
                            ctrl: _fullName,
                            label: 'Full Name',
                            icon: Icons.person_outline,
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _phone,
                            label: 'Phone',
                            icon: Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            hintText: '+92 300 123 4567',
                            inputFormatters: const [
                              _PakistanPhoneInputFormatter(),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _cnic,
                            label: 'CNIC',
                            icon: Icons.badge_outlined,
                            keyboard: TextInputType.number,
                            hintText: '12345-1234567-1',
                            inputFormatters: const [_CnicInputFormatter()],
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _address,
                            label: 'Address',
                            icon: Icons.home_outlined,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _bankName,
                            label: 'Bank Name',
                            icon: Icons.account_balance_outlined,
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _accountNumber,
                            label: 'Account Number',
                            icon: Icons.credit_card_outlined,
                            keyboard: TextInputType.text,
                          ),
                          const SizedBox(height: 10),
                          _EditInput(
                            ctrl: _dob,
                            label: 'Date of Birth',
                            icon: Icons.cake_outlined,
                            hintText: 'YYYY-MM-DD',
                            onTap: () async {
                              FocusScope.of(context).unfocus();
                              final current =
                                  DateTime.tryParse(_dob.text.trim()) ??
                                  DateTime.now();
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: current,
                                firstDate: DateTime(1950),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setState(() {
                                  _dob.text = DateFormat(
                                    'yyyy-MM-dd',
                                  ).format(picked);
                                });
                              }
                            },
                            readOnly: true,
                          ),
                        ],
                      )
                    : _DetailsGrid(
                        children: [
                          _InfoRow(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: _textOrDash(
                              _formatPakistanPhone(d['phone']),
                            ),
                          ),
                          _InfoRow(
                            icon: Icons.email_outlined,
                            label: 'Login Email',
                            value: _textOrDash(d['email']),
                          ),
                          _InfoRow(
                            icon: Icons.badge_outlined,
                            label: 'CNIC',
                            value: _textOrDash(_formatCnic(d['cnic'])),
                          ),
                          _InfoRow(
                            icon: Icons.home_outlined,
                            label: 'Address',
                            value: _textOrDash(d['address']),
                          ),
                          _InfoRow(
                            icon: Icons.account_balance_outlined,
                            label: 'Bank Name',
                            value: _textOrDash(
                              _firstProfileText(d, [
                                'bankName',
                                'bank',
                                'bankTitle',
                              ]),
                            ),
                          ),
                          _InfoRow(
                            icon: Icons.credit_card_outlined,
                            label: 'Account Number',
                            value: _textOrDash(
                              _firstProfileText(d, [
                                'accountNumber',
                                'accountNo',
                                'iban',
                              ]),
                            ),
                          ),
                          _InfoRow(
                            icon: Icons.cake_outlined,
                            label: 'Date of Birth',
                            value: _textOrDash(
                              _formatDob(
                                _asDate(d['dateOfBirth']) ??
                                    _asDate(d['dob']) ??
                                    _asDate(d['birthday']),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Employment Details',
                icon: Icons.work_outline,
                child: _DetailsGrid(
                  children: [
                    _InfoRow(
                      icon: Icons.person_outline,
                      label: 'Employee Name',
                      value: employmentName,
                    ),
                    if (_editMode && widget.canEditSalary)
                      _EditInput(
                        ctrl: _employeeId,
                        label: 'Employee ID',
                        icon: Icons.badge_outlined,
                        keyboard: TextInputType.text,
                      )
                    else
                      _InfoRow(
                        icon: Icons.badge_outlined,
                        label: 'Employee ID',
                        value: _textOrDash(d['employeeId']),
                      ),
                    _RolesPanel(
                      userId: widget.userId,
                      roles: userRolesFromDoc(d).isNotEmpty
                          ? userRolesFromDoc(d)
                          : <String>[widget.role.trim().toLowerCase()],
                      primaryRole:
                          ((d['role'] as String?)?.trim().toLowerCase() ??
                                  widget.role.trim().toLowerCase())
                              .replaceAll(' ', ''),
                      // Only SA / HR / OM / Admin viewers (canEditSalary mirrors
                      // the parent's canEdit) may reassign roles. Self-view
                      // never grants role-editing.
                      canEdit: widget.canEditSalary,
                    ),
                    _JoinedDatePanel(
                      userId: widget.userId,
                      joined: joined,
                      canEdit: widget.canEditJoinDate,
                    ),
                    if (_editMode && widget.canEditSalary)
                      _EditInput(
                        ctrl: _salary,
                        label: 'Base Salary (PKR)',
                        icon: Icons.payments_outlined,
                        keyboard: TextInputType.number,
                      )
                    else
                      _InfoRow(
                        icon: Icons.payments_outlined,
                        label: 'Base Salary',
                        value: 'PKR ${_moneyFmt.format(salary)}',
                      ),
                    _InfoRow(
                      icon: isActive
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      label: 'Status',
                      value: isActive ? 'Active' : 'Inactive',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.name,
    required this.role,
    required this.isActive,
    required this.photoUrl,
    required this.photoLoading,
    required this.employeeId,
    required this.completedFields,
    required this.totalFields,
    this.onTapPhoto,
  });

  final String name;
  final String role;
  final bool isActive;
  final String? photoUrl;
  final bool photoLoading;
  final String employeeId;
  final int completedFields;
  final int totalFields;
  final VoidCallback? onTapPhoto;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    final completion = totalFields == 0 ? 0.0 : completedFields / totalFields;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123C32), Color(0xFF2F765F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A123C32),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          GestureDetector(
            onTap: onTapPhoto,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  backgroundImage: photoUrl != null
                      ? NetworkImage(photoUrl!)
                      : null,
                  child: photoUrl == null
                      ? Text(
                          initials,
                          style: AppText.h2.copyWith(color: Colors.white),
                        )
                      : null,
                ),
                if (photoLoading)
                  const Positioned.fill(
                    child: CircleAvatar(
                      backgroundColor: Colors.black45,
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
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
                Text(name, style: AppText.h2.copyWith(color: Colors.white)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroBadge(icon: Icons.work_outline, label: role),
                    _HeroBadge(icon: Icons.badge_outlined, label: employeeId),
                  ],
                ),
                if (onTapPhoto != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Tap photo to change',
                    style: AppText.label.copyWith(color: Colors.white70),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: 190,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? Icons.check_circle : Icons.cancel_outlined,
                        size: 16,
                        color: isActive
                            ? const Color(0xFF9EE6C4)
                            : const Color(0xFFFFB4B4),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isActive ? 'Active employee' : 'Inactive employee',
                        style: AppText.label.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Text(
                      'Profile completion',
                      style: AppText.label.copyWith(color: Colors.white70),
                    ),
                    const Spacer(),
                    Text(
                      '${(completion * 100).round()}%',
                      style: AppText.body.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: completion,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF9EE6C4)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$completedFields of $totalFields essential details',
                  style: AppText.label.copyWith(color: Colors.white60),
                ),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 5),
          Text(label, style: AppText.label.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({
    required this.userId,
    required this.month,
    required this.onMonthChanged,
  });

  final String userId;
  final DateTime month;
  final void Function(DateTime) onMonthChanged;

  @override
  Widget build(BuildContext context) {
    // IMPORTANT: Do not query by userId + checkIn range here.
    // That requires a composite index and fails silently in UI if unhandled.
    // Instead: stream by userId only, then filter by month in Dart.
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: AttendanceService().streamMonth(userId, month),
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(14),
            child: _SectionCard(
              title: 'Attendance',
              icon: Icons.calendar_month_outlined,
              child: Text(
                'Could not load attendance right now.\n${snap.error}',
                style: AppText.bodySmall,
              ),
            ),
          );
        }

        final docs = snap.data ?? const [];
        // Records (raw maps) are still used by calendar + summary.
        final records = docs.map((d) => d.data()).toList();

        // Daily Logs: use 1 display row per day (latest/open record),
        // consistently sorted newest → oldest. This matches attachment 1.
        final models = docs.map(AttendanceModel.fromFirestore).toList();
        models.sort((a, b) => b.checkIn.compareTo(a.checkIn));

        final byDay = <String, List<AttendanceModel>>{};
        for (final m in models) {
          final key = '${m.checkIn.year}-${m.checkIn.month}-${m.checkIn.day}';
          (byDay[key] ??= <AttendanceModel>[]).add(m);
        }

        AttendanceModel? pickDisplay(List<AttendanceModel> day) {
          if (day.isEmpty) return null;
          // Prefer open (OnDuty) record if it's still within shift window.
          for (final r in day) {
            final open =
                r.checkOut == null && r.status == AttendanceStatus.onDuty;
            if (!open) continue;
            final expired =
                DateTime.now().difference(r.checkIn) >=
                const Duration(hours: 9);
            if (!expired) return r;
          }
          // Otherwise latest record for the day (already sorted desc overall).
          day.sort((a, b) => b.checkIn.compareTo(a.checkIn));
          return day.first;
        }

        final daily = <AttendanceModel>[];
        for (final day in byDay.values) {
          final d = pickDisplay(day);
          if (d != null) daily.add(d);
        }
        daily.sort((a, b) => b.checkIn.compareTo(a.checkIn));

        // `daily` is used for the "Daily Logs" card only.
        int present = 0;
        int absent = 0;
        int leave = 0;
        final byDayStatus = <int, String>{};
        final sortedRecords = [...records];
        sortedRecords.sort((a, b) {
          final ad = _attendanceRecordDate(a);
          final bd = _attendanceRecordDate(b);
          if (ad == null || bd == null) return 0;
          return ad.compareTo(bd);
        });
        for (final r in sortedRecords) {
          final dt = _attendanceRecordDate(r);
          if (dt == null) continue;
          if (dt.month != month.month || dt.year != month.year) continue;
          final s = _normalizeProfileAttendanceStatus(r['status']);
          if (s == null) continue;
          final current = byDayStatus[dt.day];
          if (current == null ||
              _profileAttendancePriority(s) >=
                  _profileAttendancePriority(current)) {
            byDayStatus[dt.day] = s;
          }
        }
        final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
        final cutoff = payrollAttendanceCutoffDateForMonth(month);
        final inferenceEnd =
            cutoff.isAfter(DateTime(month.year, month.month, daysInMonth))
            ? DateTime(month.year, month.month, daysInMonth)
            : cutoff;
        if (!inferenceEnd.isBefore(DateTime(month.year, month.month))) {
          for (
            var date = DateTime(month.year, month.month);
            !date.isAfter(inferenceEnd);
            date = date.add(const Duration(days: 1))
          ) {
            if (PakistanCalendar.isOfficialOffDay(date)) continue;
            byDayStatus.putIfAbsent(date.day, () => 'absent');
          }
        }
        for (final status in byDayStatus.values) {
          if (status == 'absent') absent++;
          if (status == 'leave') leave++;
          if (status == 'present') present++;
        }
        final firstWeekday = DateTime(
          month.year,
          month.month,
          1,
        ).weekday; // 1 = Monday

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _MonthBar(month: month, onMonthChanged: onMonthChanged),
              const SizedBox(height: 12),
              _SectionCard(
                title: DateFormat('MMMM yyyy').format(month),
                icon: Icons.calendar_month_outlined,
                trailing: Text('View only', style: AppText.label),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children:
                          ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                              .map(
                                (d) => Expanded(
                                  child: Center(
                                    child: Text(
                                      d,
                                      style: AppText.label.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: (firstWeekday - 1) + daysInMonth,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                            childAspectRatio: 1.1,
                          ),
                      itemBuilder: (_, i) {
                        if (i < firstWeekday - 1) {
                          return const SizedBox.shrink();
                        }
                        final day = i - (firstWeekday - 1) + 1;
                        final date = DateTime(month.year, month.month, day);
                        final isOffDay = PakistanCalendar.isOfficialOffDay(
                          date,
                        );
                        final status = byDayStatus[day] ?? 'none';
                        final bg = isOffDay
                            ? const Color(0xFF9E9E9E).withValues(alpha: 0.25)
                            : switch (status) {
                                'present' => const Color(
                                  0xFF2E7D32,
                                ).withValues(alpha: 0.20),
                                'absent' => const Color(
                                  0xFFC62828,
                                ).withValues(alpha: 0.20),
                                'leave' => const Color(
                                  0xFF1565C0,
                                ).withValues(alpha: 0.22),
                                _ => AppColors.background,
                              };
                        final fg = isOffDay
                            ? const Color(0xFF616161)
                            : switch (status) {
                                'present' => const Color(0xFF2E7D32),
                                'absent' => const Color(0xFFC62828),
                                'leave' => const Color(0xFF1565C0),
                                _ => AppColors.textHint,
                              };
                        return Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '$day',
                            style: AppText.label.copyWith(color: fg),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: const [
                        _LegendDot(label: 'Off Day', color: Color(0xFF9E9E9E)),
                        _LegendDot(label: 'Present', color: Color(0xFF2E7D32)),
                        _LegendDot(label: 'Absent', color: Color(0xFFC62828)),
                        _LegendDot(label: 'Leave', color: Color(0xFF1565C0)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Present: $present  •  Absent: $absent  •  Leave: $leave',
                      style: AppText.label,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Daily Logs',
                icon: Icons.schedule_outlined,
                child: daily.isEmpty
                    ? Text(
                        'No attendance records for this month.',
                        style: AppText.bodySmall,
                      )
                    : Column(
                        children: daily.map((r) {
                          final checkIn = r.checkIn;
                          final checkOut = r.checkOut;
                          final status = (r.status).toUpperCase();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _dayFmt.format(checkIn),
                                    style: AppText.bodySmall,
                                  ),
                                ),
                                Text(
                                  _timeFmt.format(checkIn),
                                  style: AppText.bodySmall,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  checkOut != null
                                      ? _timeFmt.format(checkOut)
                                      : '—',
                                  style: AppText.bodySmall,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  status,
                                  style: AppText.label.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.label),
      ],
    );
  }
}

class _PerformanceTab extends StatelessWidget {
  const _PerformanceTab({
    required this.userId,
    required this.employeeId,
    required this.role,
  });
  final String userId;
  final String employeeId;
  final String role;

  bool get _showLeads {
    final r = role.toLowerCase();
    return r == 'fse' || r == 'salesmanager' || r == 'mag' || r == 'magmanager';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('tasks')
                .where('assignedTo', isEqualTo: userId)
                .snapshots(),
            builder: (context, snap) {
              final tasks = snap.data?.docs.map((d) => d.data()).toList() ?? [];
              int done = 0;
              int inProgress = 0;
              int pending = 0;
              for (final t in tasks) {
                final s = (t['status'] as String? ?? '')
                    .toLowerCase()
                    .replaceAll(' ', '');
                if (s == 'completed') done++;
                if (s == 'inprogress') inProgress++;
                if (s == 'pending') pending++;
              }
              return _SectionCard(
                title: 'Task Performance',
                icon: Icons.task_alt_outlined,
                child: Row(
                  children: [
                    _MiniStat(
                      label: 'Completed',
                      value: '$done',
                      color: AppColors.success,
                    ),
                    _MiniStat(
                      label: 'In Progress',
                      value: '$inProgress',
                      color: AppColors.info,
                    ),
                    _MiniStat(
                      label: 'Pending',
                      value: '$pending',
                      color: AppColors.warning,
                    ),
                  ],
                ),
              );
            },
          ),
          if (_showLeads) ...[
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('leads')
                  .where('assignedTo', isEqualTo: userId)
                  .snapshots(),
              builder: (context, snap) {
                final leads =
                    snap.data?.docs.map((d) => d.data()).toList() ?? [];
                int won = 0;
                int junk = 0;
                for (final l in leads) {
                  final s = (l['status'] as String? ?? '')
                      .toLowerCase()
                      .replaceAll(' ', '');
                  if (s == 'ordergenerated') won++;
                  if (s == 'junklead') junk++;
                }
                return _SectionCard(
                  title: 'Leads Performance',
                  icon: Icons.trending_up_outlined,
                  child: Row(
                    children: [
                      _MiniStat(
                        label: 'Total Leads',
                        value: '${leads.length}',
                        color: AppColors.info,
                      ),
                      _MiniStat(
                        label: 'Won',
                        value: '$won',
                        color: AppColors.success,
                      ),
                      _MiniStat(
                        label: 'Junk',
                        value: '$junk',
                        color: AppColors.error,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({required this.month, required this.onMonthChanged});
  final DateTime month;
  final void Function(DateTime) onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Month: ${DateFormat('MMMM yyyy').format(month)}',
          style: AppText.h3,
        ),
        const Spacer(),
        IconButton(
          onPressed: () =>
              onMonthChanged(DateTime(month.year, month.month - 1)),
          icon: const Icon(Icons.chevron_left),
        ),
        IconButton(
          onPressed: () =>
              onMonthChanged(DateTime(month.year, month.month + 1)),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1E9E5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A102A22),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Text(title, style: AppText.h3),
                const Spacer(),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFE8EEEB)),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 2 : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - (gap * (columns - 1))) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppText.h2.copyWith(color: color)),
          Text(label, style: AppText.label, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _EditInput extends StatelessWidget {
  const _EditInput({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.keyboard,
    this.maxLines = 1,
    this.hintText,
    this.onTap,
    this.readOnly = false,
    this.inputFormatters,
  });

  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final TextInputType? keyboard;
  final int maxLines;
  final String? hintText;
  final VoidCallback? onTap;
  final bool readOnly;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      maxLines: maxLines,
      readOnly: readOnly,
      onTap: onTap,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon, size: 18),
      ),
    );
  }
}

class _PakistanPhoneInputFormatter extends TextInputFormatter {
  const _PakistanPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = _formatPakistanPhone(newValue.text, forcePrefix: true);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _CnicInputFormatter extends TextInputFormatter {
  const _CnicInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = _formatCnic(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

String _normalizePakistanPhone(String value) {
  final digits = _pakistanLocalDigits(value);
  if (digits.isEmpty) return '';
  return _formatPakistanPhone(digits, forcePrefix: true);
}

String _formatPakistanPhone(Object? value, {bool forcePrefix = false}) {
  final digits = _pakistanLocalDigits(value?.toString() ?? '');
  if (digits.isEmpty) return forcePrefix ? '+92 ' : '';

  final groups = <String>[];
  final firstEnd = digits.length < 3 ? digits.length : 3;
  groups.add(digits.substring(0, firstEnd));
  if (digits.length > 3) {
    final secondEnd = digits.length < 6 ? digits.length : 6;
    groups.add(digits.substring(3, secondEnd));
  }
  if (digits.length > 6) {
    final thirdEnd = digits.length < 10 ? digits.length : 10;
    groups.add(digits.substring(6, thirdEnd));
  }
  return '+92 ${groups.where((group) => group.isNotEmpty).join(' ')}';
}

String _pakistanLocalDigits(String value) {
  var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0092')) {
    digits = digits.substring(4);
  } else if (digits.startsWith('92')) {
    digits = digits.substring(2);
  }
  digits = digits.replaceFirst(RegExp(r'^0+'), '');
  if (digits.length > 10) {
    digits = digits.substring(0, 10);
  }
  return digits;
}

String _formatCnic(Object? value) {
  final digits = (value?.toString() ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  final limited = digits.length > 13 ? digits.substring(0, 13) : digits;
  if (limited.length <= 5) return limited;
  if (limited.length <= 12) {
    return '${limited.substring(0, 5)}-${limited.substring(5)}';
  }
  return '${limited.substring(0, 5)}-${limited.substring(5, 12)}-${limited.substring(12)}';
}

String _formatDob(DateTime? date) {
  if (date == null) return '';
  return DateFormat('dd MMM yyyy').format(date);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final missing = value.trim().isEmpty;
    final labelStyle = AppText.label.copyWith(
      color: AppColors.textSecondary,
      letterSpacing: 0.2,
    );
    final valueStyle = AppText.body.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: missing ? const Color(0xFFFFFBF2) : const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: missing ? const Color(0xFFF3D7A0) : const Color(0xFFE4EAE7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.max,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: missing
                  ? const Color(0xFFFFF0D2)
                  : const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 16,
              color: missing ? const Color(0xFFAD6B00) : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  style: labelStyle,
                  textAlign: TextAlign.left,
                ),
                const SizedBox(height: 2),
                Text(
                  missing ? 'Not provided' : value,
                  style: valueStyle.copyWith(
                    color: missing
                        ? const Color(0xFF9A6508)
                        : AppColors.textPrimary,
                    fontWeight: missing ? FontWeight.w600 : FontWeight.w700,
                  ),
                  textAlign: TextAlign.left,
                  softWrap: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Available office-suite roles, in the same order the create-user form
/// presents them. Kept here (rather than imported from create_user_screen)
/// so the profile screen has no dependency on the SA-only screen.
const List<({String value, String label})> _kProfileRoleOptions = [
  (value: 'superadmin', label: 'Super Admin'),
  (value: 'cto', label: 'Chief Technology Officer (CTO)'),
  (value: 'operationsmanager', label: 'Admin / Operations Manager'),
  (value: 'mag', label: 'Market Analysis & Growth'),
  (value: 'salesmanager', label: 'Sales Manager'),
  (value: 'fse', label: 'Field Sales Executive (FSE)'),
  (value: 'qc', label: 'Quality Control (QC)'),
  (value: 'vettingofficer', label: 'Vetting Officer'),
  (value: 'cx', label: 'Customer Experience (CX)'),
  (value: 'hr', label: 'Human Resources (HR)'),
  (value: 'financeaccounts', label: 'Finance & Accounts'),
  (value: 'technologydevelopment', label: 'Technology Development'),
];

class _JoinedDatePanel extends StatelessWidget {
  const _JoinedDatePanel({
    required this.userId,
    required this.joined,
    required this.canEdit,
  });

  final String userId;
  final DateTime? joined;
  final bool canEdit;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final firstDate = DateTime(2000);
    final lastDate = DateTime(now.year + 2, 12, 31);
    var initialDate = joined ?? now;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Select joining date',
    );
    if (picked == null) return;

    final normalized = DateTime(picked.year, picked.month, picked.day);
    try {
      await UserManagementService().updateUserProfile(userId, {
        'joinedAt': Timestamp.fromDate(normalized),
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Joining date updated to ${_dayFmt.format(normalized)}',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update joining date: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppText.label.copyWith(
      color: AppColors.textSecondary,
      letterSpacing: 0.2,
    );
    final value = joined != null ? _dayFmt.format(joined!) : 'Not provided';

    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4EAE7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('JOINED', style: labelStyle)),
                    if (canEdit)
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => _pickDate(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Edit',
                                style: AppText.label.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppText.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RolesPanel extends StatelessWidget {
  const _RolesPanel({
    required this.userId,
    required this.roles,
    required this.primaryRole,
    required this.canEdit,
  });

  final String userId;
  final List<String> roles;
  final String primaryRole;
  final bool canEdit;

  Future<void> _openEditor(BuildContext context) async {
    final result = await showDialog<({String primary, List<String> roles})>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          _ManageRolesDialog(initialRoles: roles, initialPrimary: primaryRole),
    );
    if (result == null) return;
    try {
      await UserManagementService().updateUserProfile(userId, {
        'role': result.primary,
        'roles': result.roles,
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Roles updated (${result.roles.length} '
            'role${result.roles.length == 1 ? '' : 's'})',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update roles: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppText.label.copyWith(
      color: AppColors.textSecondary,
      letterSpacing: 0.2,
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4EAE7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('DEPARTMENTS / ROLES', style: labelStyle),
                    ),
                    if (canEdit)
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => _openEditor(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Manage',
                                style: AppText.label.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: roles.map((r) {
                    final isPrimary = r == primaryRole;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? const Color(0xFFFFF7E0)
                            : AppColors.surfaceHover,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isPrimary
                              ? const Color(0xFFE2B53A)
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isPrimary) ...[
                            const Icon(
                              Icons.star,
                              size: 12,
                              color: Color(0xFFB07A07),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            officeRoleDisplayName(r),
                            style: AppText.label.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageRolesDialog extends StatefulWidget {
  const _ManageRolesDialog({
    required this.initialRoles,
    required this.initialPrimary,
  });

  final List<String> initialRoles;
  final String initialPrimary;

  @override
  State<_ManageRolesDialog> createState() => _ManageRolesDialogState();
}

class _ManageRolesDialogState extends State<_ManageRolesDialog> {
  late final Set<String> _selected;
  late String _primary;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialRoles
        .map((r) => r.trim().toLowerCase())
        .where((r) => r.isNotEmpty)
        .toSet();
    _primary = widget.initialPrimary.trim().toLowerCase();
    if (!_selected.contains(_primary) && _selected.isNotEmpty) {
      _primary = _selected.first;
    }
  }

  void _toggle(String role) {
    setState(() {
      if (_selected.contains(role)) {
        if (_selected.length == 1) return; // must keep at least one
        _selected.remove(role);
        if (_primary == role) {
          _primary = _selected.first;
        }
      } else {
        _selected.add(role);
        if (_selected.length == 1) _primary = role;
      }
    });
  }

  void _setPrimary(String role) {
    setState(() {
      if (!_selected.contains(role)) _selected.add(role);
      _primary = role;
    });
  }

  Future<void> _save() async {
    if (_selected.isEmpty) return;
    setState(() => _saving = true);
    final orderedRoles = <String>[
      _primary,
      ..._selected.where((r) => r != _primary),
    ];
    Navigator.of(context).pop((primary: _primary, roles: orderedRoles));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.groups_outlined, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(child: Text('Manage Roles')),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tap a chip to add / remove a role. Tap the star inside a '
                'selected chip to set it as the primary — that role drives the '
                'employee\'s home dashboard.',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kProfileRoleOptions.map((opt) {
                  final selected = _selected.contains(opt.value);
                  final isPrimary = selected && _primary == opt.value;
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _toggle(opt.value),
                    onLongPress: selected ? () => _setPrimary(opt.value) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? const Color(0xFFFFF3CD)
                            : selected
                            ? AppColors.primary.withValues(alpha: 0.10)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isPrimary
                              ? const Color(0xFFE2B53A)
                              : selected
                              ? AppColors.primary
                              : AppColors.border,
                          width: isPrimary ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selected)
                            GestureDetector(
                              onTap: () => _setPrimary(opt.value),
                              child: Icon(
                                isPrimary
                                    ? Icons.star
                                    : Icons.star_border_outlined,
                                size: 16,
                                color: isPrimary
                                    ? const Color(0xFFB07A07)
                                    : AppColors.textHint,
                              ),
                            ),
                          if (selected) const SizedBox(width: 6),
                          Text(
                            opt.label,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.infoSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selected.isEmpty
                            ? 'Pick at least one role.'
                            : 'Primary: ${officeRoleDisplayName(_primary)}'
                                  ' • ${_selected.length} total',
                        style: AppText.label.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: (_selected.isEmpty || _saving) ? null : _save,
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
          label: Text(_saving ? 'Saving…' : 'Save Roles'),
        ),
      ],
    );
  }
}

String _firstProfileText(Map<String, dynamic> data, List<String> fieldNames) {
  for (final fieldName in fieldNames) {
    final text = data[fieldName]?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
  }
  return '';
}

String _textOrDash(dynamic value) {
  final text = (value as String?)?.trim() ?? '';
  return text;
}

DateTime? _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

DateTime? _attendanceRecordDate(Map<String, dynamic> data) {
  return _asDate(data['checkIn']) ??
      _asDate(data['date']) ??
      _asDate(data['attendanceDate']);
}

String? _normalizeProfileAttendanceStatus(dynamic raw) {
  final value = (raw ?? '').toString().trim().toLowerCase().replaceAll(
    RegExp(r'[\s_-]+'),
    '',
  );
  if (value.isEmpty) return null;
  if (value == 'present' ||
      value == 'onduty' ||
      value == 'checkedin' ||
      value == 'checkedout' ||
      value == 'completed' ||
      value == 'late' ||
      value == 'latearrival') {
    return 'present';
  }
  if (value == 'absent') return 'absent';
  if (value == 'leave' || value == 'onleave') return 'leave';
  return null;
}

int _profileAttendancePriority(String status) {
  switch (status) {
    case 'absent':
      return 0;
    case 'present':
      return 1;
    case 'leave':
      return 2;
    default:
      return -1;
  }
}

String _employmentNameOrDash({
  required Map<String, dynamic> data,
  required String fallbackName,
  required String employeeId,
}) {
  final fullName = (data['fullName'] as String?)?.trim() ?? '';
  final employeeName = (data['employeeName'] as String?)?.trim() ?? '';
  final name = (data['name'] as String?)?.trim() ?? '';
  final fallback = fallbackName.trim();
  final id = employeeId.trim().toLowerCase();

  for (final candidate in [fullName, employeeName, name, fallback]) {
    if (candidate.isEmpty) continue;
    if (candidate.toLowerCase() == id) continue;
    return candidate;
  }
  return '—';
}

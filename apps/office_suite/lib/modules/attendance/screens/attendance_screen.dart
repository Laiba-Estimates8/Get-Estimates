import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';

void _attendanceScreenLog(String message) {
  OfficeSuiteLogger.attendance(message);
}

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.role});
  final String? role;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final AttendanceService _service = AttendanceService();
  final AuthService _auth = AuthService();
  final ScrollController _scrollController = ScrollController();
  DateTime _viewMonth = DateTime.now();
  Timer? _autoAbsentTimer;
  DateTime? _autoAbsentMarkedForDay;
  bool _autoAbsentMarking = false;

  bool get _isFSE => isFseRoleKey(widget.role ?? '');
  bool get _isSuperAdmin => hasFullOfficeSuiteAccess(widget.role ?? '');
  bool get _canViewOverallAttendance {
    final role = canonicalRole(widget.role ?? '');
    return hasFullOfficeSuiteAccess(role) ||
        role == 'hr' ||
        role == 'operationsmanager';
  }

  bool get _canAutoMarkAbsentAfterCutoff => _canViewOverallAttendance;

  @override
  void initState() {
    super.initState();
    _scheduleAutoAbsentAfterCutoff();
  }

  @override
  void didUpdateWidget(covariant AttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role != widget.role) {
      _scheduleAutoAbsentAfterCutoff();
    }
  }

  @override
  void dispose() {
    _autoAbsentTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleAutoAbsentAfterCutoff() {
    _autoAbsentTimer?.cancel();
    if (!_canAutoMarkAbsentAfterCutoff) return;

    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day, 17);
    if (!now.isBefore(cutoff)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _runAutoAbsentMarking();
      });
      return;
    }

    _autoAbsentTimer = Timer(cutoff.difference(now), _runAutoAbsentMarking);
  }

  Future<void> _runAutoAbsentMarking() async {
    if (!mounted || !_canAutoMarkAbsentAfterCutoff || _autoAbsentMarking) {
      return;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_autoAbsentMarkedForDay == today) return;
    if (now.isBefore(DateTime(now.year, now.month, now.day, 17))) return;

    _autoAbsentMarking = true;
    try {
      final result = await _service.markEmployeesAbsentAfterCutoff(now: now);
      _autoAbsentMarkedForDay = today;
      _attendanceScreenLog(
        'Auto absent after 5 PM completed eligible=${result.eligibleEmployees} '
        'alreadyRecorded=${result.alreadyRecorded} markedAbsent=${result.markedAbsent}',
      );
    } catch (error, stackTrace) {
      _attendanceScreenLog(
        'Auto absent after 5 PM failed error=$error stack=$stackTrace',
      );
    } finally {
      _autoAbsentMarking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid;
    OfficeSuiteLogger.page(
      'attendance_screen_build role=${widget.role} uid=$uid month=$_viewMonth',
    );
    if (uid == null) {
      return const Center(child: Text('Not signed in'));
    }

    // NOTE: No explicit `Scrollbar` here. `MaterialScrollBehavior` (configured
    // in `main.dart`) already injects a scrollbar on web/desktop. Stacking
    // another `Scrollbar` on top intercepted wheel/drag events and broke
    // scrolling on this page. Keep just the SingleChildScrollView with
    // AlwaysScrollableScrollPhysics so this view is scrollable even when
    // content briefly fits (e.g. while data is still loading).
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Today's status card ──────────────────────────────────────────
          _TodayCard(userId: uid, service: _service, isFSE: _isFSE),
          if (_canViewOverallAttendance) ...[
            const SizedBox(height: 16),
            const _OverallCheckedInPanel(),
          ],
          const SizedBox(height: 20),

          // ── Monthly calendar + summary ──────────────────────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              final stackVertical = constraints.maxWidth < 900;
              final denseCards = _isSuperAdmin || constraints.maxWidth < 1200;
              final calendar = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MonthHeader(
                    month: _viewMonth,
                    onPrev: () => setState(
                      () => _viewMonth = DateTime(
                        _viewMonth.year,
                        _viewMonth.month - 1,
                      ),
                    ),
                    onNext: () => setState(
                      () => _viewMonth = DateTime(
                        _viewMonth.year,
                        _viewMonth.month + 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _MonthCalendar(
                    userId: uid,
                    month: _viewMonth,
                    service: _service,
                    dense: denseCards,
                  ),
                ],
              );
              final summary = _MonthlySummary(
                userId: uid,
                month: _viewMonth,
                service: _service,
                dense: denseCards,
                showTeamToday: _canViewOverallAttendance,
              );
              if (stackVertical) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [calendar, const SizedBox(height: 12), summary],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 2, child: calendar),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: _MonthlySummary(
                        userId: uid,
                        month: _viewMonth,
                        service: _service,
                        dense: true,
                        verticalItems: true,
                        fillHeight: true,
                        showTeamToday: _canViewOverallAttendance,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Today card ────────────────────────────────────────────────────────────────

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.userId,
    required this.service,
    required this.isFSE,
  });
  final String userId;
  final AttendanceService service;
  final bool isFSE;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
      stream: service.streamTodayDisplayRecord(userId),
      builder: (context, snap) {
        if (snap.hasError) {
          _attendanceScreenLog(
            '_TodayCard stream error uid=$userId error=${snap.error}',
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const _CardShimmer();
        }

        final display = snap.data;
        final record = display != null
            ? AttendanceModel.fromFirestore(display)
            : null;
        _attendanceScreenLog(
          '_TodayCard uid=$userId hasDoc=${display != null} selected=${display?.id} '
          'recordStatus=${record?.status} checkIn=${record?.checkIn} checkOut=${record?.checkOut}',
        );

        final now = DateTime.now();
        final dateStr = _fmtDate(now);
        final statusLabel = _todayStatusLabel(record);
        final statusColor = _statusColor(statusLabel);

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary,
                AppColors.primary.withValues(alpha: 0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppShadow.card,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date + status badge
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today',
                        style: AppText.label.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateStr,
                        style: AppText.h2.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _StatusPill(status: statusLabel, color: statusColor),
                ],
              ),
              const SizedBox(height: 20),

              // Check-in / Check-out times
              Wrap(
                spacing: 24,
                runSpacing: 12,
                children: [
                  _TimeBlock(
                    label: 'Check In',
                    time: record != null ? _fmtTime(record.checkIn) : '—',
                    icon: Icons.login,
                  ),
                  _TimeBlock(
                    label: 'Check Out',
                    time: record?.checkOut != null
                        ? _fmtTime(record!.checkOut!)
                        : '—',
                    icon: Icons.logout,
                  ),
                  if (record?.workDuration != null) ...[
                    _TimeBlock(
                      label: 'Hours',
                      time: record!.formattedWorkDuration,
                      icon: Icons.timer_outlined,
                    ),
                  ],
                ],
              ),

              if (isFSE && record != null) ...[
                const SizedBox(height: 12),
                if (record.hasLocation)
                  Row(
                    children: [
                      const Icon(
                        Icons.gps_fixed,
                        size: 13,
                        color: Colors.greenAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'In: ${record.latitude!.toStringAsFixed(4)}, '
                        '${record.longitude!.toStringAsFixed(4)}',
                        style: AppText.label.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                if (record.hasCheckOutLocation) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.gps_not_fixed,
                        size: 13,
                        color: Colors.greenAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Out: ${record.checkOutLatitude!.toStringAsFixed(4)}, '
                        '${record.checkOutLongitude!.toStringAsFixed(4)}',
                        style: AppText.label.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ],

              // Action buttons
              const SizedBox(height: 20),
              _TodayActions(
                userId: userId,
                record: record,
                service: service,
                isFSE: isFSE,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OverallCheckedInPanel extends StatelessWidget {
  const _OverallCheckedInPanel();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: UserManagementService().getOfficeStaffStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _OverallCheckedInSkeleton();
        }

        if (snap.hasError) {
          return _OverallCheckedInShell(
            count: 0,
            child: Text(
              'Could not load checked-in employees right now.',
              style: AppText.bodySmall.copyWith(color: AppColors.error),
            ),
          );
        }

        final checkedIn = (snap.data ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[])
            .where((doc) {
          final data = doc.data();
          final status = (data['activeAttendanceStatus'] ?? '')
              .toString()
              .trim();
          final attendanceId = (data['activeAttendanceId'] ?? '')
              .toString()
              .trim();
          return status == AttendanceStatus.onDuty && attendanceId.isNotEmpty;
        }).toList();

        checkedIn.sort((a, b) {
          final aIn = (a.data()['activeAttendanceCheckIn'] as Timestamp?)
              ?.toDate();
          final bIn = (b.data()['activeAttendanceCheckIn'] as Timestamp?)
              ?.toDate();
          if (aIn == null && bIn == null) return 0;
          if (aIn == null) return 1;
          if (bIn == null) return -1;
          return bIn.compareTo(aIn);
        });

        return _OverallCheckedInShell(
          count: checkedIn.length,
          child: checkedIn.isEmpty
              ? const _NoCheckedInEmployees()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 760;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: checkedIn
                          .map(
                            (doc) => SizedBox(
                              width: compact
                                  ? double.infinity
                                  : (constraints.maxWidth - 20) / 3,
                              child: _CheckedInEmployeeCard(data: doc.data()),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _OverallCheckedInShell extends StatelessWidget {
  const _OverallCheckedInShell({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7E5DE)),
        boxShadow: AppShadow.card,
      ),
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
                    colors: [Color(0xFFE2F7ED), Color(0xFFD4EFE5)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.groups_2_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall checked-in employees',
                      style: AppText.h3.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      'Live office attendance currently on duty',
                      style: AppText.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$count checked in',
                      style: AppText.label.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _CheckedInEmployeeCard extends StatelessWidget {
  const _CheckedInEmployeeCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = _employeeDisplayName(data);
    final role = officeRoleDisplayName((data['role'] ?? '').toString());
    final employeeId = (data['employeeId'] ?? '').toString().trim();
    final checkIn = (data['activeAttendanceCheckIn'] as Timestamp?)?.toDate();
    final activeFor = checkIn == null
        ? null
        : DateTime.now().difference(checkIn);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1EEE8)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.18),
              ),
            ),
            child: Text(
              initial,
              style: AppText.body.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    _MiniAttendanceChip(
                      icon: Icons.work_outline,
                      label: role.toUpperCase(),
                    ),
                    if (employeeId.isNotEmpty)
                      _MiniAttendanceChip(
                        icon: Icons.badge_outlined,
                        label: employeeId,
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  checkIn == null
                      ? 'Checked in'
                      : 'Checked in ${_fmtTime(checkIn)}'
                            '${activeFor == null ? '' : ' • ${_durationShort(activeFor)}'}',
                  style: AppText.label.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniAttendanceChip extends StatelessWidget {
  const _MiniAttendanceChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(label, style: AppText.label),
        ],
      ),
    );
  }
}

class _NoCheckedInEmployees extends StatelessWidget {
  const _NoCheckedInEmployees();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1EEE8)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.person_off_outlined,
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No employee is checked in right now.',
              style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverallCheckedInSkeleton extends StatelessWidget {
  const _OverallCheckedInSkeleton();

  @override
  Widget build(BuildContext context) {
    return _OverallCheckedInShell(
      count: 0,
      child: Row(
        children: List.generate(
          3,
          (index) => Expanded(
            child: Container(
              height: 72,
              margin: EdgeInsets.only(right: index == 2 ? 0 : 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0EB),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayActions extends StatefulWidget {
  const _TodayActions({
    required this.userId,
    required this.record,
    required this.service,
    required this.isFSE,
  });
  final String userId;
  final AttendanceModel? record;
  final AttendanceService service;
  final bool isFSE;

  @override
  State<_TodayActions> createState() => _TodayActionsState();
}

class _TodayActionsState extends State<_TodayActions> {
  static const Duration _shiftDuration = Duration(hours: 9);

  bool _loadingCheckIn = false;
  bool _loadingCheckOut = false;
  bool _loadingLocation = false;

  bool get _shiftExpired {
    final r = widget.record;
    if (r == null) return false;
    return DateTime.now().difference(r.checkIn) >= _shiftDuration;
  }

  bool get _canCheckIn {
    final r = widget.record;
    if (r == null) return true;
    if (r.isCheckedOut) return false;
    if (r.status == AttendanceStatus.leave ||
        r.status == AttendanceStatus.absent) {
      return false;
    }
    return r.status != AttendanceStatus.onDuty;
  }

  bool get _canCheckOut {
    final r = widget.record;
    if (r == null) return false;
    return r.status == AttendanceStatus.onDuty && !r.isCheckedOut;
  }

  bool get _canTakeLocation {
    if (!widget.isFSE) return false;
    final r = widget.record;
    if (r == null || !_canCheckOut) return false;
    return !r.hasLocation;
  }

  bool get _needsLateCheckInReason {
    final now = DateTime.now();
    return now.isAfter(DateTime(now.year, now.month, now.day, 9, 15));
  }

  Future<String?> _askLateCheckInReason() async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          String? errorText;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.schedule_outlined,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Late check-in permission')),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You are checking in after 9:15 AM. Please tell HR why you are late.',
                      style: AppText.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Reason for late arrival',
                        hintText:
                            'Example: traffic, emergency, doctor visit...',
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final reason = controller.text.trim();
                      if (reason.isEmpty) {
                        setDialogState(() {
                          errorText = 'Please enter a reason.';
                        });
                        return;
                      }
                      Navigator.of(dialogContext).pop(reason);
                    },
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Request Permission'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _checkIn() async {
    if (!_canCheckIn || _loadingCheckIn) return;
    final lateReason = _needsLateCheckInReason
        ? await _askLateCheckInReason()
        : null;
    if (!mounted) return;
    if (_needsLateCheckInReason && lateReason == null) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('attendance');
    OfficeSuiteLogger.uiAction(
      'attendance_check_in_tap',
      feature: 'attendance',
      route: '/attendance',
      uid: widget.userId,
      fields: <String, Object?>{
        'recordId': widget.record?.id,
        'canCheckIn': _canCheckIn,
        'isFse': widget.isFSE,
        'latePermissionRequested': lateReason != null,
        'traceId': traceId,
      },
    );
    _attendanceScreenLog(
      '_TodayActions checkIn tap uid=${widget.userId} '
      'recordId=${widget.record?.id} canCheckIn=$_canCheckIn isFse=${widget.isFSE}',
    );
    setState(() => _loadingCheckIn = true);
    try {
      if (widget.isFSE) {
        await widget.service.autoCheckInFSE(
          widget.userId,
          lateReason: lateReason,
          traceId: traceId,
        );
      } else {
        await widget.service.autoCheckIn(
          userId: widget.userId,
          lateReason: lateReason,
          traceId: traceId,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isFSE
                ? 'Checked in. Location captured when available.'
                : 'Checked in successfully.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Check-in failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingCheckIn = false);
    }
  }

  Future<void> _checkOut() async {
    if (!_canCheckOut || _loadingCheckOut) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('attendance');
    OfficeSuiteLogger.uiAction(
      'attendance_check_out_tap',
      feature: 'attendance',
      route: '/attendance',
      uid: widget.userId,
      fields: <String, Object?>{
        'recordId': widget.record?.id,
        'canCheckOut': _canCheckOut,
        'shiftExpired': _shiftExpired,
        'isFse': widget.isFSE,
        'traceId': traceId,
      },
    );
    _attendanceScreenLog(
      '_TodayActions checkOut tap uid=${widget.userId} '
      'recordId=${widget.record?.id} canCheckOut=$_canCheckOut '
      'shiftExpired=$_shiftExpired isFse=${widget.isFSE}',
    );
    setState(() => _loadingCheckOut = true);
    try {
      final recordId = widget.record?.id;
      if (_shiftExpired) {
        await widget.service.closeExpiredOpenShift(
          widget.userId,
          traceId: traceId,
        );
      } else if (widget.isFSE) {
        await widget.service.checkOutFSE(
          widget.userId,
          recordId: recordId,
          traceId: traceId,
        );
      } else if (recordId != null && recordId.isNotEmpty) {
        await widget.service.checkOut(recordId, traceId: traceId);
      } else {
        await widget.service.checkOutToday(widget.userId, traceId: traceId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isFSE
                ? 'Checked out. GPS recorded when available.'
                : 'Checked out — have a great evening!',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Check-out failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingCheckOut = false);
    }
  }

  Future<void> _takeLocation() async {
    if (!_canTakeLocation || _loadingLocation) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('attendance');
    OfficeSuiteLogger.uiAction(
      'attendance_capture_location_tap',
      feature: 'attendance',
      route: '/attendance',
      uid: widget.userId,
      fields: <String, Object?>{
        'recordId': widget.record?.id,
        'canTakeLocation': _canTakeLocation,
        'traceId': traceId,
      },
    );
    _attendanceScreenLog(
      '_TodayActions takeLocation tap uid=${widget.userId} '
      'recordId=${widget.record?.id} canTakeLocation=$_canTakeLocation',
    );
    setState(() => _loadingLocation = true);
    try {
      await widget.service.captureLocationForToday(
        widget.userId,
        traceId: traceId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location captured successfully.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Take location failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;

    if (_canCheckIn) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _WhiteButton(
            label: 'Check In',
            icon: Icons.login,
            loading: _loadingCheckIn,
            onTap: _checkIn,
          ),
        ],
      );
    }

    if (_canCheckOut) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (widget.isFSE)
            _WhiteButton(
              label: 'Take Location',
              icon: Icons.my_location,
              loading: _loadingLocation,
              onTap: _takeLocation,
              enabled: _canTakeLocation,
            ),
          _WhiteButton(
            label: 'Check Out',
            icon: Icons.logout,
            loading: _loadingCheckOut,
            onTap: _checkOut,
          ),
        ],
      );
    }

    if (r != null && r.status == AttendanceStatus.present) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Text(
              'Day Completed',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (r == null) return const SizedBox.shrink();

    // Absent / Leave / other closed states
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        r.status == AttendanceStatus.leave
            ? 'On Approved Leave'
            : 'Marked Absent by HR',
        style: const TextStyle(color: Colors.white70),
      ),
    );
  }
}

class _WhiteButton extends StatelessWidget {
  const _WhiteButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onTap,
    this.enabled = true,
  });
  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading || !enabled ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            else
              Icon(icon, color: AppColors.primary, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppText.body.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Monthly calendar ──────────────────────────────────────────────────────────

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });
  final DateTime month;
  final VoidCallback onPrev, onNext;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final title = Text(
          '${_months[month.month - 1]} ${month.year}',
          style: AppText.h2,
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: onPrev,
              color: AppColors.textSecondary,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: onNext,
              color: AppColors.textSecondary,
            ),
          ],
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [title, const SizedBox(height: 6), actions],
          );
        }
        return Row(children: [title, const Spacer(), actions]);
      },
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.userId,
    required this.month,
    required this.service,
    this.dense = false,
  });
  final String userId;
  final DateTime month;
  final AttendanceService service;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: service.streamMonth(userId, month),
      builder: (context, snap) {
        if (snap.hasError) {
          _attendanceScreenLog(
            '_MonthCalendar stream error uid=$userId month=$month error=${snap.error}',
          );
        }
        final records = (snap.data ?? [])
            .map(AttendanceModel.fromFirestore)
            .toList();

        // Map day → status
        final byDay = <int, String>{};
        for (final r in records) {
          byDay[r.date.day] = r.status;
        }

        final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
        final firstWeekday = DateTime(
          month.year,
          month.month,
          1,
        ).weekday; // 1=Mon

        return Card(
          child: Padding(
            padding: EdgeInsets.all(dense ? 10 : 14),
            child: Column(
              children: [
                // Day-of-week headers
                Row(
                  children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      .map(
                        (d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: AppText.label.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                // Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: dense ? 1.65 : 1,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: (firstWeekday - 1) + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < firstWeekday - 1) {
                      return const SizedBox.shrink();
                    }
                    final day = index - (firstWeekday - 1) + 1;
                    final status = byDay[day];
                    final isToday =
                        day == DateTime.now().day &&
                        month.month == DateTime.now().month &&
                        month.year == DateTime.now().year;
                    final isFuture = DateTime(
                      month.year,
                      month.month,
                      day,
                    ).isAfter(DateTime.now());

                    return _CalendarDay(
                      day: day,
                      status: status,
                      isToday: isToday,
                      isFuture: isFuture,
                    );
                  },
                ),
                const SizedBox(height: 12),
                // Legend
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: AttendanceStatus.all.map((s) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _statusColor(s),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(s, style: AppText.label),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.day,
    required this.status,
    required this.isToday,
    required this.isFuture,
  });
  final int day;
  final String? status;
  final bool isToday, isFuture;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;

    if (isToday) {
      bg = AppColors.primary;
      text = Colors.white;
    } else if (isFuture || status == null) {
      bg = AppColors.background;
      text = AppColors.textHint;
    } else {
      bg = _statusColor(status!).withValues(alpha: 0.15);
      text = _statusColor(status!);
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: isToday ? Border.all(color: AppColors.primary, width: 2) : null,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                color: text,
              ),
            ),
            if (status != null && !isToday) ...[
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: _statusColor(status!),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Monthly summary ───────────────────────────────────────────────────────────

class _MonthlySummary extends StatelessWidget {
  const _MonthlySummary({
    required this.userId,
    required this.month,
    required this.service,
    this.dense = false,
    this.verticalItems = false,
    this.fillHeight = false,
    this.showTeamToday = false,
  });
  final String userId;
  final DateTime month;
  final AttendanceService service;
  final bool dense;
  final bool verticalItems;
  final bool fillHeight;
  final bool showTeamToday;

  @override
  Widget build(BuildContext context) {
    if (showTeamToday) {
      return _TeamTodaySummary(
        service: service,
        dense: dense,
        verticalItems: verticalItems,
        fillHeight: fillHeight,
      );
    }

    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: service.streamMonth(userId, month),
      builder: (context, snap) {
        if (snap.hasError) {
          _attendanceScreenLog(
            '_MonthlySummary stream error uid=$userId month=$month error=${snap.error}',
          );
        }
        final records = (snap.data ?? [])
            .map(AttendanceModel.fromFirestore)
            .toList();

        final onDuty = records
            .where((r) => r.status == AttendanceStatus.onDuty)
            .length;
        final present = records
            .where((r) => r.status == AttendanceStatus.present)
            .length;
        final absent = records
            .where((r) => r.status == AttendanceStatus.absent)
            .length;
        final leave = records
            .where((r) => r.status == AttendanceStatus.leave)
            .length;

        return Card(
          child: Padding(
            padding: EdgeInsets.all(dense ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
              children: [
                Text(
                  'Monthly Summary',
                  style: dense
                      ? AppText.body.copyWith(fontWeight: FontWeight.w700)
                      : AppText.h3,
                ),
                SizedBox(height: dense ? 10 : 14),
                if (verticalItems) ...[
                  Expanded(
                    child: Column(
                      children: [
                        _SummaryLine(
                          label: 'On Duty',
                          count: onDuty,
                          color: _statusColor(AttendanceStatus.onDuty),
                          dense: dense,
                        ),
                        const SizedBox(height: 8),
                        _SummaryLine(
                          label: 'Present',
                          count: present,
                          color: _statusColor(AttendanceStatus.present),
                          dense: dense,
                        ),
                        const SizedBox(height: 8),
                        _SummaryLine(
                          label: 'Absent',
                          count: absent,
                          color: _statusColor(AttendanceStatus.absent),
                          dense: dense,
                        ),
                        const SizedBox(height: 8),
                        _SummaryLine(
                          label: 'Leave',
                          count: leave,
                          color: _statusColor(AttendanceStatus.leave),
                          dense: dense,
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final columns = width < 360
                          ? 2
                          : width < 760
                          ? 2
                          : 4;
                      final tileWidth =
                          ((width - ((columns - 1) * 8)) / columns).clamp(
                            110,
                            220,
                          );
                      final tiles = [
                        _SummaryTile(
                          label: 'On Duty',
                          count: onDuty,
                          color: _statusColor(AttendanceStatus.onDuty),
                          dense: dense,
                        ),
                        _SummaryTile(
                          label: 'Present',
                          count: present,
                          color: _statusColor(AttendanceStatus.present),
                          dense: dense,
                        ),
                        _SummaryTile(
                          label: 'Absent',
                          count: absent,
                          color: _statusColor(AttendanceStatus.absent),
                          dense: dense,
                        ),
                        _SummaryTile(
                          label: 'Leave',
                          count: leave,
                          color: _statusColor(AttendanceStatus.leave),
                          dense: dense,
                        ),
                      ];
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tiles
                            .map(
                              (w) => SizedBox(
                                width: tileWidth.toDouble(),
                                child: w,
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TeamTodaySummary extends StatelessWidget {
  const _TeamTodaySummary({
    required this.service,
    required this.dense,
    required this.verticalItems,
    required this.fillHeight,
  });

  final AttendanceService service;
  final bool dense;
  final bool verticalItems;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: UserManagementService().getOfficeStaffStream(),
      builder: (context, staffSnap) {
        return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: service.streamAllToday(),
          builder: (context, attendanceSnap) {
            if (staffSnap.hasError || attendanceSnap.hasError) {
              _attendanceScreenLog(
                '_TeamTodaySummary stream error staff=${staffSnap.error} attendance=${attendanceSnap.error}',
              );
            }

            final staffDocs = staffSnap.data ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final todayDocs = attendanceSnap.data ?? const [];
            final totalEmployees = staffDocs.length;
            final checkedInStaff = staffDocs.where((doc) {
              final data = doc.data();
              final status = (data['activeAttendanceStatus'] ?? '')
                  .toString()
                  .trim();
              final attendanceId = (data['activeAttendanceId'] ?? '')
                  .toString()
                  .trim();
              return status == AttendanceStatus.onDuty &&
                  attendanceId.isNotEmpty;
            }).toList();
            final latestByUser = <String, AttendanceModel>{};
            for (final doc in todayDocs) {
              final record = AttendanceModel.fromFirestore(doc);
              final key = record.userId.trim();
              if (key.isEmpty) continue;
              final current = latestByUser[key];
              if (current == null || record.checkIn.isAfter(current.checkIn)) {
                latestByUser[key] = record;
              }
            }

            final onDuty = checkedInStaff.length;
            final completed = latestByUser.values
                .where((record) => record.status == AttendanceStatus.present)
                .length;
            final leave = latestByUser.values
                .where((record) => record.status == AttendanceStatus.leave)
                .length;
            final markedAbsent = latestByUser.values
                .where((record) => record.status == AttendanceStatus.absent)
                .length;
            final notCheckedIn = totalEmployees == 0
                ? markedAbsent
                : (totalEmployees - onDuty - completed - leave)
                      .clamp(0, totalEmployees)
                      .toInt();

            return _SummaryCard(
              title: 'Today Team Summary',
              subtitle: totalEmployees == 0
                  ? 'Waiting for employee records'
                  : '$totalEmployees total employees tracked today',
              dense: dense,
              verticalItems: verticalItems,
              fillHeight: fillHeight,
              items: [
                _SummaryMetric(
                  label: 'Total Employees',
                  count: totalEmployees,
                  color: AppColors.primary,
                ),
                _SummaryMetric(
                  label: 'Checked In',
                  count: onDuty,
                  color: _statusColor(AttendanceStatus.onDuty),
                ),
                _SummaryMetric(
                  label: 'Completed',
                  count: completed,
                  color: _statusColor(AttendanceStatus.present),
                ),
                _SummaryMetric(
                  label: 'Not Checked In',
                  count: notCheckedIn,
                  color: _statusColor(AttendanceStatus.absent),
                ),
                _SummaryMetric(
                  label: 'Leave',
                  count: leave,
                  color: _statusColor(AttendanceStatus.leave),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SummaryMetric {
  const _SummaryMetric({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.items,
    required this.dense,
    required this.verticalItems,
    required this.fillHeight,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<_SummaryMetric> items;
  final bool dense;
  final bool verticalItems;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(dense ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Text(
              title,
              style: dense
                  ? AppText.body.copyWith(fontWeight: FontWeight.w700)
                  : AppText.h3,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            SizedBox(height: dense ? 10 : 14),
            if (verticalItems)
              Expanded(
                child: Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      _SummaryLine(
                        label: items[index].label,
                        count: items[index].count,
                        color: items[index].color,
                        dense: dense,
                      ),
                      if (index != items.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width < 360
                      ? 2
                      : width < 760
                      ? 2
                      : items.length;
                  final tileWidth = ((width - ((columns - 1) * 8)) / columns)
                      .clamp(110, 220);
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: items
                        .map(
                          (item) => SizedBox(
                            width: tileWidth.toDouble(),
                            child: _SummaryTile(
                              label: item.label,
                              count: item.count,
                              color: item.color,
                              dense: dense,
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.count,
    required this.color,
    required this.dense,
  });

  final String label;
  final int count;
  final Color color;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 10 : 12,
          vertical: dense ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$count',
              style: TextStyle(
                fontSize: dense ? 18 : 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.count,
    required this.color,
    this.dense = false,
  });
  final String label;
  final int count;
  final Color color;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: dense ? 20 : 24,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(label, style: AppText.label, textAlign: TextAlign.center),
      ],
    );
  }
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.label,
    required this.time,
    required this.icon,
  });
  final String label, time;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: Colors.white60),
            const SizedBox(width: 4),
            Text(label, style: AppText.label.copyWith(color: Colors.white60)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.color});
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardShimmer extends StatelessWidget {
  const _CardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      ),
    );
  }
}

String _todayStatusLabel(AttendanceModel? record) {
  if (record == null) return 'Not Checked In';
  if (record.isCheckedOut) return AttendanceStatus.present;
  final expired =
      DateTime.now().difference(record.checkIn) >= const Duration(hours: 9);
  if (expired && record.status == AttendanceStatus.onDuty) {
    return 'Shift Ended';
  }
  return record.status;
}

Color _statusColor(String status) {
  switch (status) {
    case 'Not Checked In':
      return AppColors.textHint;
    case 'Shift Ended':
      return const Color(0xFF6B7280);
    case AttendanceStatus.onDuty:
      return const Color(0xFF1565C0); // blue
    case AttendanceStatus.present:
      return const Color(0xFF2E7D32); // green
    case AttendanceStatus.leave:
      return const Color(0xFFF9A825); // amber
    case AttendanceStatus.absent:
      return const Color(0xFFC62828); // red
    default:
      return AppColors.textHint;
  }
}

String _fmtDate(DateTime dt) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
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
  return '${days[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

String _employeeDisplayName(Map<String, dynamic> data) {
  for (final key in const ['fullName', 'employeeName', 'name']) {
    final value = (data[key] ?? '').toString().trim();
    if (value.isNotEmpty) return value;
  }
  final email = (data['email'] ?? '').toString().trim();
  if (email.isNotEmpty) return email.split('@').first;
  final employeeId = (data['employeeId'] ?? '').toString().trim();
  return employeeId.isEmpty ? 'Employee' : employeeId;
}

String _durationShort(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours <= 0) return '${minutes}m on duty';
  if (minutes == 0) return '${hours}h on duty';
  return '${hours}h ${minutes}m on duty';
}

String _fmtTime(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

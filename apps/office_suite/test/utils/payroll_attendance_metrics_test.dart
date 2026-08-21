import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';

void main() {
  group('calculatePayrollAttendanceMetrics', () {
    const user = <String, dynamic>{'name': 'Arfa Atique'};
    const timing = <String, dynamic>{
      'startHour': 9,
      'startMinute': 0,
      'graceMinutes': 15,
    };

    test('uses backend buckets and does not count late as present', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 4, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1, 9, 5)),
            'status': 'Present',
          },
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 2, 9, 20)),
            'status': 'Late',
          },
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 3)),
            'status': 'Leave',
          },
        ],
      );

      expect(metrics.present, 1);
      expect(metrics.late, 1);
      expect(metrics.leave, 1);
      expect(metrics.absent, 1);
      expect(metrics.lateFine, 450);
    });

    test('charges late fine when check-in is 09:16', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 1, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1, 9, 16)),
            'status': 'Present',
          },
        ],
      );

      expect(metrics.present, 0);
      expect(metrics.late, 1);
      expect(metrics.absent, 0);
      expect(metrics.lateFine, 450);
    });

    test('does not charge late fine at the 09:15 grace cutoff', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 1, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1, 9, 15)),
            'status': 'Present',
          },
        ],
      );

      expect(metrics.present, 1);
      expect(metrics.late, 0);
      expect(metrics.absent, 0);
      expect(metrics.lateFine, 0);
    });

    test('treats backend Late status as late even without a check-in time', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 1, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'date': Timestamp.fromDate(DateTime(2026, 7, 1)),
            'status': 'Late',
          },
        ],
      );

      expect(metrics.present, 0);
      expect(metrics.late, 1);
      expect(metrics.absent, 0);
      expect(metrics.leave, 0);
      expect(metrics.lateFine, 450);
    });

    test('marks missing payable backend days as absent, not late', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 3, 18),
        attendance: const <Map<String, dynamic>>[],
      );

      expect(metrics.present, 0);
      expect(metrics.late, 0);
      expect(metrics.leave, 0);
      expect(metrics.absent, 3);
      expect(metrics.lateFine, 0);
    });

    test('does not let an absent marker override real same-day attendance', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 1, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1)),
            'status': 'Absent',
          },
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1, 9, 5)),
            'status': 'Present',
          },
        ],
      );

      expect(metrics.present, 1);
      expect(metrics.absent, 0);
      expect(metrics.late, 0);
      expect(metrics.leave, 0);
    });

    test('does not infer today as absent before the 5 PM cutoff', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 3, 16, 59),
        attendance: const <Map<String, dynamic>>[],
      );

      expect(metrics.absent, 2);
      expect(metrics.late, 0);
    });

    test('detects late break records even when no break fine is saved', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 7),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 7, 1, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 7, 1, 9, 5)),
            'status': 'Present',
            'breakEndedLate': true,
            'breakFineAmount': 0,
          },
        ],
      );

      expect(metrics.present, 1);
      expect(metrics.breakLate, 1);
      expect(metrics.recordedBreakFine, 0);
    });

    test('treats the configured August 2026 holidays as off days', () {
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 8, 14)), isTrue);
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 8, 15)), isTrue);
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 8, 25)), isTrue);
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 8, 26)), isTrue);
      expect(
        PakistanCalendar.publicHolidayName(DateTime(2026, 8, 25)),
        'Eid Milad-un-Nabi (12 Rabi ul Awwal)',
      );
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 11, 9)), isTrue);
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 12, 25)), isTrue);
      expect(PakistanCalendar.isOfficialOffDay(DateTime(2026, 12, 26)), isTrue);
    });

    test('does not count holiday attendance fines or statuses', () {
      final metrics = calculatePayrollAttendanceMetrics(
        month: DateTime(2026, 8),
        user: user,
        roleTiming: timing,
        now: DateTime(2026, 8, 27, 18),
        attendance: <Map<String, dynamic>>[
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 8, 14, 9, 30)),
            'status': 'Late',
            'breakFineAmount': 300,
          },
          {
            'userId': 'u1',
            'checkIn': Timestamp.fromDate(DateTime(2026, 8, 26, 9, 30)),
            'status': 'Absent',
            'breakFineAmount': 300,
          },
        ],
      );

      expect(metrics.late, 0);
      expect(
        metrics.absent,
        19,
      ); // Through 27 August, minus Sundays and holidays.
      expect(metrics.lateFine, 0);
      expect(metrics.recordedBreakFine, 0);
    });
  });
}

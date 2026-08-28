import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/features/fabricator_verification/domain/entities/fabricator_verification_record.dart';
import 'package:office_suite/features/fabricator_verification/fabricator_verification_feature.dart';
import 'package:office_suite/services/user_management_service.dart';

class AppNotificationItem {
  const AppNotificationItem({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    this.targetRoute,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color color;
  final String? targetRoute;
}

/// Real-time, role-aware notification feed for the Office Suite.
///
/// Every collection that drives a department's alerts is subscribed via
/// [FirebaseFirestore.snapshots], so the bell badge updates the instant a
/// document changes — no polling. The notification list is rebuilt whenever
/// any underlying snapshot emits and is broadcast to all listeners.
class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Returns a broadcast stream of live notifications for [role].
  ///
  /// The first event arrives as soon as the first snapshot per source lands;
  /// subsequent events fire whenever any of those snapshots change.
  Stream<List<AppNotificationItem>> streamForRole({
    required String role,
    required String? userId,
  }) {
    final normalized = role.trim().toLowerCase().replaceAll(' ', '');
    final sources = _sourcesForRole(normalized: normalized, userId: userId);

    // Always include direct chat unreads for every user with a uid.
    if (userId != null && userId.isNotEmpty) {
      sources.add(_directChatsSource(userId));
      sources.add(_hrChatsSource(role: normalized, userId: userId));
    }

    if (sources.isEmpty) {
      return Stream<List<AppNotificationItem>>.value(_emptyAllClear());
    }

    return _combineSources(sources);
  }

  // ---------------------------------------------------------------------------
  // Streaming engine: combines N independent Firestore snapshot streams into
  // a single broadcast stream of List<AppNotificationItem>.
  // ---------------------------------------------------------------------------

  Stream<List<AppNotificationItem>> _combineSources(
    List<_NotificationSource> sources,
  ) {
    late StreamController<List<AppNotificationItem>> controller;
    final subs = <StreamSubscription<List<AppNotificationItem>>>[];
    final partials = List<List<AppNotificationItem>>.filled(
      sources.length,
      const <AppNotificationItem>[],
    );

    void emit() {
      final merged = <AppNotificationItem>[];
      for (final list in partials) {
        merged.addAll(list);
      }
      if (merged.isEmpty) {
        controller.add(_emptyAllClear());
      } else {
        controller.add(merged);
      }
    }

    controller = StreamController<List<AppNotificationItem>>.broadcast(
      onListen: () {
        for (var i = 0; i < sources.length; i++) {
          final idx = i;
          subs.add(
            sources[idx].stream.listen(
              (items) {
                partials[idx] = items;
                emit();
              },
              onError: (Object err, StackTrace st) {
                // Treat a failing source as empty so one query never disables
                // the whole notification feed.
                partials[idx] = const [];
                emit();
              },
            ),
          );
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  // ---------------------------------------------------------------------------
  // Role routing → list of live snapshot sources.
  // ---------------------------------------------------------------------------

  List<_NotificationSource> _sourcesForRole({
    required String normalized,
    required String? userId,
  }) {
    switch (normalized) {
      case 'fse':
        return _forFSE(userId);
      case 'qc':
        return _forQC();
      case 'vettingofficer':
        return _forVettingOfficer(userId);
      case 'cx':
        return _forCX();
      case 'hr':
        return _forHR();
      case 'salesmanager':
      case 'mag':
      case 'magmanager':
        return _forSalesAndMAG();
      case 'financeaccounts':
        return _forFinance();
      case 'technologydevelopment':
        return [];
      case 'superadmin':
      case 'cto':
      case 'operationsmanager':
      case 'admin':
      default:
        return _forCommandRoles();
    }
  }

  // ---------------------------------------------------------------------------
  // Individual snapshot sources. Each returns a Stream of partial
  // List<AppNotificationItem> — usually one bell row per active condition.
  // ---------------------------------------------------------------------------

  List<_NotificationSource> _forCommandRoles() => [
    _snapshotSource(
      _db.collection('leads').where('status', isEqualTo: 'New').snapshots(),
      (snap) => snap.docs.isEmpty
          ? const []
          : [
              AppNotificationItem(
                title: 'New leads need assignment',
                message:
                    '${snap.docs.length} new leads are waiting in pipeline.',
                icon: Icons.person_search_outlined,
                color: const Color(0xFF0EA5E9),
                targetRoute: routeLeads,
              ),
            ],
    ),
    _snapshotSource(
      _db.collection('tasks').where('status', isEqualTo: 'Pending').snapshots(),
      (snap) => snap.docs.isEmpty
          ? const []
          : [
              AppNotificationItem(
                title: 'Pending tasks',
                message:
                    '${snap.docs.length} tasks are still pending completion.',
                icon: Icons.task_alt_outlined,
                color: const Color(0xFF16A34A),
                targetRoute: routeTasks,
              ),
            ],
    ),
    _snapshotSource(
      _db
          .collection('tickets')
          .where('status', whereIn: ['Open', 'In Progress'])
          .snapshots(),
      (snap) => snap.docs.isEmpty
          ? const []
          : [
              AppNotificationItem(
                title: 'Customer tickets open',
                message:
                    '${snap.docs.length} support tickets require follow-up.',
                icon: Icons.support_agent_outlined,
                color: const Color(0xFFDB2777),
                targetRoute: routeTickets,
              ),
            ],
    ),
    _snapshotSource(
      _db
          .collection('vetting_requests')
          .where('status', isEqualTo: 'Pending')
          .snapshots(),
      (snap) => snap.docs.isEmpty
          ? const []
          : [
              AppNotificationItem(
                title: 'Vetting requests waiting',
                message: '${snap.docs.length} requests need a vetting officer.',
                icon: Icons.fact_check_outlined,
                color: const Color(0xFFEA580C),
                targetRoute: routeVettingRequests,
              ),
            ],
    ),
    _snapshotSource(_db.collection('bid_projects').snapshots(), (snap) {
      if (snap.docs.isEmpty) return const [];
      return [
        AppNotificationItem(
          title: 'Live homeowner bids',
          message:
              '${snap.docs.length} active bid project(s) on the '
              'Bid Eye board.',
          icon: Icons.visibility_outlined,
          color: const Color(0xFF0EA5E9),
          targetRoute: routeBidEye,
        ),
      ];
    }),
  ];

  List<_NotificationSource> _forSalesAndMAG() => [
    _snapshotSource(
      _db.collection('tasks').where('status', isEqualTo: 'Pending').snapshots(),
      (snap) {
        final pending = snap.docs.where((doc) {
          final data = doc.data();
          return data['taskType'] == 'SiteVisit' &&
              data['assignedToDepartment'] == 'MAG';
        }).length;
        return pending == 0
            ? const []
            : [
                AppNotificationItem(
                  title: 'Site Visits awaiting review',
                  message: '$pending Site Visit report(s) need MAG review.',
                  icon: Icons.fact_check_outlined,
                  color: const Color(0xFF0F766E),
                  targetRoute: routeTasks,
                ),
              ];
      },
    ),
    _snapshotSource(_db.collection('leads').snapshots(), (snap) {
      final newLeads = snap.docs
          .where((d) => (d.data()['status'] ?? '').toString() == 'New')
          .length;
      final assigned = snap.docs
          .where((d) => (d.data()['status'] ?? '').toString() == 'Assigned')
          .length;
      final inProgress = snap.docs
          .where((d) => (d.data()['status'] ?? '').toString() == 'In Progress')
          .length;
      final items = <AppNotificationItem>[];
      if (newLeads > 0) {
        items.add(
          AppNotificationItem(
            title: 'New leads uploaded',
            message: '$newLeads new leads are available for assignment.',
            icon: Icons.trending_up_rounded,
            color: const Color(0xFF0284C7),
            targetRoute: routeLeads,
          ),
        );
      }
      if (assigned > 0) {
        items.add(
          AppNotificationItem(
            title: 'Assigned leads',
            message: '$assigned leads are assigned to FSE.',
            icon: Icons.assignment_ind_outlined,
            color: const Color(0xFF7C3AED),
            targetRoute: routeLeads,
          ),
        );
      }
      if (inProgress > 0) {
        items.add(
          AppNotificationItem(
            title: 'Active field visits',
            message: '$inProgress leads are in progress with FSE.',
            icon: Icons.engineering_outlined,
            color: const Color(0xFF0F766E),
            targetRoute: routeLeads,
          ),
        );
      }
      return items;
    }),
  ];

  List<_NotificationSource> _forFSE(String? userId) {
    if (userId == null || userId.isEmpty) return const [];
    return [
      _snapshotSource(
        _db
            .collection('tasks')
            .where('assignedTo', isEqualTo: userId)
            .snapshots(),
        (snap) {
          final items = <AppNotificationItem>[];
          final pending = snap.docs
              .where((d) => (d.data()['status'] ?? '').toString() == 'Pending')
              .length;
          final inProgress = snap.docs
              .where(
                (d) => (d.data()['status'] ?? '').toString() == 'In Progress',
              )
              .length;
          final noAttachment = snap.docs.where((d) {
            final data = d.data();
            final status = (data['status'] ?? '').toString();
            final attachment = (data['attachmentUrl'] ?? '').toString();
            return status == 'Completed' && attachment.isEmpty;
          }).length;
          if (pending > 0) {
            items.add(
              AppNotificationItem(
                title: 'Assigned tasks pending',
                message: '$pending tasks are waiting for your first update.',
                icon: Icons.assignment_late_outlined,
                color: const Color(0xFFD97706),
                targetRoute: routeTasks,
              ),
            );
          }
          if (inProgress > 0) {
            items.add(
              AppNotificationItem(
                title: 'Continue in-progress tasks',
                message: '$inProgress tasks are currently in progress.',
                icon: Icons.engineering_outlined,
                color: const Color(0xFF2563EB),
                targetRoute: routeTasks,
              ),
            );
          }
          if (noAttachment > 0) {
            items.add(
              AppNotificationItem(
                title: 'Upload task evidence',
                message: '$noAttachment completed tasks have no attachment.',
                icon: Icons.attachment_outlined,
                color: const Color(0xFF9333EA),
                targetRoute: routeTasks,
              ),
            );
          }
          return items;
        },
      ),
      _snapshotSource(
        _db
            .collection('tasks')
            .where('createdById', isEqualTo: userId)
            .snapshots(),
        (snap) {
          final reviewed = snap.docs.where((doc) {
            final data = doc.data();
            final type = (data['taskType'] ?? '').toString();
            final status = (data['status'] ?? '').toString();
            return type == 'SiteVisit' &&
                (status == 'Approved' || status == 'Rejected');
          }).length;
          return reviewed == 0
              ? const []
              : [
                  AppNotificationItem(
                    title: 'Site Visit review completed',
                    message:
                        '$reviewed Site Visit result(s) are ready to view.',
                    icon: Icons.fact_check_outlined,
                    color: const Color(0xFF16A34A),
                    targetRoute: routeTasks,
                  ),
                ];
        },
      ),
    ];
  }

  List<_NotificationSource> _forQC() => [
    _streamSource<List<FabricatorVerificationRecord>>(
      FabricatorVerificationFeature.watchRecords(),
      (records) {
        final pending = records.where((item) => item.isPending).length;
        return pending == 0
            ? const []
            : [
                AppNotificationItem(
                  title: 'Fabricator KYC queue',
                  message: '$pending fabricators are waiting for KYC approval.',
                  icon: Icons.precision_manufacturing_outlined,
                  color: const Color(0xFF7C3AED),
                  targetRoute: routeVendors,
                ),
              ];
      },
    ),
    _snapshotSource(
      _db
          .collection('vetting_forms')
          .where(
            'createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(
              DateTime.now().subtract(const Duration(days: 7)),
            ),
          )
          .snapshots(),
      (snap) => snap.docs.isEmpty
          ? const []
          : [
              AppNotificationItem(
                title: 'New vetting submissions',
                message:
                    '${snap.docs.length} vetting form(s) submitted '
                    'in the last 7 days — open Submissions to review.',
                icon: Icons.checklist_rounded,
                color: const Color(0xFF0EA5E9),
                targetRoute: routeVettingSubmissions,
              ),
            ],
    ),
  ];

  List<_NotificationSource> _forFinance() => [
    _snapshotSource(
      _db
          .collection('finance_transactions')
          .where('paymentStatus', isEqualTo: 'Due')
          .snapshots(),
      (snap) {
        if (snap.docs.isEmpty) return const [];
        final total = snap.docs.fold<double>(0, (acc, d) {
          final amount = (d.data()['amount'] as num?)?.toDouble() ?? 0;
          return acc + amount;
        });
        return [
          AppNotificationItem(
            title: 'Outstanding payments',
            message:
                '${snap.docs.length} transaction(s) marked Due — '
                'PKR ${total.toStringAsFixed(0)} outstanding.',
            icon: Icons.payments_outlined,
            color: const Color(0xFFD97706),
            targetRoute: routeFinancePayments,
          ),
        ];
      },
    ),
    // Salary log completeness needs two collections; we live-listen to
    // salary_logs for the current month and join in active employees on
    // each emit.
    _salaryLogsCompletenessSource(),
  ];

  _NotificationSource _salaryLogsCompletenessSource() {
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return _NotificationSource(
      stream: _db
          .collection('salary_logs')
          .where('month', isEqualTo: monthKey)
          .snapshots()
          .asyncMap((snap) async {
            try {
              final users = await _db
                  .collection('users')
                  .where('role', whereIn: kOfficeStaffRoles.toList())
                  .get();
              final activeEmployees = users.docs
                  .where((d) => (d.data()['isActive'] as bool?) != false)
                  .length;
              final missing = activeEmployees - snap.docs.length;
              if (missing <= 0) return const <AppNotificationItem>[];
              return [
                AppNotificationItem(
                  title: 'Salary logs incomplete for $monthKey',
                  message:
                      '$missing employee(s) still need a salary log entry '
                      'for this month.',
                  icon: Icons.receipt_long_outlined,
                  color: const Color(0xFF2563EB),
                  targetRoute: routeSalaryLogs,
                ),
              ];
            } catch (_) {
              return const <AppNotificationItem>[];
            }
          }),
    );
  }

  List<_NotificationSource> _forVettingOfficer(String? userId) {
    Query<Map<String, dynamic>> q = _db.collection('vetting_requests');
    if (userId != null && userId.isNotEmpty) {
      q = q.where('assignedTo', isEqualTo: userId);
    }
    return [
      _snapshotSource(q.snapshots(), (snap) {
        final items = <AppNotificationItem>[];
        final pending = snap.docs
            .where((d) => (d.data()['status'] ?? '').toString() == 'Pending')
            .length;
        final inProgress = snap.docs
            .where(
              (d) => (d.data()['status'] ?? '').toString() == 'In Progress',
            )
            .length;
        if (pending > 0) {
          items.add(
            AppNotificationItem(
              title: 'New vetting requests',
              message: '$pending requests are waiting to be started.',
              icon: Icons.fact_check_outlined,
              color: const Color(0xFFEA580C),
              targetRoute: routeVettingRequests,
            ),
          );
        }
        if (inProgress > 0) {
          items.add(
            AppNotificationItem(
              title: 'Complete active inspections',
              message: '$inProgress inspections are currently in progress.',
              icon: Icons.rule_folder_outlined,
              color: const Color(0xFF0284C7),
              targetRoute: routeVettingRequests,
            ),
          );
        }
        return items;
      }),
    ];
  }

  List<_NotificationSource> _forCX() => [
    _snapshotSource(
      _db
          .collection('tickets')
          .where('status', whereIn: ['Open', 'In Progress'])
          .snapshots(),
      (snap) {
        final items = <AppNotificationItem>[];
        final open = snap.docs
            .where((d) => (d.data()['status'] ?? '').toString() == 'Open')
            .length;
        final inProgress = snap.docs
            .where(
              (d) => (d.data()['status'] ?? '').toString() == 'In Progress',
            )
            .length;
        if (open > 0) {
          items.add(
            AppNotificationItem(
              title: 'New customer tickets',
              message: '$open tickets are waiting for first response.',
              icon: Icons.mark_chat_unread_outlined,
              color: const Color(0xFFDB2777),
              targetRoute: routeTickets,
            ),
          );
        }
        if (inProgress > 0) {
          items.add(
            AppNotificationItem(
              title: 'Follow up in-progress tickets',
              message: '$inProgress tickets require response updates.',
              icon: Icons.support_agent_outlined,
              color: const Color(0xFF0F766E),
              targetRoute: routeTickets,
            ),
          );
        }
        return items;
      },
    ),
    _snapshotSource(_db.collection('bid_projects').snapshots(), (snap) {
      if (snap.docs.isEmpty) return const [];
      return [
        AppNotificationItem(
          title: 'Live homeowner bids',
          message:
              '${snap.docs.length} active bid project(s) — '
              'check Bid Eye to assist homeowners.',
          icon: Icons.visibility_outlined,
          color: const Color(0xFF0EA5E9),
          targetRoute: routeBidEye,
        ),
      ];
    }),
  ];

  List<_NotificationSource> _forHR() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return [
      _NotificationSource(
        stream: _db
            .collection('attendance')
            .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end))
            .snapshots()
            .asyncMap((snap) async {
              try {
                final users = await _db
                    .collection('users')
                    .where('role', whereIn: kOfficeStaffRoles.toList())
                    .get();
                final activeEmployees = users.docs
                    .where((d) => (d.data()['isActive'] as bool?) != false)
                    .length;
                final checkedIn = snap.docs.length;
                final absentLikely = activeEmployees - checkedIn;
                final leaveCount = snap.docs.where((d) {
                  final s = (d.data()['status'] ?? '').toString();
                  return s == 'Leave';
                }).length;
                final items = <AppNotificationItem>[];
                if (absentLikely > 0) {
                  items.add(
                    AppNotificationItem(
                      title: 'Attendance follow-up',
                      message:
                          '$absentLikely employees have not checked in yet today.',
                      icon: Icons.event_busy_outlined,
                      color: const Color(0xFFD97706),
                      targetRoute: routeAttendance,
                    ),
                  );
                }
                if (leaveCount > 0) {
                  items.add(
                    AppNotificationItem(
                      title: 'Leave records today',
                      message: '$leaveCount employees are marked on leave.',
                      icon: Icons.beach_access_outlined,
                      color: const Color(0xFF0EA5E9),
                      targetRoute: routeAttendance,
                    ),
                  );
                }
                return items;
              } catch (_) {
                return const <AppNotificationItem>[];
              }
            }),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Cross-role messaging alerts (direct chats + HR inbox).
  // ---------------------------------------------------------------------------

  _NotificationSource _directChatsSource(String userId) {
    return _snapshotSource(
      _db
          .collection('chat_threads')
          .where('participants', arrayContains: userId)
          .snapshots(),
      (snap) {
        final directUnread = snap.docs.fold<int>(0, (acc, d) {
          final data = d.data();
          final unread =
              (data['unreadCounts'] as Map<String, dynamic>?) ?? const {};
          return acc + ((unread[userId] as num?)?.toInt() ?? 0);
        });
        if (directUnread <= 0) return const [];
        return [
          AppNotificationItem(
            title: 'Unread employee messages',
            message: '$directUnread unread message(s) in direct chats.',
            icon: Icons.forum_outlined,
            color: const Color(0xFF0EA5E9),
            targetRoute: routeMessaging,
          ),
        ];
      },
    );
  }

  _NotificationSource _hrChatsSource({
    required String role,
    required String userId,
  }) {
    if (role == 'hr') {
      return _snapshotSource(
        _db
            .collection('hr_threads')
            .where('status', whereIn: ['open', 'claimed'])
            .snapshots(),
        (snap) {
          final hrUnread = snap.docs.fold<int>(0, (acc, d) {
            final data = d.data();
            return acc + ((data['unreadHr'] as num?)?.toInt() ?? 0);
          });
          if (hrUnread <= 0) return const [];
          return [
            AppNotificationItem(
              title: 'Unread HR inbox messages',
              message: '$hrUnread unread message(s) in HR request inbox.',
              icon: Icons.contact_support_outlined,
              color: const Color(0xFFD97706),
              targetRoute: routeReachHr,
            ),
          ];
        },
      );
    }

    return _snapshotSource(
      _db
          .collection('hr_threads')
          .where('requesterId', isEqualTo: userId)
          .where('status', whereIn: ['open', 'claimed'])
          .snapshots(),
      (snap) {
        final requesterUnread = snap.docs.fold<int>(0, (acc, d) {
          final data = d.data();
          return acc + ((data['unreadRequester'] as num?)?.toInt() ?? 0);
        });
        if (requesterUnread <= 0) return const [];
        return [
          AppNotificationItem(
            title: 'Unread HR replies',
            message: '$requesterUnread unread message(s) from HR.',
            icon: Icons.mark_chat_read_outlined,
            color: const Color(0xFF7C3AED),
            targetRoute: routeReachHr,
          ),
        ];
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers.
  // ---------------------------------------------------------------------------

  _NotificationSource _snapshotSource(
    Stream<QuerySnapshot<Map<String, dynamic>>> stream,
    List<AppNotificationItem> Function(QuerySnapshot<Map<String, dynamic>>)
    mapper,
  ) {
    return _NotificationSource(
      stream: stream.map(mapper).handleError((Object _) => const []),
    );
  }

  _NotificationSource _streamSource<T>(
    Stream<T> stream,
    List<AppNotificationItem> Function(T) mapper,
  ) {
    return _NotificationSource(
      stream: stream.map(mapper).handleError((Object _) => const []),
    );
  }

  List<AppNotificationItem> _emptyAllClear() => const [
    AppNotificationItem(
      title: 'All clear',
      message: 'No pending workflow alerts right now.',
      icon: Icons.notifications_none_rounded,
      color: Color(0xFF6B7280),
      targetRoute: null,
    ),
  ];
}

class _NotificationSource {
  _NotificationSource({required this.stream});
  final Stream<List<AppNotificationItem>> stream;
}

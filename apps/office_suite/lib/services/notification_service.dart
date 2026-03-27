import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/constants/module_nav.dart';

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

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<AppNotificationItem>> streamForRole({
    required String role,
    required String? userId,
  }) async* {
    yield await _buildForRole(role: role, userId: userId);
    await for (final _ in Stream.periodic(const Duration(seconds: 30))) {
      yield await _buildForRole(role: role, userId: userId);
    }
  }

  Future<List<AppNotificationItem>> _buildForRole({
    required String role,
    required String? userId,
  }) async {
    final normalized = role.toLowerCase().replaceAll(' ', '');
    try {
      List<AppNotificationItem> core;
      if (normalized == 'fse') {
        core = await _forFSE(userId);
      } else if (normalized == 'qc') {
        core = await _forQC();
      } else if (normalized == 'vettingofficer') {
        core = await _forVettingOfficer(userId);
      } else if (normalized == 'cx') {
        core = await _forCX();
      } else if (normalized == 'hr') {
        core = await _forHR();
      } else if (normalized == 'salesmanager' || normalized == 'mag') {
        core = await _forSalesAndMAG();
      } else {
        core = await _forCommandRoles();
      }
      final messageAlerts = await _messagingAlertsForRole(
        role: normalized,
        userId: userId,
      );
      if (core.length == 1 && core.first.title == 'All clear' && messageAlerts.isNotEmpty) {
        core = [];
      }
      return [...core, ...messageAlerts];
    } catch (_) {
      return const [
        AppNotificationItem(
          title: 'Notifications unavailable',
          message: 'Could not refresh alerts right now.',
          icon: Icons.wifi_off_rounded,
          color: Colors.orange,
          targetRoute: null,
        ),
      ];
    }
  }

  Future<List<AppNotificationItem>> _messagingAlertsForRole({
    required String role,
    required String? userId,
  }) async {
    if (userId == null || userId.isEmpty) return const [];
    final alerts = <AppNotificationItem>[];

    final directChatsSnap = await _db
        .collection('chat_threads')
        .where('participants', arrayContains: userId)
        .get();
    final directUnread = directChatsSnap.docs.fold<int>(0, (acc, d) {
      final data = d.data();
      final unread = (data['unreadCounts'] as Map<String, dynamic>?) ?? const {};
      return acc + ((unread[userId] as num?)?.toInt() ?? 0);
    });
    if (directUnread > 0) {
      alerts.add(AppNotificationItem(
        title: 'Unread employee messages',
        message: '$directUnread unread message(s) in direct chats.',
        icon: Icons.forum_outlined,
        color: const Color(0xFF0EA5E9),
        targetRoute: routeMessaging,
      ));
    }

    if (role == 'hr') {
      final hrOpen = await _db
          .collection('hr_threads')
          .where('status', whereIn: ['open', 'claimed'])
          .get();
      final hrUnread = hrOpen.docs.fold<int>(0, (acc, d) {
        final data = d.data();
        return acc + ((data['unreadHr'] as num?)?.toInt() ?? 0);
      });
      if (hrUnread > 0) {
        alerts.add(AppNotificationItem(
          title: 'Unread HR inbox messages',
          message: '$hrUnread unread message(s) in HR request inbox.',
          icon: Icons.contact_support_outlined,
          color: const Color(0xFFD97706),
          targetRoute: routeReachHr,
        ));
      }
    } else {
      final myHr = await _db
          .collection('hr_threads')
          .where('requesterId', isEqualTo: userId)
          .where('status', whereIn: ['open', 'claimed'])
          .get();
      final requesterUnread = myHr.docs.fold<int>(0, (acc, d) {
        final data = d.data();
        return acc + ((data['unreadRequester'] as num?)?.toInt() ?? 0);
      });
      if (requesterUnread > 0) {
        alerts.add(AppNotificationItem(
          title: 'Unread HR replies',
          message: '$requesterUnread unread message(s) from HR.',
          icon: Icons.mark_chat_read_outlined,
          color: const Color(0xFF7C3AED),
          targetRoute: routeReachHr,
        ));
      }
    }
    return alerts;
  }

  Future<List<AppNotificationItem>> _forCommandRoles() async {
    final leads = await _db.collection('leads').get();
    final tasks = await _db.collection('tasks').get();
    final tickets = await _db.collection('tickets').get();

    final leadDocs = leads.docs.map((d) => d.data()).toList();
    final taskDocs = tasks.docs.map((d) => d.data()).toList();
    final ticketDocs = tickets.docs.map((d) => d.data()).toList();

    final newLeads =
        leadDocs.where((d) => (d['status'] ?? '').toString() == 'New').length;
    final pendingTasks = taskDocs
        .where((d) => (d['status'] ?? '').toString() == 'Pending')
        .length;
    final openTickets = ticketDocs.where((d) {
      final s = (d['status'] ?? '').toString();
      return s == 'Open' || s == 'In Progress';
    }).length;

    final items = <AppNotificationItem>[];
    if (newLeads > 0) {
      items.add(AppNotificationItem(
        title: 'New leads need assignment',
        message: '$newLeads new leads are waiting in pipeline.',
        icon: Icons.person_search_outlined,
        color: const Color(0xFF0EA5E9),
        targetRoute: routeLeads,
      ));
    }
    if (pendingTasks > 0) {
      items.add(AppNotificationItem(
        title: 'Pending tasks',
        message: '$pendingTasks tasks are still pending completion.',
        icon: Icons.task_alt_outlined,
        color: const Color(0xFF16A34A),
        targetRoute: routeTasks,
      ));
    }
    if (openTickets > 0) {
      items.add(AppNotificationItem(
        title: 'Customer tickets open',
        message: '$openTickets support tickets require follow-up.',
        icon: Icons.support_agent_outlined,
        color: const Color(0xFFDB2777),
        targetRoute: routeTickets,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forSalesAndMAG() async {
    final leads = await _db.collection('leads').get();
    final docs = leads.docs.map((d) => d.data()).toList();

    final newLeads = docs
        .where((d) => (d['status'] ?? '').toString() == 'New')
        .length;
    final assigned =
        docs.where((d) => (d['status'] ?? '').toString() == 'Assigned').length;
    final inProgress = docs
        .where((d) => (d['status'] ?? '').toString() == 'In Progress')
        .length;

    final items = <AppNotificationItem>[];
    if (newLeads > 0) {
      items.add(AppNotificationItem(
        title: 'New leads uploaded',
        message: '$newLeads new leads are available for assignment.',
        icon: Icons.trending_up_rounded,
        color: const Color(0xFF0284C7),
        targetRoute: routeLeads,
      ));
    }
    if (assigned > 0) {
      items.add(AppNotificationItem(
        title: 'Assigned leads',
        message: '$assigned leads are assigned to FSE.',
        icon: Icons.assignment_ind_outlined,
        color: const Color(0xFF7C3AED),
        targetRoute: routeLeads,
      ));
    }
    if (inProgress > 0) {
      items.add(AppNotificationItem(
        title: 'Active field visits',
        message: '$inProgress leads are in progress with FSE.',
        icon: Icons.engineering_outlined,
        color: const Color(0xFF0F766E),
        targetRoute: routeLeads,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forFSE(String? userId) async {
    if (userId == null || userId.isEmpty) return const [];
    final tasks = await _db
        .collection('tasks')
        .where('assignedTo', isEqualTo: userId)
        .get();
    final docs = tasks.docs.map((d) => d.data()).toList();

    final pending =
        docs.where((d) => (d['status'] ?? '').toString() == 'Pending').length;
    final inProgress = docs
        .where((d) => (d['status'] ?? '').toString() == 'In Progress')
        .length;
    final noAttachment = docs.where((d) {
      final status = (d['status'] ?? '').toString();
      final attachment = (d['attachmentUrl'] ?? '').toString();
      return status == 'Completed' && attachment.isEmpty;
    }).length;

    final items = <AppNotificationItem>[];
    if (pending > 0) {
      items.add(AppNotificationItem(
        title: 'Assigned tasks pending',
        message: '$pending tasks are waiting for your first update.',
        icon: Icons.assignment_late_outlined,
        color: const Color(0xFFD97706),
        targetRoute: routeTasks,
      ));
    }
    if (inProgress > 0) {
      items.add(AppNotificationItem(
        title: 'Continue in-progress tasks',
        message: '$inProgress tasks are currently in progress.',
        icon: Icons.engineering_outlined,
        color: const Color(0xFF2563EB),
        targetRoute: routeTasks,
      ));
    }
    if (noAttachment > 0) {
      items.add(AppNotificationItem(
        title: 'Upload task evidence',
        message: '$noAttachment completed tasks have no attachment.',
        icon: Icons.attachment_outlined,
        color: const Color(0xFF9333EA),
        targetRoute: routeTasks,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forQC() async {
    final vendors = await _db.collection('fabricators').get();
    final docs = vendors.docs.map((d) => d.data()).toList();
    final pending =
        docs.where((d) => (d['kycStatus'] ?? '').toString() == 'Pending').length;

    final items = <AppNotificationItem>[];
    if (pending > 0) {
      items.add(AppNotificationItem(
        title: 'Fabricator KYC queue',
        message: '$pending fabricators are waiting for KYC approval.',
        icon: Icons.precision_manufacturing_outlined,
        color: const Color(0xFF7C3AED),
        targetRoute: routeVendors,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forVettingOfficer(String? userId) async {
    Query<Map<String, dynamic>> q = _db.collection('vetting_requests');
    if (userId != null && userId.isNotEmpty) {
      q = q.where('assignedTo', isEqualTo: userId);
    }
    final snap = await q.get();
    final docs = snap.docs.map((d) => d.data()).toList();

    final pending =
        docs.where((d) => (d['status'] ?? '').toString() == 'Pending').length;
    final inProgress = docs
        .where((d) => (d['status'] ?? '').toString() == 'In Progress')
        .length;

    final items = <AppNotificationItem>[];
    if (pending > 0) {
      items.add(AppNotificationItem(
        title: 'New vetting requests',
        message: '$pending requests are waiting to be started.',
        icon: Icons.fact_check_outlined,
        color: const Color(0xFFEA580C),
        targetRoute: routeVettingRequests,
      ));
    }
    if (inProgress > 0) {
      items.add(AppNotificationItem(
        title: 'Complete active inspections',
        message: '$inProgress inspections are currently in progress.',
        icon: Icons.rule_folder_outlined,
        color: const Color(0xFF0284C7),
        targetRoute: routeVettingRequests,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forCX() async {
    final tickets = await _db.collection('tickets').get();
    final docs = tickets.docs.map((d) => d.data()).toList();

    final open =
        docs.where((d) => (d['status'] ?? '').toString() == 'Open').length;
    final inProgress = docs
        .where((d) => (d['status'] ?? '').toString() == 'In Progress')
        .length;

    final items = <AppNotificationItem>[];
    if (open > 0) {
      items.add(AppNotificationItem(
        title: 'New customer tickets',
        message: '$open tickets are waiting for first response.',
        icon: Icons.mark_chat_unread_outlined,
        color: const Color(0xFFDB2777),
        targetRoute: routeTickets,
      ));
    }
    if (inProgress > 0) {
      items.add(AppNotificationItem(
        title: 'Follow up in-progress tickets',
        message: '$inProgress tickets require response updates.',
        icon: Icons.support_agent_outlined,
        color: const Color(0xFF0F766E),
        targetRoute: routeTickets,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  Future<List<AppNotificationItem>> _forHR() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final todayAttendance = await _db
        .collection('attendance')
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();
    final users = await _db.collection('users').get();

    final activeEmployees = users.docs
        .where((d) => (d.data()['isActive'] as bool?) != false)
        .length;
    final checkedIn = todayAttendance.docs.length;
    final absentLikely = activeEmployees - checkedIn;

    final leaveCount = todayAttendance.docs.where((d) {
      final s = (d.data()['status'] ?? '').toString();
      return s == 'Leave';
    }).length;

    final items = <AppNotificationItem>[];
    if (absentLikely > 0) {
      items.add(AppNotificationItem(
        title: 'Attendance follow-up',
        message:
            '$absentLikely employees have not checked in yet today.',
        icon: Icons.event_busy_outlined,
        color: const Color(0xFFD97706),
        targetRoute: routeAttendance,
      ));
    }
    if (leaveCount > 0) {
      items.add(AppNotificationItem(
        title: 'Leave records today',
        message: '$leaveCount employees are marked on leave.',
        icon: Icons.beach_access_outlined,
        color: const Color(0xFF0EA5E9),
        targetRoute: routeAttendance,
      ));
    }
    return _fallbackIfEmpty(items);
  }

  List<AppNotificationItem> _fallbackIfEmpty(List<AppNotificationItem> items) {
    if (items.isNotEmpty) return items;
    return const [
      AppNotificationItem(
        title: 'All clear',
        message: 'No pending workflow alerts right now.',
        icon: Icons.notifications_none_rounded,
        color: Color(0xFF6B7280),
        targetRoute: null,
      ),
    ];
  }
}

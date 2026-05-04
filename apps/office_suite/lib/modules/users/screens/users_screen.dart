import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:office_suite/screens/create_user_screen.dart';
import 'package:office_suite/screens/employee_profile_screen.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({
    super.key,

    /// Pass the role of the logged-in user so the screen knows if editing is allowed.
    this.viewerRole = '',
  });

  final String viewerRole;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

bool _canEditRole(String role) {
  final r = role.toLowerCase();
  return r == 'superadmin' ||
      r == 'admin' ||
      r == 'operationsmanager' ||
      r == 'hr';
}

class _UsersScreenState extends State<UsersScreen> {
  final UserManagementService _service = UserManagementService();
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
        () => setState(() => _search = _searchCtrl.text.toLowerCase().trim()));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Header bar ────────────────────────────────────────────────────
          Container(
            color: primary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxWidth < 740;
              final title = Row(
                children: [
                  const Icon(Icons.people, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Employee Management',
                          style: AppText.h2.copyWith(color: Colors.white),
                        ),
                        Text(
                          'Tap employee to open profile',
                          style: AppText.label.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              );
              final button = FilledButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CreateUserScreen()),
                  );
                },
                icon: const Icon(Icons.person_add, size: 16),
                label: const Text('New Employee'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: primary,
                ),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    title,
                    const SizedBox(height: 8),
                    button,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 12),
                  button,
                ],
              );
            }),
          ),

          // ── Search bar ────────────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by name or Employee ID…',
                prefixIcon: const Icon(Icons.search, size: 18),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _search = '');
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),
          const Divider(height: 1),

          // ── Employee list ─────────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.getUsersStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                var docs = snapshot.data?.docs ?? [];

                // Client-side filter by search
                if (_search.isNotEmpty) {
                  docs = docs.where((doc) {
                    final d = doc.data();
                    final name = (d['name'] as String? ?? '').toLowerCase();
                    final empId =
                        (d['employeeId'] as String? ?? '').toLowerCase();
                    return name.contains(_search) || empId.contains(_search);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off,
                            size: 56, color: Colors.grey[300]),
                        const SizedBox(height: 12),
                        Text(
                          _search.isNotEmpty
                              ? 'No employees match "$_search"'
                              : 'No employees yet.',
                          style: AppText.h3
                              .copyWith(color: AppColors.textSecondary),
                        ),
                        if (_search.isEmpty) ...[
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CreateUserScreen()),
                            ),
                            icon: const Icon(Icons.person_add),
                            label: const Text('Create first employee'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                final canEdit = _canEditRole(widget.viewerRole);
                return ListView.builder(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final docId = doc.id;
                    return _UserTile(
                      data: data,
                      docId: docId,
                      service: _service,
                      canEdit: canEdit,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Employee tile ────────────────────────────────────────────────────────────

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.data,
    required this.docId,
    required this.service,
    this.canEdit = false,
  });

  final Map<String, dynamic> data;
  final String docId;
  final UserManagementService service;
  final bool canEdit;

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return 'Super Admin';
      case 'operationsmanager':
        return 'Admin / Ops Manager';
      case 'mag':
      case 'magmanager':
        return 'MA&G';
      case 'salesmanager':
        return 'Sales Manager';
      case 'fse':
        return 'Field Sales Executive';
      case 'qc':
        return 'Quality Control';
      case 'vettingofficer':
        return 'Vetting Officer';
      case 'cx':
        return 'Customer Experience';
      case 'hr':
        return 'Human Resources';
      default:
        return role;
    }
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return Colors.deepPurple;
      case 'operationsmanager':
        return Colors.indigo;
      case 'mag':
      case 'magmanager':
        return Colors.teal;
      case 'salesmanager':
        return Colors.blue;
      case 'fse':
        return Colors.green;
      case 'qc':
        return Colors.orange;
      case 'vettingofficer':
        return Colors.brown;
      case 'cx':
        return Colors.pink;
      case 'hr':
        return Colors.cyan.shade800;
      default:
        return Colors.grey;
    }
  }

  void _openProfile(BuildContext context) {
    final role = data['role'] as String? ?? '';
    final name = data['name'] as String? ?? 'Employee';
    final employeeId = data['employeeId'] as String? ?? docId;
    final baseSalary = (data['baseSalary'] as num?)?.toDouble();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmployeeProfileScreen(
          userId: docId,
          name: name,
          role: role,
          employeeId: employeeId,
          overrideBaseSalary: baseSalary,
          canEdit: canEdit,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = data['role'] as String? ?? 'Unknown';
    final employeeId = data['employeeId'] as String? ?? '';
    final name = ((data['fullName'] as String?)?.trim().isNotEmpty ?? false)
        ? (data['fullName'] as String).trim()
        : ((data['name'] as String?)?.trim().isNotEmpty ?? false)
            ? (data['name'] as String).trim()
            : 'Unnamed';
    final email = data['email'] as String? ?? '';
    final phone = data['phone'] as String? ?? '';
    final isActive = data['isActive'] as bool? ?? true;
    final uid = data['uid'] as String? ?? docId;
    final salary = data['baseSalary'] ?? 0;
    final color = _roleColor(role);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _openProfile(context),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const SizedBox(width: 14),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + inactive badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(name,
                              style: AppText.h3,
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (!isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('INACTIVE',
                                style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Role chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _roleLabel(role),
                        style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Employee ID — tap to copy
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: employeeId));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('Copied: $employeeId'),
                          duration: const Duration(seconds: 2),
                        ));
                      },
                      child: Row(
                        children: [
                          Icon(Icons.badge, size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(employeeId,
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  letterSpacing: 0.8)),
                          const SizedBox(width: 4),
                          Icon(Icons.copy, size: 10, color: Colors.grey[400]),
                        ],
                      ),
                    ),

                    if (phone.isNotEmpty)
                      _SubRow(
                          Icons.phone_outlined, phone, Colors.grey.shade600),
                    _SubRow(Icons.payments_outlined, 'PKR ${salary.toString()}',
                        Colors.grey.shade600),
                  ],
                ),
              ),

              // Profile + options menu
              Column(
                children: [
                  IconButton(
                    icon: Icon(Icons.account_circle_outlined,
                        color: color, size: 22),
                    tooltip: 'View Profile',
                    onPressed: () => _openProfile(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(height: 4),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert,
                        color: Colors.grey[500], size: 18),
                    tooltip: 'Options',
                    onSelected: (action) async {
                      if (action == 'profile') {
                        _openProfile(context);
                      } else if (action == 'deactivate') {
                        await service.deactivateUser(uid);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('User deactivated')));
                        }
                      } else if (action == 'reactivate') {
                        await service.reactivateUser(uid);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('User reactivated')));
                        }
                      } else if (action == 'copy_id') {
                        Clipboard.setData(ClipboardData(text: employeeId));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copied: $employeeId')));
                        }
                      } else if (action == 'copy_email') {
                        Clipboard.setData(ClipboardData(text: email));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copied: $email')));
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'profile',
                          child: ListTile(
                              leading: Icon(Icons.account_circle_outlined),
                              title: Text('View Profile'),
                              dense: true)),
                      const PopupMenuItem(
                          value: 'copy_id',
                          child: ListTile(
                              leading: Icon(Icons.badge_outlined),
                              title: Text('Copy Employee ID'),
                              dense: true)),
                      const PopupMenuItem(
                          value: 'copy_email',
                          child: ListTile(
                              leading: Icon(Icons.email_outlined),
                              title: Text('Copy Login Email'),
                              dense: true)),
                      if (isActive)
                        const PopupMenuItem(
                            value: 'deactivate',
                            child: ListTile(
                                leading: Icon(Icons.block, color: Colors.red),
                                title: Text('Deactivate',
                                    style: TextStyle(color: Colors.red)),
                                dense: true))
                      else
                        const PopupMenuItem(
                            value: 'reactivate',
                            child: ListTile(
                                leading: Icon(Icons.check_circle,
                                    color: Colors.green),
                                title: Text('Reactivate',
                                    style: TextStyle(color: Colors.green)),
                                dense: true)),
                    ],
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

class _SubRow extends StatelessWidget {
  const _SubRow(this.icon, this.text, this.color);
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}

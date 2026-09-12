import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:office_suite/screens/create_user_screen.dart';
import 'package:office_suite/screens/employee_profile_screen.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/features/user_management/domain/user_management_policy.dart';
import 'package:office_suite/features/employee_password/presentation/change_employee_password_dialog.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({
    super.key,

    /// Pass the role of the logged-in user so the screen knows if editing is allowed.
    this.viewerRole = '',
    this.viewerRoles = const [],
  });

  final String viewerRole;
  final List<String> viewerRoles;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen>
    with TickerProviderStateMixin {
  final UserManagementService _service = UserManagementService();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  final Set<String> _employeeIdRepairQueue = <String>{};
  String _search = '';
  bool _searchFocused = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase().trim()),
    );
    _searchFocus.addListener(
      () => setState(() => _searchFocused = _searchFocus.hasFocus),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _confirmLegacyCleanup(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> legacyDocs,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove legacy demo employees?'),
        content: Text(
          'This will permanently delete ${legacyDocs.length} demo employee '
          'profile${legacyDocs.length == 1 ? '' : 's'} (accounts created by '
          'the old portal seed or with @crm.pk emails). The Firebase Auth '
          'accounts will remain but lose all access. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Delete ${legacyDocs.length}'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    var ok = 0;
    var failed = 0;
    for (final doc in legacyDocs) {
      try {
        await _service.deleteUser(doc.id);
        ok++;
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? 'Removed $ok legacy employee${ok == 1 ? '' : 's'}.'
              : 'Removed $ok, failed $failed. Check rules / network.',
        ),
      ),
    );
  }

  void _queueEmployeeIdRepairs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    for (final doc in docs) {
      if (_employeeIdRepairQueue.contains(doc.id)) continue;
      final data = doc.data();
      final role = (data['role'] as String? ?? '').trim();
      final employeeId = (data['employeeId'] as String? ?? '').trim();
      if (role.isEmpty ||
          looksLikeGeneratedOfficeEmployeeId(employeeId, role)) {
        continue;
      }
      _employeeIdRepairQueue.add(doc.id);
      Future<void>(() async {
        try {
          await _service.repairEmployeeIdIfNeeded(uid: doc.id, data: data);
        } finally {
          _employeeIdRepairQueue.remove(doc.id);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Header bar ────────────────────────────────────────────────────
          _EmployeeHero(
            animation: _ambientController,
            entrance: _entranceController,
            primary: primary,
            onCreateEmployee:
                !canManageOfficeUsers([
                  widget.viewerRole,
                  ...widget.viewerRoles,
                ])
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateUserScreen(),
                      ),
                    );
                  },
          ),

          // ── Search bar ────────────────────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
              _searchFocused ? 30 : 24,
              16,
              _searchFocused ? 30 : 24,
              16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _searchFocus,
                  decoration: InputDecoration(
                    hintText: 'Search employees by name or employee ID',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: _searchFocused
                        ? const Color(0xFFEDF7F2)
                        : const Color(0xFFF4F8F6),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),

          // ── Employee list ─────────────────────────────────────────────────
          Expanded(
            child:
                StreamBuilder<
                  List<QueryDocumentSnapshot<Map<String, dynamic>>>
                >(
                  stream: _service.getOfficeStaffStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final canEdit = canManageOfficeUsers([
                      widget.viewerRole,
                      ...widget.viewerRoles,
                    ]);
                    final isSuperAdmin = canEdit;
                    var docs = snapshot.data ?? [];
                    if (canEdit) _queueEmployeeIdRepairs(docs);

                    final legacyDocs = isSuperAdmin
                        ? docs
                              .where(
                                (d) =>
                                    UserManagementService.isLegacyDemoEmployee(
                                      d.data(),
                                    ),
                              )
                              .toList()
                        : const <QueryDocumentSnapshot<Map<String, dynamic>>>[];

                    // Client-side filter by search
                    if (_search.isNotEmpty) {
                      docs = docs.where((doc) {
                        final d = doc.data();
                        final name = (d['name'] as String? ?? '').toLowerCase();
                        final empId = (d['employeeId'] as String? ?? '')
                            .toLowerCase();
                        return name.contains(_search) ||
                            empId.contains(_search) ||
                            doc.id.toLowerCase().contains(_search);
                      }).toList();
                    }

                    if (docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 56,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _search.isNotEmpty
                                  ? 'No employees match "$_search"'
                                  : 'No employees yet.',
                              style: AppText.h3.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (_search.isEmpty && canEdit) ...[
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const CreateUserScreen(),
                                  ),
                                ),
                                icon: const Icon(Icons.person_add),
                                label: const Text('Create first employee'),
                              ),
                            ],
                          ],
                        ),
                      );
                    }
                    final canDelete = isSuperAdmin;
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 1180 ? 2 : 1;
                        return GridView.builder(
                          padding: EdgeInsets.all(adaptivePagePadding(context)),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: 18,
                                mainAxisSpacing: 18,
                                childAspectRatio: columns == 2
                                    ? 4.9
                                    : constraints.maxWidth >= 700
                                    ? 6.6
                                    : 3.25,
                              ),
                          itemCount:
                              docs.length + (legacyDocs.isNotEmpty ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (legacyDocs.isNotEmpty && index == 0) {
                              return _LegacyCleanupBanner(
                                count: legacyDocs.length,
                                onPressed: () =>
                                    _confirmLegacyCleanup(context, legacyDocs),
                              );
                            }
                            final adjusted = legacyDocs.isNotEmpty
                                ? index - 1
                                : index;
                            final doc = docs[adjusted];
                            final start = (adjusted * 0.055).clamp(0.0, 0.68);
                            final animation = CurvedAnimation(
                              parent: _entranceController,
                              curve: Interval(
                                start,
                                (start + 0.34).clamp(0.0, 1.0),
                                curve: Curves.easeOutCubic,
                              ),
                            );
                            return _UserTile(
                              data: doc.data(),
                              docId: doc.id,
                              service: _service,
                              animation: animation,
                              canEdit: canEdit,
                              canEditJoinDate: canEdit,
                              canDelete: canDelete,
                              canChangePassword: canEdit,
                            );
                          },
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

// ─── Legacy cleanup banner ────────────────────────────────────────────────────

class _EmployeeHero extends StatelessWidget {
  const _EmployeeHero({
    required this.animation,
    required this.entrance,
    required this.primary,
    required this.onCreateEmployee,
  });

  final Animation<double> animation;
  final Animation<double> entrance;
  final Color primary;
  final VoidCallback? onCreateEmployee;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([animation, entrance]),
      builder: (context, _) {
        final reveal = Curves.easeOutCubic.transform(entrance.value);
        final drift = animation.value;
        return Transform.translate(
          offset: Offset(0, 18 * (1 - reveal)),
          child: Opacity(
            opacity: reveal,
            child: Container(
              height: 142,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0C4436),
                    Color(0xFF17644D),
                    Color(0xFF2E8062),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -42 + (drift * 18),
                    top: -105 + (drift * 12),
                    child: const _HeroOrb(size: 250, opacity: .09),
                  ),
                  Positioned(
                    right: 245 - (drift * 14),
                    bottom: -92 + (drift * 10),
                    child: const _HeroOrb(size: 170, opacity: .07),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 22,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(21),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .2),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .12),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.groups_2_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Employee Management',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.5,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  'Build your team, manage roles and keep every profile payroll-ready.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .78),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 13),
                                const Row(
                                  children: [
                                    _HeroPill(
                                      icon: Icons.verified_user_outlined,
                                      label: 'Secure profiles',
                                    ),
                                    SizedBox(width: 8),
                                    _HeroPill(
                                      icon: Icons.auto_awesome_rounded,
                                      label: 'Live workforce',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _AnimatedCreateButton(
                            color: primary,
                            onPressed: onCreateEmployee,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroOrb extends StatelessWidget {
  const _HeroOrb({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 2,
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: .13)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFB7F2D4), size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedCreateButton extends StatefulWidget {
  const _AnimatedCreateButton({required this.color, required this.onPressed});
  final Color color;
  final VoidCallback? onPressed;

  @override
  State<_AnimatedCreateButton> createState() => _AnimatedCreateButtonState();
}

class _AnimatedCreateButtonState extends State<_AnimatedCreateButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.04 : 1,
        duration: const Duration(milliseconds: 180),
        child: FilledButton.icon(
          onPressed: widget.onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: widget.color,
            elevation: _hovered ? 8 : 2,
            shadowColor: Colors.black45,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
          label: const Text(
            'New Employee',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class _LegacyCleanupBanner extends StatelessWidget {
  const _LegacyCleanupBanner({required this.count, required this.onPressed});
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.amber.shade50,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.amber.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count legacy demo employee${count == 1 ? '' : 's'} '
                    'detected',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Accounts created by the old portal seed or with '
                    '@crm.pk emails. Tap to remove.',
                    style: AppText.label.copyWith(color: Colors.amber.shade900),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.amber.shade800,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.delete_sweep, size: 18),
              label: const Text('Clean up'),
            ),
          ],
        ),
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
    required this.animation,
    this.canEdit = false,
    this.canEditJoinDate = false,
    this.canDelete = false,
    this.canChangePassword = false,
  });

  final Map<String, dynamic> data;
  final String docId;
  final UserManagementService service;
  final Animation<double> animation;
  final bool canEdit;
  final bool canEditJoinDate;
  final bool canDelete;
  final bool canChangePassword;

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return 'Super Admin';
      case 'cto':
        return 'Chief Technology Officer';
      case 'operationsmanager':
        return 'Admin / Ops Manager';
      case 'mag':
      case 'magmanager':
        return 'Market Analysis & Growth';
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
      case 'technologydevelopment':
        return 'Technology Development';
      default:
        return role;
    }
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
      case 'cto':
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
      case 'technologydevelopment':
        return Colors.blueGrey;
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
          canEditJoinDate: canEditJoinDate,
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
    final hasOfficialEmployeeId = looksLikeGeneratedOfficeEmployeeId(
      employeeId,
      role,
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .22),
          end: Offset.zero,
        ).animate(animation),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 10,
          shadowColor: const Color(0xFF0B4939).withValues(alpha: .12),
          surfaceTintColor: Colors.white,
          color: const Color(0xFFFBFDFB),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFFDCE8E1)),
          ),
          child: InkWell(
            onTap: () => _openProfile(context),
            hoverColor: color.withValues(alpha: 0.075),
            splashColor: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color.withValues(alpha: .22),
                          color.withValues(alpha: .08),
                        ],
                      ),
                      border: Border.all(color: color.withValues(alpha: .24)),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: .16),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: AppText.h3.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.2,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _StatusPill(isActive: isActive),
                          ],
                        ),
                        const SizedBox(height: 7),

                        // Role chip
                        Wrap(
                          spacing: 8,
                          runSpacing: 7,
                          children: [
                            _LuxuryInfoChip(
                              icon: Icons.work_outline_rounded,
                              label: _roleLabel(role),
                              color: color,
                            ),
                            _LuxuryInfoChip(
                              icon: Icons.payments_outlined,
                              label: 'PKR ${salary.toString()}',
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),

                        // Employee ID — tap to copy
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: employeeId));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Copied: $employeeId'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              Icon(
                                hasOfficialEmployeeId
                                    ? Icons.badge
                                    : Icons.warning_amber_rounded,
                                size: 12,
                                color: hasOfficialEmployeeId
                                    ? Colors.grey[600]
                                    : Colors.orange.shade700,
                              ),
                              const SizedBox(width: 4),
                              if (!hasOfficialEmployeeId)
                                Text(
                                  'Old ID ',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.orange.shade800,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              Text(
                                employeeId,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                  color: hasOfficialEmployeeId
                                      ? AppColors.textSecondary
                                      : Colors.orange.shade900,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.copy,
                                size: 10,
                                color: Colors.grey[400],
                              ),
                            ],
                          ),
                        ),

                        if (phone.isNotEmpty)
                          _SubRow(
                            Icons.phone_outlined,
                            phone,
                            Colors.grey.shade600,
                          ),
                      ],
                    ),
                  ),

                  // Profile + options menu
                  Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.arrow_outward_rounded,
                            color: color,
                            size: 19,
                          ),
                          tooltip: 'Open profile',
                          onPressed: () => _openProfile(context),
                          padding: const EdgeInsets.all(8),
                          constraints: const BoxConstraints(),
                        ),
                      ),
                      const SizedBox(height: 4),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: Colors.grey[500],
                          size: 18,
                        ),
                        tooltip: 'Options',
                        onSelected: (action) async {
                          if (action == 'profile') {
                            _openProfile(context);
                          } else if (action == 'change_password') {
                            await showChangeEmployeePasswordDialog(
                              context,
                              targetUid: docId,
                              employeeName: name,
                              employeeId: employeeId.isEmpty
                                  ? docId
                                  : employeeId,
                            );
                          } else if (action == 'deactivate') {
                            await service.deactivateUser(uid);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('User deactivated'),
                                ),
                              );
                            }
                          } else if (action == 'reactivate') {
                            await service.reactivateUser(uid);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('User reactivated'),
                                ),
                              );
                            }
                          } else if (action == 'delete') {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete this employee?'),
                                content: Text(
                                  'This permanently removes $name from the '
                                  'Office Suite. The Firebase Auth login is '
                                  'kept but will lose all access. Continue?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.red,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              try {
                                await service.deleteUser(docId);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Deleted $name')),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Delete failed: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            }
                          } else if (action == 'copy_id') {
                            Clipboard.setData(ClipboardData(text: employeeId));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Copied: $employeeId')),
                              );
                            }
                          } else if (action == 'repair_id') {
                            try {
                              final repaired = await service
                                  .repairEmployeeIdIfNeeded(
                                    uid: docId,
                                    data: data,
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      repaired == null
                                          ? 'Employee ID is already correct'
                                          : 'Employee ID updated: $repaired',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Employee ID repair failed: $e',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          } else if (action == 'copy_email') {
                            Clipboard.setData(ClipboardData(text: email));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Copied: $email')),
                              );
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          if (canChangePassword && isActive)
                            const PopupMenuItem(
                              value: 'change_password',
                              child: ListTile(
                                leading: Icon(Icons.lock_reset_rounded),
                                title: Text('Change password'),
                                dense: true,
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'profile',
                            child: ListTile(
                              leading: Icon(Icons.account_circle_outlined),
                              title: Text('View Profile'),
                              dense: true,
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'copy_id',
                            child: ListTile(
                              leading: Icon(Icons.badge_outlined),
                              title: Text('Copy Employee ID'),
                              dense: true,
                            ),
                          ),
                          if (canEdit && !hasOfficialEmployeeId)
                            const PopupMenuItem(
                              value: 'repair_id',
                              child: ListTile(
                                leading: Icon(
                                  Icons.auto_fix_high_rounded,
                                  color: AppColors.primary,
                                ),
                                title: Text('Fix Employee ID'),
                                dense: true,
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'copy_email',
                            child: ListTile(
                              leading: Icon(Icons.email_outlined),
                              title: Text('Copy Login Email'),
                              dense: true,
                            ),
                          ),
                          if (isActive)
                            const PopupMenuItem(
                              value: 'deactivate',
                              child: ListTile(
                                leading: Icon(Icons.block, color: Colors.red),
                                title: Text(
                                  'Deactivate',
                                  style: TextStyle(color: Colors.red),
                                ),
                                dense: true,
                              ),
                            )
                          else
                            const PopupMenuItem(
                              value: 'reactivate',
                              child: ListTile(
                                leading: Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                                title: Text(
                                  'Reactivate',
                                  style: TextStyle(color: Colors.green),
                                ),
                                dense: true,
                              ),
                            ),
                          if (canDelete)
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: Icon(
                                  Icons.delete_forever,
                                  color: Colors.red,
                                ),
                                title: Text(
                                  'Delete (permanent)',
                                  style: TextStyle(color: Colors.red),
                                ),
                                dense: true,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF0EA35B) : Colors.red.shade600;
    final bg = isActive ? const Color(0xFFE9F9F0) : Colors.red.shade50;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .16)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'ACTIVE' : 'INACTIVE',
            style: TextStyle(
              fontSize: 9,
              color: color,
              fontWeight: FontWeight.w900,
              letterSpacing: .2,
            ),
          ),
        ],
      ),
    );
  }
}

class _LuxuryInfoChip extends StatelessWidget {
  const _LuxuryInfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: .15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

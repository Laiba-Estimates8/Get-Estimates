import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';

const _dashboardPrimary = Color(0xFF4F9672);
const _dashboardPrimaryDark = Color(0xFF3F7F62);
const _dashboardSurface = Color(0xFFFFFFFF);
const _dashboardText = Color(0xFF16222A);
const _dashboardMuted = Color(0xFF5F7380);
const _dashboardBorder = Color(0xFFDCE7EE);

class ArchitectDashboardScreen extends StatefulWidget {
  const ArchitectDashboardScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  State<ArchitectDashboardScreen> createState() =>
      _ArchitectDashboardScreenState();
}

class _ArchitectDashboardScreenState extends State<ArchitectDashboardScreen> {
  final _store = ArchitectWorkspaceStore.instance;
  int _selectedView = 0;
  String _leadFilter = 'All';
  String _performanceRange = '30D';

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) => SafeArea(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - value)),
              child: child,
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                children: [
                  _CircleButton(
                    icon: Icons.menu_rounded,
                    onTap: widget.onMenuTap ?? () {},
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good morning, ${_store.profileName}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _dashboardText,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          _store.profileRole,
                          style: TextStyle(color: _dashboardMuted),
                        ),
                      ],
                    ),
                  ),
                  _CircleButton(onTap: () => _showNotifications(context)),
                ],
              ),
              const SizedBox(height: 20),
              _ProfileHero(
                store: _store,
                onTap: () => _message('Profile editor coming next'),
              ),
              const SizedBox(height: 18),
              _SegmentedControl(
                selected: _selectedView,
                onChanged: (value) => setState(() => _selectedView = value),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: switch (_selectedView) {
                  0 => _overview(),
                  1 => _leads(),
                  _ => _portfolio(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showNotifications(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _dashboardSurface,
      builder: (sheetContext) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('targetUserId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              final docs = [...?snapshot.data?.docs]
                ..sort(
                  (a, b) =>
                      _notificationTime(b).compareTo(_notificationTime(a)),
                );
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _dashboardText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (snapshot.hasError)
                        const Text(
                          'Notifications are temporarily unavailable.',
                        ),
                      if (!snapshot.hasError && docs.isEmpty)
                        const Text(
                          'No notifications yet.',
                          style: TextStyle(color: _dashboardMuted),
                        ),
                      ...docs.take(5).map((doc) {
                        final data = doc.data();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFEAF4EF),
                            child: Icon(
                              Icons.verified,
                              color: _dashboardPrimaryDark,
                            ),
                          ),
                          title: Text(
                            (data['title'] ?? 'Account update').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            (data['body'] ?? data['message'] ?? '').toString(),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }

  static DateTime _notificationTime(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final value = doc.data()['createdAt'];
    return value is Timestamp
        ? value.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);
  }

  Widget _overview() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _inquiriesStream(),
    builder: (context, snapshot) {
      final inquiries =
          snapshot.data?.docs ??
          const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      final recent = inquiries.take(2).toList();
      return Column(
        key: const ValueKey('overview'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'New leads',
                  value: '${inquiries.length}',
                  icon: Icons.inbox_outlined,
                  highlighted: true,
                  onTap: () => setState(() => _selectedView = 1),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _Metric(
                  label: 'Active projects',
                  value: '${_store.projects.length}',
                  icon: Icons.architecture,
                  onTap: () => _message('Opening your active projects'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Portfolio views',
                  value: '${_store.portfolio.length}',
                  icon: Icons.visibility_outlined,
                  onTap: () => _message('Portfolio analytics opened'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _Metric(
                  label: 'Client rating',
                  value: '—',
                  icon: Icons.star_outline,
                  onTap: () => _message('Client reviews opened'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _PerformanceCard(
            selectedRange: _performanceRange,
            onRangeChanged: (range) =>
                setState(() => _performanceRange = range),
          ),
          const SizedBox(height: 24),
          _Header(
            title: 'Recent inquiries',
            action: 'View all',
            onTap: () => setState(() => _selectedView = 1),
          ),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            const Text(
              'No homeowner inquiries yet.',
              style: TextStyle(color: _dashboardMuted),
            )
          else
            ...recent.map((doc) => _inquiryLead(doc)),
        ],
      );
    },
  );

  Stream<QuerySnapshot<Map<String, dynamic>>> _inquiriesStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .where('architectUid', isEqualTo: uid)
        .snapshots();
  }

  _Lead _inquiryLead(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['homeownerName'] ?? data['name'] ?? 'Homeowner')
        .toString();
    final detail =
        (data['projectType'] ?? data['message'] ?? 'New consultation request')
            .toString();
    final status = (data['status'] ?? 'New').toString();
    return _Lead(
      name: name,
      detail: detail,
      status: status,
      onTap: () => _message('Inquiry opened'),
    );
  }

  Widget _leads() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _inquiriesStream(),
      builder: (context, snapshot) {
        final inquiries =
            snapshot.data?.docs ??
            const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final filters = ['All', 'New', 'Review', 'Quoted'];
        final filtered = _leadFilter == 'All'
            ? inquiries
            : inquiries
                  .where(
                    (doc) =>
                        (doc.data()['status'] ?? '').toString().toLowerCase() ==
                        _leadFilter.toLowerCase(),
                  )
                  .toList();
        return Column(
          key: const ValueKey('leads'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Homeowner inquiries',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _dashboardText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${filtered.length} inquiries',
              style: const TextStyle(color: _dashboardMuted),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in filters)
                    _Filter(
                      label: item,
                      selected: _leadFilter == item,
                      onTap: () => setState(() => _leadFilter = item),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              const Text(
                'No inquiries in this view.',
                style: TextStyle(color: _dashboardMuted),
              )
            else
              ...filtered.map((doc) => _inquiryLead(doc)),
          ],
        );
      },
    );
  }

  Widget _portfolio() => Column(
    key: const ValueKey('portfolio'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Header(
        title: 'Your studio portfolio',
        action: 'Add project',
        onTap: () => _message('Portfolio upload selected'),
      ),
      const SizedBox(height: 12),
      if (_store.portfolio.isEmpty)
        const Text(
          'Add a portfolio project to showcase your work.',
          style: TextStyle(color: _dashboardMuted),
        )
      else
        SizedBox(
          height: 218,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final item in _store.portfolio)
                _Portfolio(
                  title: item.title,
                  detail: item.detail,
                  image: item.imagePath ?? '',
                ),
            ],
          ),
        ),
      const SizedBox(height: 20),
      _Action(
        icon: Icons.add_photo_alternate_outlined,
        title: 'Add another project',
        detail: 'Increase your profile visibility',
        onTap: () => _message('Portfolio upload selected'),
      ),
    ],
  );

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.store, required this.onTap});
  final ArchitectWorkspaceStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _dashboardPrimaryDark,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFFEAF4EF),
                  child: Icon(Icons.architecture, color: _dashboardPrimaryDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.studioName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        store.profileRole,
                        style: TextStyle(
                          color: Color(0xFFD8E9DF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white70,
                  size: 15,
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profile strength',
                  style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 12),
                ),
                Text(
                  '35%',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                value: 0.35,
                minHeight: 7,
                color: Colors.white,
                backgroundColor: Color(0x5586B99E),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Add your portfolio, designs, and sq. ft. rates to unlock more homeowner leads.',
              style: TextStyle(
                color: Color(0xFFEAF4EF),
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Overview', 'Leads', 'Portfolio'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EFEB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == i
                        ? _dashboardSurface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected == i ? _dashboardText : _dashboardMuted,
                      fontSize: 12,
                      fontWeight: selected == i
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _dashboardText,
        ),
      ),
      TextButton(
        onPressed: onTap,
        child: Text(
          action,
          style: const TextStyle(
            color: _dashboardPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _Lead extends StatelessWidget {
  const _Lead({
    required this.name,
    required this.detail,
    required this.status,
    required this.onTap,
  });
  final String name;
  final String detail;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEAF4EF),
                child: Icon(Icons.person_outline, color: _dashboardPrimary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _dashboardText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _dashboardMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4EF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status,
                  style: const TextStyle(
                    color: _dashboardPrimaryDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _dashboardPrimary : _dashboardSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? _dashboardPrimary : _dashboardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _dashboardMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({
    required this.selectedRange,
    required this.onRangeChanged,
  });

  final String selectedRange;
  final ValueChanged<String> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    const ranges = ['7D', '30D', '90D'];
    final heights = selectedRange == '7D'
        ? [34.0, 48.0, 42.0, 64.0, 52.0, 72.0, 60.0]
        : selectedRange == '90D'
        ? [42.0, 58.0, 50.0, 78.0, 66.0, 86.0, 74.0]
        : [30.0, 44.0, 38.0, 62.0, 48.0, 70.0, 56.0];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: _dashboardPrimaryDark,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180F172A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Studio performance',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Profile reach and inquiries',
                    style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 11),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up, color: Color(0xFFEAF4EF), size: 14),
                    SizedBox(width: 4),
                    Text(
                      '+18%',
                      style: TextStyle(
                        color: Color(0xFFEAF4EF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 86,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < heights.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    width: 20,
                    height: heights[i],
                    decoration: BoxDecoration(
                      color: i == heights.length - 2
                          ? Colors.white
                          : const Color(0x8899C8AE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final range in ranges)
                GestureDetector(
                  onTap: () => onRangeChanged(range),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selectedRange == range
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      range,
                      style: TextStyle(
                        color: selectedRange == range
                            ? _dashboardPrimaryDark
                            : const Color(0xFFD8E9DF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Portfolio extends StatelessWidget {
  const _Portfolio({
    required this.title,
    required this.detail,
    required this.image,
  });
  final String title;
  final String detail;
  final String image;

  @override
  Widget build(BuildContext context) => Container(
    width: 220,
    margin: const EdgeInsets.only(right: 12),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: _dashboardSurface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _dashboardBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x100F172A),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: image.trim().isEmpty
              ? const ColoredBox(
                  color: Color(0xFFEAF4EF),
                  child: Center(
                    child: Icon(
                      Icons.architecture,
                      color: _dashboardPrimaryDark,
                      size: 42,
                    ),
                  ),
                )
              : Image.asset(image, fit: BoxFit.cover, width: double.infinity),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _dashboardText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(fontSize: 11, color: _dashboardMuted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    this.highlighted = false,
    this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: highlighted ? const Color(0xFFEAF4EF) : _dashboardSurface,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _dashboardPrimary, size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: _dashboardText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: _dashboardMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF4EF),
        child: Icon(icon, color: _dashboardPrimary),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: _dashboardText,
        ),
      ),
      subtitle: Text(detail, style: const TextStyle(color: _dashboardMuted)),
      trailing: const Icon(Icons.chevron_right, color: _dashboardMuted),
      onTap: onTap,
    ),
  );
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.onTap,
    this.icon = Icons.notifications_none,
  });
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: _dashboardSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: _dashboardText, size: 19),
    ),
  );
}

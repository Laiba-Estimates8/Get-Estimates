import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/vetting_request_model.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class VettingRequestsScreen extends StatefulWidget {
  const VettingRequestsScreen({super.key, this.filterByAssigned = false});

  final bool filterByAssigned;

  @override
  State<VettingRequestsScreen> createState() => _VettingRequestsScreenState();
}

class _VettingRequestsScreenState extends State<VettingRequestsScreen> {
  final VettingRequestsService _service = VettingRequestsService();
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;
    final filterByAssigned = widget.filterByAssigned && userId != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: !widget.filterByAssigned
          ? _PremiumFab(onPressed: () => _showCreate(context))
          : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getVettingRequestsStream(
          assignedTo: filterByAssigned ? userId : null,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _VettingErrorState(message: '${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const _VettingLoadingState();
          }

          final requests =
              snapshot.data!.docs
                  .map((d) => VettingRequestModel.fromFirestore(d))
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final pending = requests.where((r) => r.status == 'Pending').length;
          final active = requests
              .where((r) => r.status == 'In Progress')
              .length;
          final completed = requests
              .where((r) => r.status == 'Completed')
              .length;
          final unassigned = requests
              .where((r) => (r.assignedToEmail ?? '').trim().isEmpty)
              .length;

          return Stack(
            children: [
              const Positioned.fill(child: _VettingBackdrop()),
              CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    sliver: SliverToBoxAdapter(
                      child: _AnimatedEntrance(
                        child: _VettingHero(
                          assignedOnly: filterByAssigned,
                          total: requests.length,
                          pending: pending,
                          active: active,
                          completed: completed,
                          unassigned: unassigned,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                    sliver: SliverToBoxAdapter(
                      child: _SectionHeader(
                        total: requests.length,
                        assignedOnly: filterByAssigned,
                      ),
                    ),
                  ),
                  if (requests.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 90),
                        child: _VettingEmptyState(
                          assignedOnly: filterByAssigned,
                          onCreate: () => _showCreate(context),
                          canCreate: !widget.filterByAssigned,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 94),
                      sliver: SliverList.builder(
                        itemCount: requests.length,
                        itemBuilder: (context, i) {
                          final req = requests[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AnimatedEntrance(
                              delay: Duration(
                                milliseconds: (i * 35).clamp(0, 260),
                              ),
                              child: _VettingRequestCard(
                                request: req,
                                onTap: () => _showDetails(context, req),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDetails(BuildContext context, VettingRequestModel req) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _RequestDetailsDialog(request: req),
        ),
      ),
    );
  }

  void _showCreate(BuildContext context) {
    final leadIdController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _CreateRequestDialog(
            controller: leadIdController,
            onCancel: () => Navigator.pop(ctx),
            onCreate: () async {
              final req = VettingRequestModel(
                id: '',
                leadId: leadIdController.text.trim().isEmpty
                    ? null
                    : leadIdController.text.trim(),
                status: 'Pending',
                createdAt: DateTime.now(),
                createdBy: _authService.currentUser?.uid,
              );
              await _service.createVettingRequest(req);
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Vetting request created')),
                );
              }
            },
          ),
        ),
      ),
    ).whenComplete(leadIdController.dispose);
  }
}

class _VettingHero extends StatefulWidget {
  const _VettingHero({
    required this.assignedOnly,
    required this.total,
    required this.pending,
    required this.active,
    required this.completed,
    required this.unassigned,
  });

  final bool assignedOnly;
  final int total;
  final int pending;
  final int active;
  final int completed;
  final int unassigned;

  @override
  State<_VettingHero> createState() => _VettingHeroState();
}

class _VettingHeroState extends State<_VettingHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B4C3E), Color(0xFF1A8A70)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(
                    0xFF0B4C3E,
                  ).withValues(alpha: 0.18 + (_pulse.value * 0.12)),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  top: -48,
                  child: _OutlineCircle(
                    size: 154,
                    color: Colors.white.withValues(alpha: 0.11),
                  ),
                ),
                Positioned(
                  right: 126,
                  bottom: -78,
                  child: _OutlineCircle(
                    size: 132,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth > 820;
                    final intro = _HeroIntro(assignedOnly: widget.assignedOnly);
                    final metrics = _HeroMetrics(
                      total: widget.total,
                      pending: widget.pending,
                      active: widget.active,
                      completed: widget.completed,
                      unassigned: widget.unassigned,
                    );
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: intro),
                              const SizedBox(width: 18),
                              SizedBox(width: 500, child: metrics),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              intro,
                              const SizedBox(height: 18),
                              metrics,
                            ],
                          );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroIntro extends StatelessWidget {
  const _HeroIntro({required this.assignedOnly});

  final bool assignedOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            color: Colors.white,
            size: 30,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                assignedOnly ? 'My Vetting Requests' : 'Vetting Requests',
                style: AppText.h1.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                assignedOnly
                    ? 'Track assigned site checks, client details, and completion status.'
                    : 'Monitor every vetting request from intake to assignment and completion.',
                style: AppText.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.86),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  _HeroPill(
                    icon: Icons.verified_user_outlined,
                    text: 'Verification flow',
                  ),
                  _HeroPill(
                    icon: Icons.bolt_outlined,
                    text: 'Live request stream',
                  ),
                  _HeroPill(
                    icon: Icons.auto_awesome_outlined,
                    text: 'Animated workspace',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroMetrics extends StatelessWidget {
  const _HeroMetrics({
    required this.total,
    required this.pending,
    required this.active,
    required this.completed,
    required this.unassigned,
  });

  final int total;
  final int pending;
  final int active;
  final int completed;
  final int unassigned;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HeroMetric(
              label: 'Total',
              value: '$total',
              icon: Icons.list_alt_outlined,
            ),
          ),
          _MetricDivider(),
          Expanded(
            child: _HeroMetric(
              label: 'Pending',
              value: '$pending',
              icon: Icons.hourglass_empty_outlined,
            ),
          ),
          _MetricDivider(),
          Expanded(
            child: _HeroMetric(
              label: 'Active',
              value: '$active',
              icon: Icons.route_outlined,
            ),
          ),
          _MetricDivider(),
          Expanded(
            child: _HeroMetric(
              label: 'Done',
              value: '$completed',
              icon: Icons.done_all_outlined,
            ),
          ),
          _MetricDivider(),
          Expanded(
            child: _HeroMetric(
              label: 'Open',
              value: '$unassigned',
              icon: Icons.person_add_alt_outlined,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.86), size: 19),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.h3.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.label.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 52,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 14),
          const SizedBox(width: 6),
          Text(text, style: AppText.label.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.total, required this.assignedOnly});

  final int total;
  final bool assignedOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                assignedOnly ? 'Assigned Queue' : 'Request Queue',
                style: AppText.h3.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 3),
              Text(
                assignedOnly
                    ? 'Requests assigned to you for field verification.'
                    : 'All vetting records, assignments, charges, and client context.',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.18),
            ),
          ),
          child: Text(
            '$total records',
            style: AppText.label.copyWith(
              color: AppColors.primaryHover,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _VettingRequestCard extends StatefulWidget {
  const _VettingRequestCard({required this.request, required this.onTap});

  final VettingRequestModel request;
  final VoidCallback onTap;

  @override
  State<_VettingRequestCard> createState() => _VettingRequestCardState();
}

class _VettingRequestCardState extends State<_VettingRequestCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final color = _statusColor(req.status);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _hovered ? 1.006 : 1,
          duration: AppDuration.fast,
          child: AnimatedContainer(
            duration: AppDuration.normal,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _hovered
                    ? AppColors.primary.withValues(alpha: 0.34)
                    : AppColors.border,
              ),
              boxShadow: _hovered ? AppShadow.cardHover : AppShadow.card,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 820;
                final identity = _RequestIdentity(request: req, color: color);
                final details = _RequestQuickDetails(request: req);
                final status = _RequestStatusPanel(request: req, color: color);
                return wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 320, child: identity),
                          const SizedBox(width: 18),
                          Expanded(child: details),
                          const SizedBox(width: 18),
                          SizedBox(width: 210, child: status),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          identity,
                          const SizedBox(height: 14),
                          details,
                          const SizedBox(height: 14),
                          status,
                        ],
                      );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestIdentity extends StatelessWidget {
  const _RequestIdentity({required this.request, required this.color});

  final VettingRequestModel request;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final title = _bestTitle(request);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(Icons.fact_check_outlined, color: color, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniBadge(
                    icon: Icons.tag_outlined,
                    text: 'Lead ${request.leadId ?? '-'}',
                  ),
                  if ((request.taskId ?? '').trim().isNotEmpty)
                    _MiniBadge(
                      icon: Icons.task_alt_outlined,
                      text: 'Task ${request.taskId}',
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                DateFormat('dd MMM yyyy, hh:mm a').format(request.createdAt),
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RequestQuickDetails extends StatelessWidget {
  const _RequestQuickDetails({required this.request});

  final VettingRequestModel request;

  @override
  Widget build(BuildContext context) {
    final availability = _availabilityLabel(request);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.78)),
      ),
      child: Column(
        children: [
          _InlineInfo(
            icon: Icons.person_outline,
            label: 'Client',
            value: request.clientName ?? 'Not provided',
          ),
          const SizedBox(height: 9),
          _InlineInfo(
            icon: Icons.location_on_outlined,
            label: 'Site',
            value: request.siteAddress ?? 'No site address',
          ),
          const SizedBox(height: 9),
          _InlineInfo(
            icon: Icons.calendar_month_outlined,
            label: 'Availability',
            value: availability,
          ),
        ],
      ),
    );
  }
}

class _RequestStatusPanel extends StatelessWidget {
  const _RequestStatusPanel({required this.request, required this.color});

  final VettingRequestModel request;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final amount = request.netPayable ?? request.vettingCharges;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusChip(status: request.status),
          const SizedBox(height: 12),
          Text('Assigned to', style: AppText.label),
          const SizedBox(height: 3),
          Text(
            request.assignedToEmail ?? 'Unassigned',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text('Net payable', style: AppText.label),
          const SizedBox(height: 3),
          Text(
            amount == null ? 'Not set' : 'PKR ${_money(amount)}',
            style: AppText.h3.copyWith(
              color: amount == null ? AppColors.textSecondary : color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.label),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.label.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(status), size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            status,
            style: AppText.label.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _VettingEmptyState extends StatefulWidget {
  const _VettingEmptyState({
    required this.assignedOnly,
    required this.canCreate,
    required this.onCreate,
  });

  final bool assignedOnly;
  final bool canCreate;
  final VoidCallback onCreate;

  @override
  State<_VettingEmptyState> createState() => _VettingEmptyStateState();
}

class _VettingEmptyStateState extends State<_VettingEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, -5 * _controller.value),
            child: child,
          );
        },
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(34),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadow.modal,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE5F8EF), Color(0xFFD6F0E8)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.assignedOnly
                    ? 'No assigned vetting requests'
                    : 'No vetting requests yet',
                textAlign: TextAlign.center,
                style: AppText.h2.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                widget.assignedOnly
                    ? 'Assigned site verification requests will appear here.'
                    : 'Create the first vetting request to start the verification flow.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              if (widget.canCreate) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: widget.onCreate,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Create Request'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestDetailsDialog extends StatelessWidget {
  const _RequestDetailsDialog({required this.request});

  final VettingRequestModel request;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(request.status);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadow.modal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0B4C3E), Color(0xFF1A8A70)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.fact_check_outlined,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Vetting Request',
                        style: AppText.h2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _bestTitle(request),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _StatusChip(status: request.status),
                    const Spacer(),
                    Text(
                      DateFormat('dd MMM yyyy').format(request.createdAt),
                      style: AppText.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailsGrid(
                  children: [
                    _DetailTile(
                      label: 'Lead ID',
                      value: request.leadId ?? '-',
                      icon: Icons.tag_outlined,
                    ),
                    _DetailTile(
                      label: 'Assigned',
                      value: request.assignedToEmail ?? 'Unassigned',
                      icon: Icons.person_pin_outlined,
                    ),
                    _DetailTile(
                      label: 'Client',
                      value: request.clientName ?? 'Not provided',
                      icon: Icons.person_outline,
                    ),
                    _DetailTile(
                      label: 'Phone',
                      value: request.clientPhone ?? 'Not provided',
                      icon: Icons.call_outlined,
                    ),
                    _DetailTile(
                      label: 'Site Address',
                      value: request.siteAddress ?? 'Not provided',
                      icon: Icons.location_on_outlined,
                    ),
                    _DetailTile(
                      label: 'Availability',
                      value: _availabilityLabel(request),
                      icon: Icons.calendar_month_outlined,
                    ),
                    _DetailTile(
                      label: 'Charges',
                      value: request.vettingCharges == null
                          ? 'Not set'
                          : 'PKR ${_money(request.vettingCharges!)}',
                      icon: Icons.payments_outlined,
                    ),
                    _DetailTile(
                      label: 'Net Payable',
                      value: request.netPayable == null
                          ? 'Not set'
                          : 'PKR ${_money(request.netPayable!)}',
                      icon: Icons.account_balance_wallet_outlined,
                      valueColor: color,
                    ),
                  ],
                ),
                if ((request.vettingNote ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FBF9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      request.vettingNote!,
                      style: AppText.body.copyWith(height: 1.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateRequestDialog extends StatelessWidget {
  const _CreateRequestDialog({
    required this.controller,
    required this.onCancel,
    required this.onCreate,
  });

  final TextEditingController controller;
  final VoidCallback onCancel;
  final Future<void> Function() onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadow.modal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0B4C3E), Color(0xFF1A8A70)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.add_task, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create Vetting Request',
                        style: AppText.h2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Start a new site verification record.',
                        style: AppText.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Lead ID',
                    hintText: 'Enter lead ID',
                    prefixIcon: Icon(Icons.tag_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Create'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
        final columns = constraints.maxWidth > 620 ? 2 : 1;
        return GridView.count(
          crossAxisCount: columns,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: columns == 2 ? 4.2 : 5.0,
          children: children,
        );
      },
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: AppText.label),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySmall.copyWith(
                    color: valueColor ?? AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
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

class _PremiumFab extends StatefulWidget {
  const _PremiumFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_PremiumFab> createState() => _PremiumFabState();
}

class _PremiumFabState extends State<_PremiumFab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.06 : 1,
        duration: AppDuration.fast,
        child: FloatingActionButton(
          onPressed: widget.onPressed,
          backgroundColor: const Color(0xFF7EE7BB),
          foregroundColor: const Color(0xFF0B4C3E),
          elevation: _hovered ? 10 : 4,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _VettingLoadingState extends StatelessWidget {
  const _VettingLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }
}

class _VettingErrorState extends StatelessWidget {
  const _VettingErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Text(
          'Vetting requests are unavailable: $message',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.error),
        ),
      ),
    );
  }
}

class _AnimatedEntrance extends StatelessWidget {
  const _AnimatedEntrance({required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + delay.inMilliseconds),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _VettingBackdrop extends StatefulWidget {
  const _VettingBackdrop();

  @override
  State<_VettingBackdrop> createState() => _VettingBackdropState();
}

class _VettingBackdropState extends State<_VettingBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _VettingBackdropPainter(progress: _controller.value),
        );
      },
    );
  }
}

class _VettingBackdropPainter extends CustomPainter {
  const _VettingBackdropPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.primary.withValues(alpha: 0.055);
    final drift = progress * 18;
    canvas.drawCircle(Offset(size.width - 120, 110 + drift), 92, paint);
    canvas.drawCircle(Offset(72, size.height - 90 - drift), 128, paint);
  }

  @override
  bool shouldRepaint(covariant _VettingBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _OutlineCircle extends StatelessWidget {
  const _OutlineCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'Pending':
      return AppColors.warning;
    case 'In Progress':
      return AppColors.info;
    case 'Completed':
      return AppColors.success;
    default:
      return AppColors.textHint;
  }
}

IconData _statusIcon(String status) {
  switch (status) {
    case 'Pending':
      return Icons.hourglass_empty_outlined;
    case 'In Progress':
      return Icons.route_outlined;
    case 'Completed':
      return Icons.done_all_outlined;
    default:
      return Icons.help_outline;
  }
}

String _bestTitle(VettingRequestModel request) {
  final client = (request.clientName ?? '').trim();
  if (client.isNotEmpty) return client;
  final address = (request.siteAddress ?? '').trim();
  if (address.isNotEmpty) return address;
  final lead = (request.leadId ?? '').trim();
  return lead.isEmpty ? 'Vetting request' : 'Lead $lead';
}

String _availabilityLabel(VettingRequestModel request) {
  final date = request.availabilityDate == null
      ? null
      : DateFormat('dd MMM yyyy').format(request.availabilityDate!);
  final from = (request.availabilityFrom ?? '').trim();
  final till = (request.availabilityTill ?? '').trim();
  final time = [from, till].where((v) => v.isNotEmpty).join(' - ');
  if (date == null && time.isEmpty) return 'Not scheduled';
  if (date == null) return time;
  if (time.isEmpty) return date;
  return '$date, $time';
}

String _money(double value) {
  final fixed = value.toStringAsFixed(
    value.truncateToDouble() == value ? 0 : 2,
  );
  return fixed.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

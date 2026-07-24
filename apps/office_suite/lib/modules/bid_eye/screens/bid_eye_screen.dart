import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kBidColor = Color(0xFF176149);

class BidEyeScreen extends StatefulWidget {
  const BidEyeScreen({super.key});

  @override
  State<BidEyeScreen> createState() => _BidEyeScreenState();
}

class _BidEyeScreenState extends State<BidEyeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              adaptivePagePadding(context),
              18,
              adaptivePagePadding(context),
              0,
            ),
            child: _BidEyeHero(
              entrance: _entranceController,
              ambient: _ambientController,
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('bid_projects')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text('Error loading bids: ${snap.error}'),
                  );
                }
                final docs = snap.data?.docs ?? const [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 56,
                          color: AppColors.textHint.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 10),
                        Text('No live bid projects yet', style: AppText.body),
                        const SizedBox(height: 4),
                        Text(
                          'Bid Eye will show projects once homeowners post them.',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    adaptivePagePadding(context),
                    18,
                    adaptivePagePadding(context),
                    adaptivePagePadding(context),
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final start = (i * .055).clamp(0.0, .65);
                    final animation = CurvedAnimation(
                      parent: _entranceController,
                      curve: Interval(
                        start,
                        (start + .38).clamp(0.0, 1.0),
                        curve: Curves.easeOutCubic,
                      ),
                    );
                    return _BidProjectCard(
                      projectDoc: docs[i],
                      animation: animation,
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

class _BidEyeHero extends StatelessWidget {
  const _BidEyeHero({required this.entrance, required this.ambient});
  final Animation<double> entrance;
  final Animation<double> ambient;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([entrance, ambient]),
      builder: (context, _) {
        final reveal = Curves.easeOutCubic.transform(entrance.value);
        return Transform.translate(
          offset: Offset(0, 18 * (1 - reveal)),
          child: Opacity(
            opacity: entrance.value,
            child: Container(
              height: 164,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0B4033),
                    Color(0xFF176149),
                    Color(0xFF388A69),
                  ],
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF123F32).withValues(alpha: .2),
                    blurRadius: 28,
                    offset: const Offset(0, 13),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -70 + (ambient.value * 24),
                    top: -120 + (ambient.value * 14),
                    child: const _BidRing(size: 270),
                  ),
                  Positioned(
                    right: 270 - (ambient.value * 16),
                    bottom: -115 + (ambient.value * 12),
                    child: const _BidRing(size: 190),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        Transform.scale(
                          scale: 1 + (ambient.value * .05),
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .2),
                              ),
                            ),
                            child: const Icon(
                              Icons.visibility_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bid Eye',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Monitor homeowner projects, quotations, and accepted proposals in real time.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .76),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Row(
                                children: [
                                  _BidHeroPill(
                                    icon: Icons.bolt_rounded,
                                    label: 'LIVE PROJECT FEED',
                                  ),
                                  SizedBox(width: 8),
                                  _BidHeroPill(
                                    icon: Icons.verified_outlined,
                                    label: 'PROPOSAL TRACKING',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFB9F6D6,
                            ).withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(
                                0xFFB9F6D6,
                              ).withValues(alpha: .28),
                            ),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(
                                width: 8,
                                height: 8,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFFB9F6D6),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'SYNCED LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

class _BidRing extends StatelessWidget {
  const _BidRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: .07),
          width: 2,
        ),
      ),
    );
  }
}

class _BidHeroPill extends StatelessWidget {
  const _BidHeroPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFB9F6D6), size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: .5,
            ),
          ),
        ],
      ),
    );
  }
}

class _BidProjectCard extends StatefulWidget {
  const _BidProjectCard({required this.projectDoc, required this.animation});
  final QueryDocumentSnapshot<Map<String, dynamic>> projectDoc;
  final Animation<double> animation;

  @override
  State<_BidProjectCard> createState() => _BidProjectCardState();
}

class _BidProjectCardState extends State<_BidProjectCard> {
  bool _hovered = false;

  String _firstString(
    Map<String, dynamic> m,
    List<String> keys, {
    String fallback = '—',
  }) {
    for (final k in keys) {
      final v = m[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return fallback;
  }

  double? _firstNum(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is num) return v.toDouble();
    }
    return null;
  }

  DateTime? _firstDate(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.projectDoc.data();
    final money = NumberFormat('#,##0', 'en_US');
    final dateFmt = DateFormat('dd MMM yyyy');

    final projectName = _firstString(data, [
      'projectTitle',
      'projectName',
      'title',
      'name',
    ], fallback: 'Untitled Project');
    final homeownerName = _firstString(data, [
      'homeownerName',
      'homeOwnerName',
      'ownerName',
      'customerName',
      'clientName',
      'name',
    ]);
    final phone = _firstString(data, [
      'homeownerPhone',
      'homeOwnerPhone',
      'phone',
      'clientPhone',
      'customerPhone',
    ]);
    final estimated = _firstNum(data, [
      'estimatedAmountByApp',
      'estimatedAmount',
      'appEstimatedAmount',
      'estimate',
    ]);
    final acceptedAmount = _firstNum(data, [
      'acceptedQuotationAmount',
      'acceptedAmount',
      'acceptedBidAmount',
    ]);
    final acceptedProposal = _firstString(data, [
      'acceptedProposal',
      'acceptedProposalText',
      'acceptedBidProposal',
    ], fallback: 'Pending homeowner decision');
    final createdAt = _firstDate(data, ['createdAt', 'postedAt', 'updatedAt']);
    final responses = data['responses'];
    final responseCount = responses is List ? responses.length : null;

    return FadeTransition(
      opacity: widget.animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .16),
          end: Offset.zero,
        ).animate(widget.animation),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: HoverCard(
              padding: const EdgeInsets.all(18),
              onTap: () => _showDetails(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          projectName,
                          style: AppText.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _hovered
                              ? _kBidColor
                              : _kBidColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          responseCount != null
                              ? '$responseCount bids'
                              : 'Live',
                          style: AppText.bodySmall.copyWith(
                            color: _hovered ? Colors.white : _kBidColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Homeowner: $homeownerName', style: AppText.bodySmall),
                  Text('Phone: $phone', style: AppText.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (estimated != null)
                        _Tag(
                          icon: Icons.calculate_outlined,
                          label: 'App estimate: PKR ${money.format(estimated)}',
                          color: AppColors.info,
                        ),
                      if (acceptedAmount != null)
                        _Tag(
                          icon: Icons.check_circle_outline,
                          label:
                              'Accepted: PKR ${money.format(acceptedAmount)}',
                          color: AppColors.success,
                        ),
                      _Tag(
                        icon: Icons.event_outlined,
                        label: createdAt != null
                            ? dateFmt.format(createdAt)
                            : 'Date N/A',
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Accepted proposal: $acceptedProposal',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _BidProjectDetailsDialog(projectDoc: widget.projectDoc),
    );
  }
}

class _BidProjectDetailsDialog extends StatelessWidget {
  const _BidProjectDetailsDialog({required this.projectDoc});
  final QueryDocumentSnapshot<Map<String, dynamic>> projectDoc;

  String _firstString(
    Map<String, dynamic> m,
    List<String> keys, {
    String fallback = '—',
  }) {
    for (final k in keys) {
      final v = m[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return fallback;
  }

  double? _firstNum(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is num) return v.toDouble();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final data = projectDoc.data();
    final money = NumberFormat('#,##0', 'en_US');
    final projectName = _firstString(data, [
      'projectTitle',
      'projectName',
      'title',
      'name',
    ]);
    final homeownerName = _firstString(data, [
      'homeownerName',
      'homeOwnerName',
      'ownerName',
      'clientName',
      'customerName',
      'name',
    ]);
    final phone = _firstString(data, [
      'homeownerPhone',
      'homeOwnerPhone',
      'phone',
      'clientPhone',
      'customerPhone',
    ]);
    final estimated = _firstNum(data, [
      'estimatedAmountByApp',
      'estimatedAmount',
      'appEstimatedAmount',
      'estimate',
    ]);
    final acceptedAmount = _firstNum(data, [
      'acceptedQuotationAmount',
      'acceptedAmount',
      'acceptedBidAmount',
    ]);
    final acceptedProposal = _firstString(data, [
      'acceptedProposal',
      'acceptedProposalText',
      'acceptedBidProposal',
    ], fallback: 'Pending homeowner decision');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 30),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 700),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              decoration: const BoxDecoration(
                color: _kBidColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.visibility_outlined, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bid Eye • $projectName',
                      style: AppText.h3.copyWith(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DetailsTile(
                      title: 'Homeowner Details',
                      rows: ['Name: $homeownerName', 'Phone: $phone'],
                    ),
                    const SizedBox(height: 10),
                    _DetailsTile(
                      title: 'App Estimate',
                      rows: [
                        estimated != null
                            ? 'Estimated Amount: PKR ${money.format(estimated)}'
                            : 'Estimated Amount: —',
                      ],
                    ),
                    const SizedBox(height: 10),
                    _DetailsTile(
                      title: 'Homeowner Accepted Proposal',
                      rows: [
                        if (acceptedAmount != null)
                          'Accepted Quotation: PKR ${money.format(acceptedAmount)}',
                        'Proposal: $acceptedProposal',
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Fabricator Responses', style: AppText.h3),
                    const SizedBox(height: 8),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: db
                          .collection('bid_projects')
                          .doc(projectDoc.id)
                          .collection('responses')
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(18),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        final responseDocs = snap.data?.docs ?? const [];
                        if (responseDocs.isNotEmpty) {
                          return Column(
                            children: responseDocs
                                .map((r) => _ResponseCard(data: r.data()))
                                .toList(),
                          );
                        }

                        final embedded = data['responses'];
                        if (embedded is List && embedded.isNotEmpty) {
                          return Column(
                            children: embedded
                                .whereType<Map>()
                                .map((e) => Map<String, dynamic>.from(e))
                                .map((e) => _ResponseCard(data: e))
                                .toList(),
                          );
                        }

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'No fabricator responses yet',
                            style: AppText.bodySmall,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0', 'en_US');
    final fabricator =
        (data['fabricatorName'] ??
                data['vendorName'] ??
                data['businessName'] ??
                data['respondedBy'] ??
                'Fabricator')
            .toString();
    final quoteRaw =
        data['quotationAmount'] ?? data['quoteAmount'] ?? data['amount'];
    final quote = quoteRaw is num ? quoteRaw.toDouble() : null;
    final proposal =
        (data['proposal'] ?? data['proposalText'] ?? data['message'] ?? '—')
            .toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  fabricator,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (quote != null)
                Text(
                  'PKR ${money.format(quote)}',
                  style: AppText.body.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(proposal, style: AppText.bodySmall),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsTile extends StatelessWidget {
  const _DetailsTile({required this.title, required this.rows});

  final String title;
  final List<String> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.label),
          const SizedBox(height: 6),
          ...rows.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(r, style: AppText.bodySmall),
            ),
          ),
        ],
      ),
    );
  }
}

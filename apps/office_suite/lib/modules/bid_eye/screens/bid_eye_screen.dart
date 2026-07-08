import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kBidColor = Color(0xFF0EA5E9);

class BidEyeScreen extends StatelessWidget {
  const BidEyeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: adaptivePagePadding(context),
              vertical: 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kBidColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.visibility_outlined,
                    color: _kBidColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bid Eye', style: AppText.h3),
                      Text(
                        'Live homeowner bids, quotations, and accepted proposals',
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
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
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: docs.length,
                  itemBuilder: (context, i) =>
                      _BidProjectCard(projectDoc: docs[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BidProjectCard extends StatelessWidget {
  const _BidProjectCard({required this.projectDoc});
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
    final data = projectDoc.data();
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HoverCard(
        padding: const EdgeInsets.all(16),
        onTap: () => _showDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    projectName,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _kBidColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    responseCount != null ? '$responseCount bids' : 'Live',
                    style: AppText.bodySmall.copyWith(
                      color: _kBidColor,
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
                    label: 'Accepted: PKR ${money.format(acceptedAmount)}',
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
              style: AppText.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _BidProjectDetailsDialog(projectDoc: projectDoc),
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SubscriptionPaymentProofReviewPage extends StatefulWidget {
  const SubscriptionPaymentProofReviewPage({
    super.key,
    this.embedded = false,
    this.onBack,
  });

  final bool embedded;
  final VoidCallback? onBack;

  @override
  State<SubscriptionPaymentProofReviewPage> createState() =>
      _SubscriptionPaymentProofReviewPageState();
}

class _SubscriptionPaymentProofReviewPageState
    extends State<SubscriptionPaymentProofReviewPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _approvePayment(Map<String, dynamic> request) async {
    final fabricatorId = (request['fabricatorId'] ?? '').toString().trim();
    final requestId = (request['requestId'] ?? request['id'] ?? '')
        .toString()
        .trim();
    if (fabricatorId.isEmpty || requestId.isEmpty) return;

    final now = DateTime.now();
    final planInterval = _normalizedPlanInterval(request['planInterval']);
    final billingCycleMonths = _billingCycleMonthsForInterval(planInterval);
    final subscriptionRef = _firestore
        .collection('fabricator_subscriptions')
        .doc(fabricatorId);
    final requestRef = _firestore
        .collection('fabricator_subscription_payment_requests')
        .doc(requestId);
    final subscriptionSnap = await subscriptionRef.get();
    final subscription = subscriptionSnap.data() ?? const <String, dynamic>{};
    final currentPeriodEndAt = _dateTimeFromAny(
      subscription['currentPeriodEndAt'],
    );
    final base = currentPeriodEndAt != null && currentPeriodEndAt.isAfter(now)
        ? currentPeriodEndAt
        : now;
    final nextEnd = _addMonths(base, billingCycleMonths);
    final actorUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    await _firestore.runTransaction((transaction) async {
      transaction.set(subscriptionRef, <String, Object?>{
        'fabricatorId': fabricatorId,
        'ownerUid': fabricatorId,
        'status': 'active',
        'planId': request['planId'],
        'planLabel': request['planLabel'],
        'planInterval': planInterval,
        'billingCycleMonths': billingCycleMonths,
        'currentPeriodStartAt': Timestamp.fromDate(now),
        'currentPeriodEndAt': Timestamp.fromDate(nextEnd),
        'subscriptionStartedAt':
            subscription['subscriptionStartedAt'] ?? Timestamp.fromDate(now),
        'cancelAtPeriodEnd': false,
        'cancelRequestedAt': null,
        'graceStartedAt': null,
        'graceEndsAt': null,
        'revokedAt': null,
        'revocationReason': null,
        'lastPaidAt': Timestamp.fromDate(now),
        'nextBillingDueAt': Timestamp.fromDate(nextEnd),
        'entitlementActive': true,
        'entitlementSource': 'paid',
        'paymentStatus': 'approved',
        'managedByUid': actorUid,
        'managedByRole': 'office',
        'managementNote': 'Payment approved from Office Suite.',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.set(requestRef, <String, Object?>{
        'status': 'approved',
        'reviewDecision': 'approved',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedByUid': actorUid,
        'reviewedByRole': 'office',
        'reviewNote':
            'Payment approved and subscription extended for the selected billing interval.',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });

    await subscriptionRef.collection('events').add({
      'eventType': 'approve_and_activate_paid_plan',
      'fabricatorId': fabricatorId,
      'beforeStatus': subscription['status'],
      'afterStatus': 'active',
      'performedByUid': actorUid,
      'performedByRole': 'office',
      'note': 'Payment proof approved from Office Suite.',
      'metadata': {
        'planId': request['planId'],
        'planInterval': planInterval,
        'requestId': requestId,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Payment proof approved and subscription extended for ${_intervalLabel(planInterval)} billing.',
        ),
      ),
    );
  }

  Future<void> _rejectPayment(Map<String, dynamic> request) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Payment Proof'),
        content: TextField(
          controller: noteController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Review Note',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final requestId = (request['requestId'] ?? request['id'] ?? '')
        .toString()
        .trim();
    if (requestId.isEmpty) return;

    await _firestore
        .collection('fabricator_subscription_payment_requests')
        .doc(requestId)
        .set(<String, Object?>{
          'status': 'rejected',
          'reviewDecision': 'rejected',
          'reviewNote': noteController.text.trim(),
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedByUid': FirebaseAuth.instance.currentUser?.uid ?? '',
          'reviewedByRole': 'office',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Payment proof rejected.')));
  }

  @override
  Widget build(BuildContext context) {
    final content = StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('fabricator_subscription_payment_requests')
          .snapshots(),
      builder: (context, snapshot) {
        final requests =
            snapshot.data?.docs
                .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
                .toList(growable: true) ??
            <Map<String, dynamic>>[];
        requests.sort(
          (a, b) => _compareDatesDesc(a['updatedAt'], b['updatedAt']),
        );

        if (snapshot.connectionState == ConnectionState.waiting &&
            requests.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (requests.isEmpty) {
          return const Center(child: Text('No payment proofs yet.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final request = requests[index];
            final status = (request['status'] ?? '').toString().trim();
            final imageUrl = (request['paymentProofImageUrl'] ?? '')
                .toString()
                .trim();
            final interval = _normalizedPlanInterval(request['planInterval']);

            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _PaymentProofDetailsPage(
                        request: request,
                        onApprove: () => _approvePayment(request),
                        onReject: () => _rejectPayment(request),
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ProofThumbnail(imageUrl: imageUrl),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (request['payerName'] ?? 'Fabricator')
                                        .toString(),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _StatusChip(status: status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(request['planLabel'] ?? 'Plan').toString()} • ${_intervalLabel(interval)}',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'PKR ${((request['amountPkr'] as num?) ?? 0).toInt()}',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Updated: ${_formatDateTime(request['updatedAt'])}',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => _PaymentProofDetailsPage(
                                        request: request,
                                        onApprove: () =>
                                            _approvePayment(request),
                                        onReject: () => _rejectPayment(request),
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.visibility_outlined),
                                label: const Text('Open Review'),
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
      },
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Proof Review')),
      body: content,
    );
  }

  static DateTime _addMonths(DateTime base, int months) {
    return DateTime(
      base.year,
      base.month + months,
      base.day,
      base.hour,
      base.minute,
      base.second,
      base.millisecond,
      base.microsecond,
    );
  }

  static String _normalizedPlanInterval(dynamic value) {
    return value?.toString().trim().toLowerCase() == 'yearly'
        ? 'yearly'
        : 'monthly';
  }

  static int _billingCycleMonthsForInterval(String interval) {
    return interval == 'yearly' ? 12 : 1;
  }

  static String _intervalLabel(String interval) {
    return interval == 'yearly' ? 'Yearly' : 'Monthly';
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static int _compareDatesDesc(dynamic left, dynamic right) {
    final leftDate = _dateTimeFromAny(left);
    final rightDate = _dateTimeFromAny(right);
    if (leftDate == null && rightDate == null) return 0;
    if (leftDate == null) return 1;
    if (rightDate == null) return -1;
    return rightDate.compareTo(leftDate);
  }

  static String _formatDateTime(dynamic value) {
    final date = _dateTimeFromAny(value);
    if (date == null) return '-----';
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _PaymentProofDetailsPage extends StatelessWidget {
  const _PaymentProofDetailsPage({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final Map<String, dynamic> request;
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;

  @override
  Widget build(BuildContext context) {
    final status = (request['status'] ?? '').toString().trim();
    final imageUrl = (request['paymentProofImageUrl'] ?? '').toString().trim();
    final interval =
        request['planInterval']?.toString().trim().toLowerCase() == 'yearly'
        ? 'Yearly'
        : 'Monthly';

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Proof Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (imageUrl.isNotEmpty)
            Card(
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 1,
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Could not load payment proof image.'),
                      ),
                    ),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                  ),
                ),
              ),
            )
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No payment proof image was uploaded.'),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (request['payerName'] ?? 'Fabricator').toString(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _StatusChip(status: status),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DetailRow('Fabricator ID', request['fabricatorId']),
                  _DetailRow('Plan', request['planLabel']),
                  _DetailRow('Plan ID', request['planId']),
                  _DetailRow('Interval', interval),
                  _DetailRow(
                    'Amount',
                    'PKR ${((request['amountPkr'] as num?) ?? 0).toInt()}',
                  ),
                  _DetailRow(
                    'Submitted At',
                    _SubscriptionPaymentProofReviewPageState._formatDateTime(
                      request['createdAt'],
                    ),
                  ),
                  _DetailRow(
                    'Updated At',
                    _SubscriptionPaymentProofReviewPageState._formatDateTime(
                      request['updatedAt'],
                    ),
                  ),
                  _DetailRow('Review Note', request['reviewNote']),
                  _DetailRow('Proof URL', imageUrl),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  await onReject();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Reject'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: status == 'approved'
                    ? null
                    : () async {
                        await onApprove();
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                child: const Text('Approve'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProofThumbnail extends StatelessWidget {
  const _ProofThumbnail({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 92,
        height: 92,
        color: Colors.grey.shade200,
        child: imageUrl.isEmpty
            ? Icon(
                Icons.image_not_supported_outlined,
                color: Colors.grey.shade600,
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  color: Colors.grey.shade600,
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
              ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final color = switch (normalized) {
      'approved' => Colors.green,
      'rejected' => Colors.red,
      'submitted' || 'pending' => Colors.orange,
      _ => Colors.blueGrey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        normalized.isEmpty ? 'unknown' : normalized,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final text = (value ?? '').toString().trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: text.isEmpty ? '-----' : text),
          ],
        ),
      ),
    );
  }
}

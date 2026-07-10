import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/services/tickets_service.dart';
import 'package:office_suite/models/ticket_model.dart';

class CXDashboard extends StatelessWidget {
  const CXDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Customer Experience (CX)',
      icon: Icons.support_agent,
      subtitle: 'Tickets, Active Bids & Live Chat',
      role: 'CX',
      capabilities: const [
        'Manage all customer support tickets.',
        'Operate live chat integrations.',
        'Monitor Active Bids — assist customers who have an estimate but haven\'t approved yet.',
      ],
      homeBuilder: (context, role) => const _CXHomeView(),
    );
  }
}

class _CXHomeView extends StatelessWidget {
  const _CXHomeView();

  int _newBidsCount(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    int count = 0;
    for (final d in docs) {
      final m = d.data();
      final status = (m['status'] as String? ?? '').toLowerCase();
      final acceptedAmount =
          m['acceptedQuotationAmount'] ?? m['acceptedAmount'];
      final acceptedProposal = (m['acceptedProposal'] as String? ?? '').trim();
      final isAccepted = acceptedAmount != null || acceptedProposal.isNotEmpty;
      final isNewLike =
          status == 'new' || status == 'pending' || status == 'open';
      if (isNewLike || !isAccepted) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final service = TicketsService();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: service.getTicketsStream(),
      builder: (context, snap) {
        final tickets = snap.hasData
            ? snap.data!.docs.map((d) => TicketModel.fromFirestore(d)).toList()
            : <TicketModel>[];

        final open = tickets.where((t) => t.statusKey == 'open').length;
        final inProg = tickets.where((t) => t.statusKey == 'pending').length;
        final resolved = tickets
            .where((t) => t.statusKey == 'resolved' || t.statusKey == 'closed')
            .length;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('bid_projects')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, bidSnap) {
            final bidDocs =
                bidSnap.data?.docs ??
                const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final newBids = _newBidsCount(bidDocs);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _CXStat(
                        label: 'New Tickets',
                        value: '$open',
                        color: Colors.orange,
                        icon: Icons.mark_email_unread_outlined,
                        onTap: () => RoleDashboardWithModules.openModule(
                          context,
                          routeTickets,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CXStat(
                        label: 'In Progress Tickets',
                        value: '$inProg',
                        color: Colors.blue,
                        icon: Icons.hourglass_top_outlined,
                        onTap: () => RoleDashboardWithModules.openModule(
                          context,
                          routeTickets,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CXStat(
                        label: 'Resolved Tickets',
                        value: '$resolved',
                        color: Colors.green,
                        icon: Icons.verified_outlined,
                        onTap: () => RoleDashboardWithModules.openModule(
                          context,
                          routeTickets,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CXStat(
                        label: 'New Bids',
                        value: '$newBids',
                        color: Colors.purple,
                        icon: Icons.visibility_outlined,
                        onTap: () => RoleDashboardWithModules.openModule(
                          context,
                          routeBidEye,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Ticket List + New Ticket ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Support Tickets',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _createTicket(context, service),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New Ticket'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (tickets.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('No tickets yet.')),
                      ),
                    )
                  else
                    ...tickets.map(
                      (t) => _TicketCard(ticket: t, service: service),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _createTicket(BuildContext context, TicketsService service) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Support Ticket'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Subject'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await service.createDeskTicket(subject: ctrl.text.trim());
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.service});
  final TicketModel ticket;
  final TicketsService service;

  Color _color(String s) {
    if (s == 'Open') return Colors.orange;
    if (s == 'In Progress') return Colors.blue;
    if (s == 'Resolved') return Colors.green;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _color(ticket.statusLabel),
          child: const Icon(Icons.support_agent, color: Colors.white, size: 18),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ticket.ticketDisplayCode,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              ticket.subject,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              '${ticket.queueLabel} • ${ticket.requesterSummary}',
              style: TextStyle(fontSize: 11, color: Colors.grey[700]),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            ticket.preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: _color(ticket.statusLabel).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            ticket.statusLabel,
            style: TextStyle(
              color: _color(ticket.statusLabel),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _ChatScreen(ticket: ticket, service: service),
          ),
        ),
      ),
    );
  }
}

/// Full chat UI for a ticket
class _ChatScreen extends StatefulWidget {
  const _ChatScreen({required this.ticket, required this.service});
  final TicketModel ticket;
  final TicketsService service;

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    _ctrl.clear();
    try {
      await widget.service.sendSupportMessage(
        threadId: widget.ticket.id,
        text: text,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _updateStatus(String statusKey) async {
    await widget.service.setThreadStatus(widget.ticket.id, statusKey);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status → ${TicketModel.statusLabelFromKey(statusKey)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final threadRef = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(widget.ticket.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.ticket.subject,
          style: const TextStyle(fontSize: 15),
        ),
        backgroundColor: const Color(0xFF3C2A11),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'open', child: Text('Open')),
              const PopupMenuItem(value: 'pending', child: Text('In progress')),
              const PopupMenuItem(value: 'resolved', child: Text('Resolved')),
              const PopupMenuItem(value: 'closed', child: Text('Closed')),
            ],
            onSelected: _updateStatus,
          ),
        ],
      ),
      body: Column(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: threadRef.snapshots(),
            builder: (context, tSnap) {
              final raw = tSnap.data?.data();
              final sk = raw != null
                  ? TicketModel.normalizeStatusKey(raw['status'])
                  : widget.ticket.statusKey;
              final label = TicketModel.statusLabelFromKey(sk);
              return Container(
                color: Colors.grey.shade100,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.ticket.ticketDisplayCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${widget.ticket.queueLabel} • ${widget.ticket.requesterSummary}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Text(
                                'Status:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.ticket.bidId != null)
                      Chip(
                        label: Text(
                          'Bid: ${widget.ticket.bidId}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        backgroundColor: Colors.purple.shade50,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: threadRef
                  .collection('messages')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, mSnap) {
                if (!mSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = mSnap.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No messages yet. Start the support conversation.',
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, i) =>
                      _MessageBubble(doc: docs[i], ticket: widget.ticket),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: const [
                BoxShadow(blurRadius: 4, color: Colors.black12),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(
                      hintText: 'Type a message…',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  onPressed: _sending ? null : _send,
                  backgroundColor: const Color(0xFF3C2A11),
                  child: _sending
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.doc, required this.ticket});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final TicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final text = data['text']?.toString() ?? '';
    final senderId = data['senderId']?.toString() ?? '';

    Timestamp? ts;
    final created = data['createdAt'];
    if (created is Timestamp) ts = created;
    String timeSuffix = '';
    if (ts != null) {
      final d = ts.toDate();
      timeSuffix =
          ' • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }

    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isCx = senderId.isNotEmpty && senderId == myUid;
    final senderLabel = isCx ? 'CX Agent' : ticket.requesterLabel;

    return Align(
      alignment: isCx ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: isCx ? const Color(0xFF3C2A11) : Colors.grey.shade200,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isCx ? 16 : 4),
            bottomRight: Radius.circular(isCx ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: isCx
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: TextStyle(color: isCx ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 4),
            Text(
              '$senderLabel$timeSuffix',
              style: TextStyle(
                fontSize: 10,
                color: isCx ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CXStat extends StatelessWidget {
  const _CXStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.onTap,
  });
  final String label, value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 10),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

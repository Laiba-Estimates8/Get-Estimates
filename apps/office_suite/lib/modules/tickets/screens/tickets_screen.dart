import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/tickets_service.dart';

class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  static const List<String> _statusKeys = [
    'open',
    'pending',
    'resolved',
    'closed',
  ];

  @override
  Widget build(BuildContext context) {
    final TicketsService service = TicketsService();

    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.getTicketsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          final tickets = docs.map(TicketModel.fromFirestore).toList();

          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No tickets yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'When homeowners or fabricators open Support Chat, threads appear here automatically.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            itemBuilder: (context, i) {
              final ticket = tickets[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _statusColor(ticket.statusLabel),
                    child: const Icon(
                      Icons.support_agent,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    ticket.subject,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.ticketDisplayCode,
                        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${ticket.queueLabel} • ${ticket.requesterSummary}',
                        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ticket.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: SizedBox(
                    width: 120,
                    child: DropdownButtonFormField<String>(
                      initialValue: _statusKeys.contains(ticket.statusKey)
                          ? ticket.statusKey
                          : 'open',
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Status',
                      ),
                      items: _statusKeys
                          .map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(
                                TicketModel.statusLabelFromKey(k),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) async {
                        if (v == null) return;
                        try {
                          await service.setThreadStatus(ticket.id, v);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not update ticket status.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  onTap: () => _showConversation(context, ticket, service),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _statusColor(String statusLabel) {
    switch (statusLabel) {
      case 'Open':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Resolved':
        return Colors.green;
      case 'Closed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  void _showConversation(
    BuildContext context,
    TicketModel ticket,
    TicketsService service,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) =>
          _TicketConversationDialog(ticket: ticket, service: service),
    );
  }
}

class _TicketConversationDialog extends StatefulWidget {
  const _TicketConversationDialog({
    required this.ticket,
    required this.service,
  });

  final TicketModel ticket;
  final TicketsService service;

  @override
  State<_TicketConversationDialog> createState() =>
      _TicketConversationDialogState();
}

class _TicketConversationDialogState extends State<_TicketConversationDialog> {
  static const List<String> _statusKeys = [
    'open',
    'pending',
    'resolved',
    'closed',
  ];

  final TextEditingController _controller = TextEditingController();
  bool _sending = false;
  bool _updatingStatus = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _controller.clear();
    try {
      await widget.service.sendSupportMessage(
        threadId: widget.ticket.id,
        text: text,
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _updateStatus(String? value) async {
    if (value == null || _updatingStatus) return;
    setState(() => _updatingStatus = true);
    try {
      await widget.service.setThreadStatus(widget.ticket.id, value);
    } finally {
      if (mounted) {
        setState(() => _updatingStatus = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final threadRef = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(widget.ticket.id);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.ticket.subject,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.ticket.ticketDisplayCode}  •  ${widget.ticket.queueLabel}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 4),
              Text(
                widget.ticket.requesterSummary,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: threadRef.snapshots(),
                builder: (context, snapshot) {
                  final raw = snapshot.data?.data();
                  final liveStatus = raw != null
                      ? TicketModel.normalizeStatusKey(raw['status'])
                      : widget.ticket.statusKey;
                  return Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _statusKeys.contains(liveStatus)
                              ? liveStatus
                              : 'open',
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Ticket status',
                          ),
                          items: _statusKeys
                              .map(
                                (k) => DropdownMenuItem(
                                  value: k,
                                  child: Text(
                                    TicketModel.statusLabelFromKey(k),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _updatingStatus ? null : _updateStatus,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        TicketModel.statusLabelFromKey(liveStatus),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Conversation',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: threadRef
                      .collection('messages')
                      .orderBy('createdAt', descending: false)
                      .limit(120)
                      .snapshots(),
                  builder: (_, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final msgs = snap.data!.docs;
                    if (msgs.isEmpty) {
                      return const Center(
                        child: Text(
                          'No messages yet. Start the support conversation.',
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: msgs.length,
                      itemBuilder: (_, idx) => _TicketMessageTile(
                        doc: msgs[idx],
                        ticket: widget.ticket,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        labelText: 'Reply to ticket',
                        hintText:
                            'Type a reply for the fabricator or homeowner',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Send'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketMessageTile extends StatelessWidget {
  const _TicketMessageTile({required this.doc, required this.ticket});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final TicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final senderId = data['senderId']?.toString() ?? '';
    final text = data['text']?.toString() ?? '';
    final createdAt = data['createdAt'];
    final isCx = senderId == FirebaseAuth.instance.currentUser?.uid;
    final senderLabel = isCx ? 'CX Agent' : ticket.requesterLabel;
    final time = createdAt is Timestamp
        ? TimeOfDay.fromDateTime(createdAt.toDate().toLocal()).format(context)
        : '';

    return Align(
      alignment: isCx ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.45,
        ),
        decoration: BoxDecoration(
          color: isCx ? Colors.brown.shade700 : Colors.grey.shade200,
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
              time.isEmpty ? senderLabel : '$senderLabel • $time',
              style: TextStyle(
                fontSize: 10,
                color: isCx ? Colors.white70 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

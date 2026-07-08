import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/tickets_service.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  TicketModel? _selectedTicket;

  @override
  Widget build(BuildContext context) {
    final service = TicketsService();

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

          final tickets = snapshot.data!.docs
              .map(TicketModel.fromFirestore)
              .toList();
          final selected = _resolveSelection(tickets);

          if (tickets.isEmpty) {
            return _EmptyTicketsState();
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 1100;
              if (!isWide) {
                return _TicketsListPane(
                  tickets: tickets,
                  selectedTicketId: selected?.id,
                  service: service,
                  onSelect: (ticket) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _TicketConversationPage(
                          ticket: ticket,
                          service: service,
                        ),
                      ),
                    );
                  },
                );
              }

              return Row(
                children: [
                  SizedBox(
                    width: 400,
                    child: _TicketsListPane(
                      tickets: tickets,
                      selectedTicketId: selected?.id,
                      service: service,
                      onSelect: (ticket) {
                        setState(() => _selectedTicket = ticket);
                      },
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: selected == null
                        ? const _TicketDetailPlaceholder()
                        : _TicketConversationScaffold(
                            ticket: selected,
                            service: service,
                            embedInScaffold: false,
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  TicketModel? _resolveSelection(List<TicketModel> tickets) {
    if (tickets.isEmpty) {
      _selectedTicket = null;
      return null;
    }

    final selectedId = _selectedTicket?.id;
    if (selectedId == null) {
      _selectedTicket = tickets.first;
      return _selectedTicket;
    }

    final match = tickets.where((ticket) => ticket.id == selectedId);
    if (match.isEmpty) {
      _selectedTicket = tickets.first;
      return _selectedTicket;
    }

    _selectedTicket = match.first;
    return _selectedTicket;
  }
}

class _TicketsListPane extends StatelessWidget {
  const _TicketsListPane({
    required this.tickets,
    required this.selectedTicketId,
    required this.service,
    required this.onSelect,
  });

  final List<TicketModel> tickets;
  final String? selectedTicketId;
  final TicketsService service;
  final ValueChanged<TicketModel> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.grey.shade50),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.brown.shade100,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.support_agent,
                        color: Colors.brown.shade700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chat Support',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${tickets.length} active support threads',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Open a thread to reply, update status, and use predefined support messages.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: tickets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final ticket = tickets[index];
                final isSelected = ticket.id == selectedTicketId;
                return _TicketListCard(
                  ticket: ticket,
                  service: service,
                  isSelected: isSelected,
                  onTap: () => onSelect(ticket),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketListCard extends StatelessWidget {
  const _TicketListCard({
    required this.ticket,
    required this.service,
    required this.isSelected,
    required this.onTap,
  });

  static const List<String> _statusKeys = [
    'open',
    'pending',
    'resolved',
    'closed',
  ];

  final TicketModel ticket;
  final TicketsService service;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFFF3ECE5) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? Colors.brown.shade300 : Colors.grey.shade200,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: _statusColor(ticket.statusLabel),
                    child: const Icon(
                      Icons.support_agent,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.subject,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket.ticketDisplayCode,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _StatusBadge(statusLabel: ticket.statusLabel),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${ticket.queueLabel} • ${ticket.requesterSummary}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              Text(
                ticket.preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade800),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _statusKeys.contains(ticket.statusKey)
                    ? ticket.statusKey
                    : 'open',
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: _statusKeys
                    .map(
                      (key) => DropdownMenuItem<String>(
                        value: key,
                        child: Text(TicketModel.statusLabelFromKey(key)),
                      ),
                    )
                    .toList(),
                onChanged: (value) async {
                  if (value == null) return;
                  try {
                    await service.setThreadStatus(ticket.id, value);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not update ticket status.'),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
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
}

class _TicketConversationPage extends StatelessWidget {
  const _TicketConversationPage({required this.ticket, required this.service});

  final TicketModel ticket;
  final TicketsService service;

  @override
  Widget build(BuildContext context) {
    return _TicketConversationScaffold(
      ticket: ticket,
      service: service,
      embedInScaffold: true,
    );
  }
}

class _TicketConversationScaffold extends StatefulWidget {
  const _TicketConversationScaffold({
    required this.ticket,
    required this.service,
    required this.embedInScaffold,
  });

  final TicketModel ticket;
  final TicketsService service;
  final bool embedInScaffold;

  @override
  State<_TicketConversationScaffold> createState() =>
      _TicketConversationScaffoldState();
}

class _TicketConversationScaffoldState
    extends State<_TicketConversationScaffold> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _messagesController = ScrollController();
  bool _sending = false;
  bool _updatingStatus = false;

  @override
  void dispose() {
    _controller.dispose();
    _messagesController.dispose();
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

  Future<void> _applyQuickReply(String text) async {
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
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

    final body = Column(
      children: [
        _TicketConversationHeader(ticket: widget.ticket),
        Expanded(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: threadRef.snapshots(),
            builder: (context, snapshot) {
              final raw = snapshot.data?.data();
              final liveStatus = raw != null
                  ? TicketModel.normalizeStatusKey(raw['status'])
                  : widget.ticket.statusKey;

              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  children: [
                    _ConversationMetaCard(
                      ticket: widget.ticket,
                      liveStatus: liveStatus,
                      updatingStatus: _updatingStatus,
                      onStatusChanged: _updateStatus,
                    ),
                    const SizedBox(height: 16),
                    _QuickRepliesCard(
                      replies: _predefinedRepliesFor(widget.ticket),
                      onReplyTap: _applyQuickReply,
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                18,
                                20,
                                12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Conversation',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    'Support thread',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            Expanded(
                              child:
                                  StreamBuilder<
                                    QuerySnapshot<Map<String, dynamic>>
                                  >(
                                    stream: threadRef
                                        .collection('messages')
                                        .orderBy('createdAt', descending: false)
                                        .limit(120)
                                        .snapshots(),
                                    builder: (_, snap) {
                                      if (!snap.hasData) {
                                        return const Center(
                                          child: CircularProgressIndicator(),
                                        );
                                      }
                                      final docs = snap.data!.docs;
                                      if (docs.isEmpty) {
                                        return const Center(
                                          child: Text(
                                            'No messages yet. Start the support conversation.',
                                          ),
                                        );
                                      }

                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (_messagesController
                                                .hasClients) {
                                              _messagesController.jumpTo(
                                                _messagesController
                                                    .position
                                                    .maxScrollExtent,
                                              );
                                            }
                                          });

                                      return ListView.builder(
                                        controller: _messagesController,
                                        padding: const EdgeInsets.all(18),
                                        itemCount: docs.length,
                                        itemBuilder: (_, index) =>
                                            _TicketMessageTile(
                                              doc: docs[index],
                                              ticket: widget.ticket,
                                            ),
                                      );
                                    },
                                  ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _controller,
                                      minLines: 3,
                                      maxLines: 6,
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
                                  FilledButton.icon(
                                    onPressed: _sending ? null : _send,
                                    icon: _sending
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.send_rounded),
                                    label: Text(_sending ? 'Sending' : 'Send'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );

    if (!widget.embedInScaffold) {
      return body;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4F0),
      appBar: AppBar(title: const Text('Chat Support')),
      body: body,
    );
  }

  List<String> _predefinedRepliesFor(TicketModel ticket) {
    final baseReplies = <String>[
      'Thank you for contacting support. We are reviewing your request now.',
      'We have received your message and will update you shortly.',
      'Please share any screenshots or extra details that can help us verify the issue faster.',
      'Your request has been forwarded to the relevant department for review.',
    ];

    if (ticket.isFabricatorSupport) {
      return [
        ...baseReplies,
        'Please upload the required business documents so we can continue verification.',
        'Your fabrication account review is in progress. We will notify you after verification.',
      ];
    }

    if (ticket.isHomeownerSupport) {
      return [
        ...baseReplies,
        'Please confirm the estimate or bid reference connected to this issue.',
        'We are checking your homeowner request and will respond with the next step soon.',
      ];
    }

    return [
      ...baseReplies,
      'We are coordinating internally and will update this support thread soon.',
    ];
  }
}

class _TicketConversationHeader extends StatelessWidget {
  const _TicketConversationHeader({required this.ticket});

  final TicketModel ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.brown.shade700, const Color(0xFF83614C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ticket.subject,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _HeaderPill(label: ticket.ticketDisplayCode),
              _HeaderPill(label: ticket.queueLabel),
              _HeaderPill(label: ticket.requesterSummary),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConversationMetaCard extends StatelessWidget {
  const _ConversationMetaCard({
    required this.ticket,
    required this.liveStatus,
    required this.updatingStatus,
    required this.onStatusChanged,
  });

  static const List<String> _statusKeys = [
    'open',
    'pending',
    'resolved',
    'closed',
  ];

  final TicketModel ticket;
  final String liveStatus;
  final bool updatingStatus;
  final ValueChanged<String?> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Wrap(
              spacing: 18,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusKeys.contains(liveStatus)
                        ? liveStatus
                        : 'open',
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Ticket status',
                      border: OutlineInputBorder(),
                    ),
                    items: _statusKeys
                        .map(
                          (key) => DropdownMenuItem<String>(
                            value: key,
                            child: Text(TicketModel.statusLabelFromKey(key)),
                          ),
                        )
                        .toList(),
                    onChanged: updatingStatus ? null : onStatusChanged,
                  ),
                ),
                _InfoBlock(label: 'Requester', value: ticket.requesterLabel),
                _InfoBlock(
                  label: 'Updated',
                  value: _formatDate(ticket.updatedAt),
                ),
                _StatusBadge(
                  statusLabel: TicketModel.statusLabelFromKey(liveStatus),
                ),
              ],
            ),
            if (ticket.bidId != null && ticket.bidId!.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Bid reference: ${ticket.bidId}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    if (value.millisecondsSinceEpoch == 0) {
      return 'Unknown';
    }
    return DateFormat('dd MMM yyyy, hh:mm a').format(value.toLocal());
  }
}

class _QuickRepliesCard extends StatelessWidget {
  const _QuickRepliesCard({required this.replies, required this.onReplyTap});

  final List<String> replies;
  final ValueChanged<String> onReplyTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Predefined Messages',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap any quick reply to load it into the message box before sending.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: replies
                  .map(
                    (reply) => ActionChip(
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Text(
                          reply,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      onPressed: () => onReplyTap(reply),
                    ),
                  )
                  .toList(),
            ),
          ],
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
        ? DateFormat('hh:mm a').format(createdAt.toDate().toLocal())
        : '';

    return Align(
      alignment: isCx ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.42,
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.statusLabel});

  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final color = switch (statusLabel) {
      'Open' => Colors.orange,
      'In Progress' => Colors.blue,
      'Resolved' => Colors.green,
      'Closed' => Colors.grey,
      _ => Colors.grey,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statusLabel,
        style: TextStyle(
          color: color.shade700,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TicketDetailPlaceholder extends StatelessWidget {
  const _TicketDetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFFF7F4F0)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mark_chat_read_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Select a support thread',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Open a thread from the left to review messages and send replies.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTicketsState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
}

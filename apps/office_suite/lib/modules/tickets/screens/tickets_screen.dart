import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/tickets_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen>
    with TickerProviderStateMixin {
  TicketModel? _selectedTicket;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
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
                  entranceAnimation: _entranceController,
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
                      entranceAnimation: _entranceController,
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
                            ambientAnimation: _ambientController,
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
    required this.entranceAnimation,
    required this.onSelect,
  });

  final List<TicketModel> tickets;
  final String? selectedTicketId;
  final TicketsService service;
  final Animation<double> entranceAnimation;
  final ValueChanged<TicketModel> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.background),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 10, 8),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0E4B3B), Color(0xFF2E8363)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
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
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: const Icon(
                        Icons.support_agent,
                        color: Colors.white,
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
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${tickets.length} active support threads',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.white70),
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
                  ).textTheme.bodySmall?.copyWith(color: Colors.white70),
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
                  animation: CurvedAnimation(
                    parent: entranceAnimation,
                    curve: Interval(
                      (index * 0.055).clamp(0.0, 0.55),
                      ((index * 0.055) + 0.42).clamp(0.42, 1.0),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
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
    required this.animation,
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
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.08, 0),
          end: Offset.zero,
        ).animate(animation),
        child: Material(
          color: isSelected ? const Color(0xFFEAF6F0) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : Colors.black.withValues(alpha: 0.04),
                    blurRadius: isSelected ? 18 : 12,
                    offset: const Offset(0, 6),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.mark_chat_read_outlined
                            : Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          isSelected
                              ? 'Active conversation'
                              : 'Open conversation',
                          style: AppText.label.copyWith(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _TicketStatusControl(
                        statusKey: _statusKeys.contains(ticket.statusKey)
                            ? ticket.statusKey
                            : 'open',
                        statusKeys: _statusKeys,
                        onSelected: (value) async {
                          try {
                            await service.setThreadStatus(ticket.id, value);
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

  Color _statusColor(String statusLabel) {
    switch (statusLabel) {
      case 'Open':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Resolved':
        return AppColors.success;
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
    this.ambientAnimation,
  });

  final TicketModel ticket;
  final TicketsService service;
  final bool embedInScaffold;
  final Animation<double>? ambientAnimation;

  @override
  State<_TicketConversationScaffold> createState() =>
      _TicketConversationScaffoldState();
}

class _TicketConversationScaffoldState
    extends State<_TicketConversationScaffold> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _messagesController = ScrollController();
  bool _sending = false;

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

  @override
  Widget build(BuildContext context) {
    final threadRef = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(widget.ticket.id);

    final body = Column(
      children: [
        _TicketConversationHeader(
          ticket: widget.ticket,
          animation: widget.ambientAnimation,
        ),
        Expanded(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: threadRef.snapshots(),
            builder: (context, snapshot) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 16, 16),
                child: Column(
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                          boxShadow: AppShadow.card,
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
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF6F0),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.forum_outlined,
                                      color: AppColors.primary,
                                      size: 19,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              child: _ConversationToolbar(
                                replies: _predefinedRepliesFor(widget.ticket),
                                onReplyTap: _applyQuickReply,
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
                                        return const _EmptyConversationState();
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
                                      decoration: InputDecoration(
                                        labelText: 'Reply to ticket',
                                        hintText:
                                            'Type a reply for the fabricator or homeowner',
                                        prefixIcon: const Padding(
                                          padding: EdgeInsets.only(bottom: 48),
                                          child: Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFF7FAF8),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          borderSide: const BorderSide(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          borderSide: const BorderSide(
                                            color: AppColors.border,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(112, 54),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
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
      backgroundColor: AppColors.background,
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
  const _TicketConversationHeader({required this.ticket, this.animation});

  final TicketModel ticket;
  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    final effectiveAnimation = animation ?? const AlwaysStoppedAnimation(0.5);
    return AnimatedBuilder(
      animation: effectiveAnimation,
      builder: (context, _) {
        final value = effectiveAnimation.value;
        return Container(
          margin: const EdgeInsets.fromLTRB(10, 16, 16, 0),
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0E4B3B), Color(0xFF2E8363)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28 + (value * 24),
                top: -62,
                child: const _SupportRing(size: 150),
              ),
              Positioned(
                right: 78 - (value * 18),
                bottom: -70,
                child: const _SupportRing(size: 120),
              ),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.headset_mic_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${ticket.ticketDisplayCode}  •  ${ticket.requesterSummary}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _StatusBadge(statusLabel: ticket.statusLabel),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConversationToolbar extends StatelessWidget {
  const _ConversationToolbar({required this.replies, required this.onReplyTap});
  final List<String> replies;
  final ValueChanged<String> onReplyTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _CollapsibleQuickReplies(replies: replies, onReplyTap: onReplyTap),
      ],
    );
  }
}

class _CollapsibleQuickReplies extends StatefulWidget {
  const _CollapsibleQuickReplies({
    required this.replies,
    required this.onReplyTap,
  });

  final List<String> replies;
  final ValueChanged<String> onReplyTap;

  @override
  State<_CollapsibleQuickReplies> createState() =>
      _CollapsibleQuickRepliesState();
}

class _CollapsibleQuickRepliesState extends State<_CollapsibleQuickReplies> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8F5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD9E8E0)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          'Predefined Messages',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _expanded
              ? 'Tap a quick reply to load it into the message box.'
              : 'Expand to use canned support replies.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
        ),
        onExpansionChanged: (expanded) {
          setState(() => _expanded = expanded);
        },
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: widget.replies
                .map(
                  (reply) => ActionChip(
                    avatar: const Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(
                        reply,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    onPressed: () => widget.onReplyTap(reply),
                  ),
                )
                .toList(),
          ),
        ],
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
          color: isCx ? const Color(0xFF237257) : const Color(0xFFF1F5F3),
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

class _SupportRing extends StatelessWidget {
  const _SupportRing({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 2,
          ),
        ),
      ),
    );
  }
}

class _EmptyConversationState extends StatelessWidget {
  const _EmptyConversationState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF6F0),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.forum_outlined,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Start the conversation',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'No messages yet. Use a quick reply or write a personal response.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _TicketStatusControl extends StatelessWidget {
  const _TicketStatusControl({
    required this.statusKey,
    required this.statusKeys,
    required this.onSelected,
  });

  final String statusKey;
  final List<String> statusKeys;
  final ValueChanged<String> onSelected;

  Color _colorFor(String key) {
    return switch (key) {
      'open' => AppColors.warning,
      'pending' => AppColors.info,
      'resolved' => AppColors.success,
      'closed' => AppColors.textSecondary,
      _ => AppColors.textSecondary,
    };
  }

  IconData _iconFor(String key) {
    return switch (key) {
      'open' => Icons.radio_button_checked_rounded,
      'pending' => Icons.schedule_rounded,
      'resolved' => Icons.check_circle_rounded,
      'closed' => Icons.lock_outline_rounded,
      _ => Icons.circle_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(statusKey);
    return PopupMenuButton<String>(
      tooltip: 'Change ticket status',
      elevation: 12,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: onSelected,
      itemBuilder: (context) => statusKeys
          .map(
            (key) => PopupMenuItem<String>(
              value: key,
              height: 44,
              child: Row(
                children: [
                  Icon(_iconFor(key), size: 17, color: _colorFor(key)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      TicketModel.statusLabelFromKey(key),
                      style: AppText.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (key == statusKey)
                    const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                ],
              ),
            ),
          )
          .toList(growable: false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: .18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_iconFor(statusKey), size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              'Change status',
              style: AppText.label.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 16, color: color),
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

class _TicketDetailPlaceholder extends StatelessWidget {
  const _TicketDetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.background),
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

import 'package:cloud_firestore/cloud_firestore.dart';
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
                    'When homeowners open Support Chat, threads appear here automatically.',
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
                    child: Icon(Icons.support_agent,
                        color: Colors.white, size: 20),
                  ),
                  title: Text(ticket.subject,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ticket.ticketDisplayCode,
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[700])),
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
                      value: _statusKeys.contains(ticket.statusKey)
                          ? ticket.statusKey
                          : 'open',
                      decoration:
                          const InputDecoration(isDense: true, labelText: 'Status'),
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
                          /* snackbar handled by caller if needed */
                        }
                      },
                    ),
                  ),
                  onTap: () => _showDetails(context, ticket),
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

  void _showDetails(BuildContext context, TicketModel ticket) {
    final service = TicketsService();
    final threadRef = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(ticket.id);

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.subject,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  '${ticket.ticketDisplayCode}  •  ${ticket.statusLabel}',
                  style:
                      Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
                ),
                const SizedBox(height: 12),
                Text('Recent messages',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: threadRef
                        .collection('messages')
                        .orderBy('createdAt', descending: true)
                        .limit(80)
                        .snapshots(),
                    builder: (_, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final msgs = snap.data!.docs;
                      if (msgs.isEmpty) {
                        return const Center(child: Text('No messages yet.'));
                      }
                      return ListView.builder(
                        reverse: true,
                        itemCount: msgs.length,
                        itemBuilder: (_, idx) {
                          final m = msgs[idx].data();
                          final txt = (m['text'] ?? '').toString();
                          final ts = m['createdAt'];
                          final time = ts is Timestamp
                              ? TimeOfDay.fromDateTime(ts.toDate().toLocal())
                                  .format(context)
                              : '';
                          return ListTile(
                            dense: true,
                            title: Text(txt),
                            subtitle: Text(time),
                          );
                        },
                      );
                    },
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

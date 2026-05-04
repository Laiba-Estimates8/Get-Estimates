import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/tickets_service.dart';
import 'package:office_suite/services/auth_service.dart';

class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TicketsService service = TicketsService();

    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: service.getTicketsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          final tickets =
              docs.map((d) => TicketModel.fromFirestore(d)).toList();

          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No tickets yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600])),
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
                    backgroundColor: _statusColor(ticket.status),
                    child: Icon(Icons.support_agent,
                        color: Colors.white, size: 20),
                  ),
                  title: Text(ticket.subject),
                  subtitle: Text(
                      '${ticket.status} • ${ticket.messages.length} messages'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showDetails(context, ticket),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreate(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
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
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.subject,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('Status: ${ticket.status}'),
                Text('Messages: ${ticket.messages.length}'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreate(BuildContext context) {
    final subjectController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Ticket'),
        content: TextField(
          controller: subjectController,
          decoration: const InputDecoration(
              labelText: 'Subject', hintText: 'Enter ticket subject'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (subjectController.text.trim().isEmpty) return;
              final ticket = TicketModel(
                id: '',
                subject: subjectController.text.trim(),
                status: 'Open',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
                assignedTo: AuthService().currentUser?.uid,
              );
              await TicketsService().createTicket(ticket);
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ticket created')));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

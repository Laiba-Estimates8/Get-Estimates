import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/vetting_request_model.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/services/auth_service.dart';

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
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getVettingRequestsStream(
          assignedTo: filterByAssigned ? userId : null,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          final requests = docs
              .map((d) => VettingRequestModel.fromFirestore(d))
              .toList();

          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fact_check, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No vetting requests yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, i) {
              final req = requests[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _statusColor(req.status),
                    child: Icon(
                      Icons.fact_check,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text('Lead: ${req.leadId ?? '-'}'),
                  subtitle: Text(
                    '${req.status} • ${req.assignedToEmail ?? 'Unassigned'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showDetails(context, req),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: !widget.filterByAssigned
          ? FloatingActionButton(
              onPressed: () => _showCreate(context),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Pending':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _showDetails(BuildContext context, VettingRequestModel req) {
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
                Text(
                  'Vetting Request',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('Lead: ${req.leadId ?? '-'}'),
                Text('Status: ${req.status}'),
                Text('Assigned: ${req.assignedToEmail ?? 'Unassigned'}'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreate(BuildContext context) {
    final leadIdController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Vetting Request'),
        content: TextField(
          controller: leadIdController,
          decoration: const InputDecoration(
            labelText: 'Lead ID',
            hintText: 'Enter lead ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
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
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

import 'package:cloud_functions/cloud_functions.dart';
import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/repositories/whatchimp_repository.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/tickets_service.dart';

class FirestoreWhatChimpRepository implements WhatChimpRepository {
  FirestoreWhatChimpRepository({
    TicketsService? ticketsService,
    FirebaseFunctions? functions,
  }) : _ticketsService = ticketsService ?? TicketsService(),
       _functions = functions ?? FirebaseFunctions.instance;

  final TicketsService _ticketsService;
  final FirebaseFunctions _functions;

  @override
  Future<WhatChimpProviderSnapshot> loadProviderSnapshot() async {
    final callable = _functions.httpsCallable('getWhatChimpOperationsSnapshot');
    final result = await callable.call<Map<String, dynamic>>();
    return WhatChimpProviderSnapshot.fromMap(
      Map<String, dynamic>.from(result.data),
    );
  }

  @override
  Stream<WhatChimpOverview> watchOverview() {
    return _ticketsService.getTicketsStream().map((snapshot) {
      final tickets = snapshot.docs.map(TicketModel.fromFirestore).toList();
      final channelCounts = <String, int>{};
      final audience = <String>{};
      var unread = 0;
      var unassigned = 0;
      var humanControlled = 0;
      var dueFollowUps = 0;
      var resolved = 0;

      for (final ticket in tickets) {
        channelCounts.update(
          ticket.channelLabel,
          (value) => value + 1,
          ifAbsent: () => 1,
        );
        final identity = ticket.requesterId.isNotEmpty
            ? ticket.requesterId
            : ticket.id;
        audience.add(identity);
        if (ticket.unreadCount > 0) {
          unread += 1;
        }
        if (ticket.assignedTo?.trim().isNotEmpty != true) {
          unassigned += 1;
        }
        if (ticket.isHumanControlled) {
          humanControlled += 1;
        }
        if (ticket.hasDueFollowUp) {
          dueFollowUps += 1;
        }
        if (ticket.statusKey == 'resolved' || ticket.statusKey == 'closed') {
          resolved += 1;
        }
      }

      return WhatChimpOverview(
        totalConversations: tickets.length,
        unread: unread,
        unassigned: unassigned,
        humanControlled: humanControlled,
        dueFollowUps: dueFollowUps,
        resolved: resolved,
        uniqueAudience: audience.length,
        channelCounts: channelCounts,
      );
    });
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/ticket_model.dart';

class TicketsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'tickets';

  Stream<QuerySnapshot> getTicketsStream() {
    return _firestore.collection(_collection).snapshots();
  }

  Future<List<TicketModel>> getTickets() async {
    final snapshot = await _firestore.collection(_collection).get();
    return snapshot.docs.map((d) => TicketModel.fromFirestore(d)).toList();
  }

  Future<String> createTicket(TicketModel ticket) async {
    final doc =
        await _firestore.collection(_collection).add(ticket.toFirestore());
    return doc.id;
  }

  Future<void> updateTicket(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _firestore.collection(_collection).doc(id).update(data);
  }

  Future<void> addMessage(String id, Map<String, dynamic> message) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    final data = doc.data() ?? {};
    final messages = List<Map<String, dynamic>>.from(data['messages'] ?? []);
    messages.add(message);
    await updateTicket(id, {'messages': messages});
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/report_model.dart';

class ReportsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'reports';

  Stream<QuerySnapshot> getReportsStream() {
    return _firestore.collection(_collection).snapshots();
  }

  Future<List<ReportModel>> getReports() async {
    final snapshot = await _firestore.collection(_collection).get();
    return snapshot.docs.map((d) => ReportModel.fromFirestore(d)).toList();
  }

  Future<String> createReport(ReportModel report) async {
    final doc = await _firestore
        .collection(_collection)
        .add(report.toFirestore());
    return doc.id;
  }
}

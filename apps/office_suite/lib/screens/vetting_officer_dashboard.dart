import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/services/reports_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/models/vetting_request_model.dart';
import 'package:office_suite/models/report_model.dart';
import 'package:office_suite/screens/vetting_form_screen.dart';

class VettingOfficerDashboard extends StatelessWidget {
  const VettingOfficerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Vetting Officer',
      icon: Icons.fact_check,
      subtitle: 'Assigned vetting queue — fill forms and generate reports',
      role: 'VettingOfficer',
      capabilities: const [
        'Access assigned Vetting Requests.',
        'Fill out detailed digital inspection form.',
        'Generate and print PDF Vetting Reports on completion.',
      ],
      homeBuilder: (context, role) => const _VettingHomeView(),
    );
  }
}

class _VettingHomeView extends StatelessWidget {
  const _VettingHomeView();

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final uid = auth.currentUser?.uid;
    final service = VettingRequestsService();

    return StreamBuilder<QuerySnapshot>(
      stream: service.getVettingRequestsStream(assignedTo: uid),
      builder: (context, snap) {
        final requests = snap.hasData
            ? snap.data!.docs
                  .map((d) => VettingRequestModel.fromFirestore(d))
                  .toList()
            : <VettingRequestModel>[];

        final pending = requests.where((r) => r.status == 'Pending').length;
        final inProgress = requests
            .where((r) => r.status == 'In Progress')
            .length;
        final completed = requests.where((r) => r.status == 'Completed').length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _VStat(
                    label: 'Pending',
                    value: '$pending',
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 10),
                  _VStat(
                    label: 'In Progress',
                    value: '$inProgress',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 10),
                  _VStat(
                    label: 'Completed',
                    value: '$completed',
                    color: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Vetting Queue',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VettingFormScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Vetting Form'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (requests.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('No vetting requests assigned yet.'),
                    ),
                  ),
                )
              else
                ...requests.map((r) => _VettingCard(req: r, service: service)),
            ],
          ),
        );
      },
    );
  }
}

class _VettingCard extends StatelessWidget {
  const _VettingCard({required this.req, required this.service});
  final VettingRequestModel req;
  final VettingRequestsService service;

  Color _color(String s) {
    if (s == 'Completed') return Colors.green;
    if (s == 'In Progress') return Colors.blue;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _color(req.status),
                  child: const Icon(Icons.home, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Request: ${req.leadId ?? req.id}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        req.status,
                        style: TextStyle(
                          color: _color(req.status),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                if (req.status != 'Completed') ...[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openInspectionForm(context),
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('Fill Form'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (req.status == 'Completed') ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _generatePDF(context, req),
                      icon: Icon(
                        Icons.picture_as_pdf,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: Text(
                        'Generate PDF',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openInspectionForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VettingFormScreen(vettingRequestId: req.id),
      ),
    );
  }

  Future<void> _generatePDF(
    BuildContext context,
    VettingRequestModel req,
  ) async {
    // Fetch the latest report for this request
    final reports = await ReportsService().getReports();
    final report = reports.where((r) => r.vettingRequestId == req.id).isNotEmpty
        ? reports.firstWhere((r) => r.vettingRequestId == req.id)
        : null;

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'VETTING INSPECTION REPORT',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 12),
            pw.Divider(),
            pw.SizedBox(height: 12),
            pw.Text('Request ID: ${req.id}'),
            pw.Text('Lead ID: ${req.leadId ?? '-'}'),
            pw.Text('Status: ${req.status}'),
            pw.Text('Date: ${DateTime.now()}'),
            pw.SizedBox(height: 20),
            if (report != null) ...[
              pw.Text(
                'MEASUREMENTS',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              pw.SizedBox(height: 8),
              ...?(report.measurements?.entries.map(
                (e) => pw.Text('${e.key}: ${e.value}'),
              )),
              pw.SizedBox(height: 16),
              pw.Text(
                'NOTES',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(report.notes ?? 'No notes'),
            ] else
              pw.Text('No inspection data available.'),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }
}

class _InspectionFormScreen extends StatefulWidget {
  const _InspectionFormScreen({required this.req, required this.service});
  final VettingRequestModel req;
  final VettingRequestsService service;

  @override
  State<_InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<_InspectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesCtrl = TextEditingController();
  final Map<String, TextEditingController> _measurements = {
    'Window Width (m)': TextEditingController(),
    'Window Height (m)': TextEditingController(),
    'Door Width (m)': TextEditingController(),
    'Door Height (m)': TextEditingController(),
    'Wall Thickness (m)': TextEditingController(),
    'Number of Windows': TextEditingController(),
    'Number of Doors': TextEditingController(),
  };
  bool _loading = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    for (final c in _measurements.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final measurementData = {
        for (final e in _measurements.entries) e.key: e.value.text.trim(),
      };
      // Save report
      await ReportsService().createReport(
        ReportModel(
          id: '',
          vettingRequestId: widget.req.id,
          measurements: measurementData,
          notes: _notesCtrl.text.trim(),
          createdBy: AuthService().currentUser?.email,
          createdAt: DateTime.now(),
        ),
      );
      // Mark vetting request as Completed
      await widget.service.completeVettingRequest(widget.req.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Inspection Form'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Request: ${widget.req.leadId ?? widget.req.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Status: ${widget.req.status}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Measurements',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ..._measurements.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: e.value,
                    decoration: InputDecoration(
                      labelText: e.key,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.straighten),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Structural Notes & AR Data',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText:
                      'Notes (structural observations, AR data, condition)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                ),
                maxLines: 5,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please add notes' : null,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: const Text('Submit Report'),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VStat extends StatelessWidget {
  const _VStat({required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

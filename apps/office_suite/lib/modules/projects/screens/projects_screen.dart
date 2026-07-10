import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:office_suite/models/finance_transaction_model.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/finance_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kProjectsColor = Color(0xFF2563EB);

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: adaptivePagePadding(context),
              vertical: 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kProjectsColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.apartment_outlined,
                    color: _kProjectsColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Projects', style: AppText.h3),
                      Text(
                        'Projects generated from accepted fabricator bids',
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('bid_projects')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text('Error loading projects: ${snap.error}'),
                  );
                }
                final docs = (snap.data?.docs ?? const [])
                    .where(
                      (d) => _ProjectData.fromMap(d.id, d.data()).isStarted,
                    )
                    .toList();
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.apartment_outlined,
                          size: 52,
                          color: AppColors.textHint.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text('No started projects found', style: AppText.body),
                        const SizedBox(height: 4),
                        Text(
                          'Projects will appear here after bids are accepted and started.',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: docs.length,
                  itemBuilder: (context, i) => _ProjectCard(doc: docs[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final p = _ProjectData.fromMap(doc.id, doc.data());
    final money = NumberFormat('#,##0', 'en_US');
    final share = (p.fabricatorSharePercent ?? 70).toDouble();
    final quote = p.acceptedQuote ?? 0;
    final fabricatorShare = quote * (share / 100);
    final companyShare = quote - fabricatorShare;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HoverCard(
        padding: const EdgeInsets.all(14),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _ProjectDetailsDialog(project: p),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.projectName,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _kProjectsColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    p.statusLabel,
                    style: AppText.bodySmall.copyWith(
                      color: _kProjectsColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Homeowner: ${p.homeownerName}', style: AppText.bodySmall),
            Text('Fabricator: ${p.fabricatorName}', style: AppText.bodySmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _ChipTag(
                  icon: Icons.currency_rupee_outlined,
                  label: 'Quoted: PKR ${money.format(quote)}',
                  color: AppColors.info,
                ),
                _ChipTag(
                  icon: Icons.percent_outlined,
                  label: 'Fabricator share: ${share.toStringAsFixed(1)}%',
                  color: AppColors.warning,
                ),
                _ChipTag(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Company share: PKR ${money.format(companyShare)}',
                  color: AppColors.success,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectDetailsDialog extends StatefulWidget {
  const _ProjectDetailsDialog({required this.project});
  final _ProjectData project;

  @override
  State<_ProjectDetailsDialog> createState() => _ProjectDetailsDialogState();
}

class _ProjectDetailsDialogState extends State<_ProjectDetailsDialog> {
  final _shareCtrl = TextEditingController();
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _shareCtrl.text = ((widget.project.fabricatorSharePercent ?? 70).toDouble())
        .toStringAsFixed(1);
  }

  @override
  void dispose() {
    _shareCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateReceipt() async {
    final parsed = double.tryParse(_shareCtrl.text.trim());
    if (parsed == null || parsed < 0 || parsed > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid share % between 0 and 100.'),
        ),
      );
      return;
    }
    final quote = widget.project.acceptedQuote ?? 0;
    if (quote <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Accepted quoted price is missing.')),
      );
      return;
    }

    setState(() => _generating = true);
    try {
      final receiptNo =
          'PRJ-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
      final fabricatorShare = quote * (parsed / 100);
      final companyShare = quote - fabricatorShare;
      final uid = AuthService().currentUser?.uid ?? '';
      final createdByName = (AuthService().currentUser?.email ?? '')
          .split('@')
          .first;

      await FirebaseFirestore.instance
          .collection('project_receipts')
          .doc(receiptNo)
          .set({
            'receiptNumber': receiptNo,
            'projectId': widget.project.projectId,
            'projectName': widget.project.projectName,
            'homeownerName': widget.project.homeownerName,
            'fabricatorName': widget.project.fabricatorName,
            'acceptedQuote': quote,
            'fabricatorSharePercent': parsed,
            'fabricatorShareAmount': fabricatorShare,
            'companyShareAmount': companyShare,
            'status': 'generated',
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': uid,
          }, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(widget.project.projectId)
          .set({
            'projectReceiptNumber': receiptNo,
            'fabricatorSharePercent': parsed,
            'fabricatorShareAmount': fabricatorShare,
            'companyShareAmount': companyShare,
            'receiptGeneratedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      await FinanceService().addTransaction(
        type: FinanceTxType.incoming,
        category: FinanceCategory.projectShare,
        concernName: widget.project.projectName,
        amount: companyShare,
        remarks:
            'Due project share from quote (Receipt $receiptNo, Fabricator ${parsed.toStringAsFixed(1)}%)',
        createdBy: uid,
        createdByName: createdByName,
        paymentStatus: FinancePaymentStatus.due,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ProjectReceiptDialog(
          receiptNumber: receiptNo,
          projectId: widget.project.projectId,
          projectName: widget.project.projectName,
          homeownerName: widget.project.homeownerName,
          homeownerPhone: widget.project.homeownerPhone,
          fabricatorName: widget.project.fabricatorName,
          acceptedQuote: quote,
          fabricatorSharePercent: parsed,
          fabricatorShareAmount: fabricatorShare,
          companyShareAmount: companyShare,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to generate receipt: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    final money = NumberFormat('#,##0', 'en_US');
    final quote = p.acceptedQuote ?? 0;
    final share =
        double.tryParse(_shareCtrl.text.trim()) ??
        (p.fabricatorSharePercent ?? 70).toDouble();
    final fabricatorShare = quote * (share / 100);
    final companyShare = quote - fabricatorShare;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 26),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 740),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              decoration: const BoxDecoration(
                color: _kProjectsColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.apartment_outlined, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Project • ${p.projectName}',
                      style: AppText.h3.copyWith(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _InfoTile(
                      title: 'Project Details',
                      rows: [
                        'Project: ${p.projectName}',
                        'Status: ${p.statusLabel}',
                        'Homeowner: ${p.homeownerName}',
                        'Phone: ${p.homeownerPhone}',
                        'Fabricator: ${p.fabricatorName}',
                      ],
                    ),
                    const SizedBox(height: 10),
                    _InfoTile(
                      title: 'Pricing Details',
                      rows: [
                        'Accepted quoted price: PKR ${money.format(quote)}',
                        'Accepted proposal: ${p.acceptedProposal}',
                      ],
                    ),
                    const SizedBox(height: 10),
                    _InfoTile(
                      title: 'Project Share Receipt',
                      rows: [
                        'Set agreed fabricator share %. Receipt and due finance entry will be generated.',
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _shareCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Fabricator share %',
                        hintText: 'e.g. 70',
                        suffixText: '%',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    _InfoTile(
                      title: 'Computed Split',
                      rows: [
                        'Fabricator share: PKR ${money.format(fabricatorShare)}',
                        'Company share: PKR ${money.format(companyShare)}',
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _generating
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _generating ? null : _generateReceipt,
                      icon: _generating
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.receipt_long_outlined),
                      label: Text(
                        _generating
                            ? 'Generating...'
                            : 'Generate Share Receipt',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectReceiptDialog extends StatefulWidget {
  const _ProjectReceiptDialog({
    required this.receiptNumber,
    required this.projectId,
    required this.projectName,
    required this.homeownerName,
    required this.homeownerPhone,
    required this.fabricatorName,
    required this.acceptedQuote,
    required this.fabricatorSharePercent,
    required this.fabricatorShareAmount,
    required this.companyShareAmount,
  });

  final String receiptNumber;
  final String projectId;
  final String projectName;
  final String homeownerName;
  final String homeownerPhone;
  final String fabricatorName;
  final double acceptedQuote;
  final double fabricatorSharePercent;
  final double fabricatorShareAmount;
  final double companyShareAmount;

  @override
  State<_ProjectReceiptDialog> createState() => _ProjectReceiptDialogState();
}

class _ProjectReceiptDialogState extends State<_ProjectReceiptDialog> {
  final _emailCtrl = TextEditingController();
  bool _sending = false;
  bool _downloading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<Uint8List> _buildPdfBytes() async {
    final pdf = pw.Document();
    final money = NumberFormat('#,##0', 'en_US');
    pdf.addPage(
      pw.Page(
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Project Share Receipt',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Receipt #: ${widget.receiptNumber}'),
            pw.Text('Project: ${widget.projectName}'),
            pw.Text('Homeowner: ${widget.homeownerName}'),
            pw.Text('Phone: ${widget.homeownerPhone}'),
            pw.Text('Fabricator: ${widget.fabricatorName}'),
            pw.SizedBox(height: 12),
            pw.Text(
              'Accepted Quote: PKR ${money.format(widget.acceptedQuote)}',
            ),
            pw.Text(
              'Fabricator Share (${widget.fabricatorSharePercent.toStringAsFixed(1)}%): PKR ${money.format(widget.fabricatorShareAmount)}',
            ),
            pw.Text(
              'Company Share: PKR ${money.format(widget.companyShareAmount)}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'Finance note: Due transaction for company project share created.',
            ),
          ],
        ),
      ),
    );
    return pdf.save();
  }

  Future<void> _sendReceiptEmail() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter valid email')));
      return;
    }
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('receipt_email_queue').add({
        'type': 'project_share_receipt',
        'projectId': widget.projectId,
        'receiptNumber': widget.receiptNumber,
        'toEmail': email,
        'projectName': widget.projectName,
        'homeownerName': widget.homeownerName,
        'homeownerPhone': widget.homeownerPhone,
        'fabricatorName': widget.fabricatorName,
        'acceptedQuote': widget.acceptedQuote,
        'fabricatorSharePercent': widget.fabricatorSharePercent,
        'fabricatorShareAmount': widget.fabricatorShareAmount,
        'companyShareAmount': widget.companyShareAmount,
        'status': 'queued',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance
          .collection('project_receipts')
          .doc(widget.receiptNumber)
          .set({'receiptEmail': email}, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Receipt queued to send: $email'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to queue email: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _downloadReceipt() async {
    setState(() => _downloading = true);
    try {
      final bytes = await _buildPdfBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0', 'en_US');
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Project Receipt Generated', style: AppText.h3),
              const SizedBox(height: 6),
              Text(
                'Receipt #: ${widget.receiptNumber}',
                style: AppText.bodySmall,
              ),
              const SizedBox(height: 10),
              _ReceiptRow(label: 'Project', value: widget.projectName),
              _ReceiptRow(label: 'Homeowner', value: widget.homeownerName),
              _ReceiptRow(label: 'Fabricator', value: widget.fabricatorName),
              _ReceiptRow(
                label: 'Accepted Quote',
                value: 'PKR ${money.format(widget.acceptedQuote)}',
              ),
              _ReceiptRow(
                label: 'Fabricator Share',
                value:
                    'PKR ${money.format(widget.fabricatorShareAmount)} (${widget.fabricatorSharePercent.toStringAsFixed(1)}%)',
              ),
              _ReceiptRow(
                label: 'Company Share',
                value: 'PKR ${money.format(widget.companyShareAmount)}',
                valueColor: AppColors.success,
                bold: true,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Send receipt to email',
                  hintText: 'homeowner@email.com',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _downloading ? null : _downloadReceipt,
                      icon: _downloading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined),
                      label: Text(
                        _downloading ? 'Preparing...' : 'Download Receipt',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sending ? null : _sendReceiptEmail,
                      icon: _sending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_outlined),
                      label: Text(_sending ? 'Queueing...' : 'Send Email'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectData {
  _ProjectData({
    required this.projectId,
    required this.projectName,
    required this.statusLabel,
    required this.homeownerName,
    required this.homeownerPhone,
    required this.fabricatorName,
    required this.acceptedProposal,
    required this.acceptedQuote,
    required this.fabricatorSharePercent,
    required this.isStarted,
  });

  final String projectId;
  final String projectName;
  final String statusLabel;
  final String homeownerName;
  final String homeownerPhone;
  final String fabricatorName;
  final String acceptedProposal;
  final double? acceptedQuote;
  final double? fabricatorSharePercent;
  final bool isStarted;

  static _ProjectData fromMap(String id, Map<String, dynamic> m) {
    final acceptedQuote = _firstNum(m, [
      'acceptedQuotationAmount',
      'acceptedAmount',
      'acceptedBidAmount',
      'finalQuotedPrice',
      'quotedPrice',
    ]);
    final status = _firstString(m, [
      'status',
      'projectStatus',
    ], fallback: 'Started');
    final acceptedProposal = _firstString(m, [
      'acceptedProposal',
      'acceptedProposalText',
      'acceptedBidProposal',
    ], fallback: 'Accepted');
    final projectId = _firstString(m, [
      'projectId',
      'generatedProjectId',
    ], fallback: id);
    final started =
        acceptedQuote != null ||
        projectId != id ||
        m['acceptedProposalId'] != null ||
        _containsAny(status.toLowerCase(), [
          'accepted',
          'proposal_selected',
          'project_generated',
          'started',
          'active',
        ]);
    return _ProjectData(
      projectId: projectId,
      projectName: _firstString(m, [
        'projectTitle',
        'projectName',
        'title',
        'name',
      ], fallback: 'Untitled Project'),
      statusLabel: status,
      homeownerName: _firstString(m, [
        'homeownerName',
        'homeOwnerName',
        'ownerName',
        'customerName',
        'clientName',
      ]),
      homeownerPhone: _firstString(m, [
        'homeownerPhone',
        'homeOwnerPhone',
        'phone',
        'clientPhone',
        'customerPhone',
      ]),
      fabricatorName: _firstString(m, [
        'acceptedFabricatorName',
        'fabricatorName',
        'vendorName',
        'acceptedByVendorName',
      ]),
      acceptedProposal: acceptedProposal,
      acceptedQuote: acceptedQuote,
      fabricatorSharePercent: _firstNum(m, [
        'fabricatorSharePercent',
        'agreedSharePercent',
        'projectSharePercent',
        'sharePercent',
      ]),
      isStarted: started,
    );
  }

  static bool _containsAny(String src, List<String> needles) =>
      needles.any(src.contains);

  static String _firstString(
    Map<String, dynamic> m,
    List<String> keys, {
    String fallback = '—',
  }) {
    for (final k in keys) {
      final v = m[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return fallback;
  }

  static double? _firstNum(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is num) return v.toDouble();
    }
    return null;
  }
}

class _ChipTag extends StatelessWidget {
  const _ChipTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.title, required this.rows});
  final String title;
  final List<String> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.label),
          const SizedBox(height: 6),
          ...rows.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(r, style: AppText.bodySmall),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          SizedBox(width: 130, child: Text(label, style: AppText.bodySmall)),
          Expanded(
            child: Text(
              value,
              style: AppText.bodySmall.copyWith(
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

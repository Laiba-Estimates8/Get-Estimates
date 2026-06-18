import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FabricatorSubmitBidPage extends StatefulWidget {
  const FabricatorSubmitBidPage({
    super.key,
    required this.projectId,
    required this.customerBudget,
    this.projectTitle = 'Project',
    this.readOnly = false,
  });

  final String projectId;
  final int customerBudget;
  final String projectTitle;

  /// When true, shows the same layout as submit flow but fields are read-only
  /// and there is no submit action (used from **My Projects → View Bid**).
  final bool readOnly;

  @override
  State<FabricatorSubmitBidPage> createState() =>
      _FabricatorSubmitBidPageState();
}

class _FabricatorSubmitBidPageState extends State<FabricatorSubmitBidPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final TextEditingController _quoteController = TextEditingController();
  final TextEditingController _proposalController = TextEditingController();

  bool _summaryLoaded = false;
  String _summaryTitle = '';
  String _summaryCustomer = '';
  String _summaryWindows = '';
  String _summarySize = '';
  String _summaryQty = '';
  String _specFrame = '—';
  String _specOpenable = '—';
  String _specGlazing = '—';

  @override
  void initState() {
    super.initState();
    if (!widget.readOnly) {
      _quoteController.text = '3';
    }
    _summaryTitle = widget.projectTitle;
    _loadBidProjectContext();
  }

  Future<void> _loadBidProjectContext() async {
    if (widget.projectId.isEmpty) {
      if (mounted) setState(() => _summaryLoaded = true);
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(widget.projectId)
          .get();
      final d = snap.data() ?? {};
      final scope = (d['scope'] ?? '').toString().trim();
      var title = (d['projectTitle'] ?? '').toString().trim();
      if (title.isEmpty) title = scope.isNotEmpty ? scope : widget.projectTitle;
      final customer = (d['homeownerName'] ?? '').toString().trim();
      final payload = Map<String, dynamic>.from(
        (d['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
      final windows = _windowsLine(scope, payload);
      final size = _sizeLine(payload);
      final qty = _quantityLine(scope, payload);
      final mat = (payload['material'] ?? payload['materialLabel'])
          ?.toString()
          .trim();
      if (mounted) {
        setState(() {
          _summaryTitle = title;
          _summaryCustomer = customer.isEmpty ? '—' : customer;
          _summaryWindows = windows;
          _summarySize = size;
          _summaryQty = qty;
          _specFrame =
              (payload['frameColor'] ?? payload['frame'] ?? '—').toString();
          _specOpenable =
              (payload['openableType'] ?? payload['openable'] ?? '—')
                  .toString();
          _specGlazing = (mat != null && mat.isNotEmpty) ? mat : '—';
        });
      }
      if (widget.readOnly) {
        await _loadMyResponse();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _summaryTitle = widget.projectTitle;
          _summaryCustomer = '—';
          _summaryWindows = '—';
          _summarySize = '—';
          _summaryQty = '—';
        });
      }
    } finally {
      if (mounted) setState(() => _summaryLoaded = true);
    }
  }

  Future<void> _loadMyResponse() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    try {
      final q = await FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(widget.projectId)
          .collection('responses')
          .where('vendorId', isEqualTo: uid)
          .get();
      if (q.docs.isEmpty) return;
      var best = q.docs.first;
      for (final doc in q.docs.skip(1)) {
        final a = doc.data()['createdAt'];
        final b = best.data()['createdAt'];
        if (a is Timestamp && b is Timestamp && a.toDate().isAfter(b.toDate())) {
          best = doc;
        }
      }
      final data = best.data();
      final quote = (data['quotationAmount'] as num?)?.round() ?? 0;
      final proposal = (data['proposalText'] ?? '').toString();
      if (!mounted) return;
      setState(() {
        if (quote > 0) _quoteController.text = '$quote';
        _proposalController.text = proposal;
      });
    } catch (_) {}
  }

  static String _windowsLine(String scope, Map<String, dynamic> payload) {
    if (scope == 'windows') {
      final n = payload['panelCount'] ?? payload['windowCount'];
      if (n is num) return '${n.round()} windows';
    }
    return scope.isNotEmpty ? scope : '—';
  }

  static String _sizeLine(Map<String, dynamic> payload) {
    final w = payload['width'] ?? payload['length'];
    final h = payload['height'];
    if (w != null && h != null) return '$w × $h';
    return '—';
  }

  static String _quantityLine(String scope, Map<String, dynamic> payload) {
    if (scope == 'windows') {
      final n = payload['panelCount'] ?? payload['windowCount'];
      if (n is num) return '${n.round()} windows';
    }
    return '—';
  }

  @override
  void dispose() {
    _quoteController.dispose();
    _proposalController.dispose();
    super.dispose();
  }

  int get _quotedPrice {
    return int.tryParse(_quoteController.text.trim()) ?? 0;
  }

  int get _differenceValue => _quotedPrice - widget.customerBudget;

  double get _differencePercent {
    if (widget.customerBudget == 0) {
      return 0;
    }
    return (_differenceValue / widget.customerBudget) * 100;
  }

  Future<void> _submitBid() async {
    if (widget.readOnly) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) throw 'Please sign in first.';
    final quote = _quotedPrice;
    final proposal = _proposalController.text.trim();
    if (quote <= 0) throw 'Please enter a valid quoted price.';
    if (proposal.isEmpty) throw 'Proposal description is required.';

    String vendorName = '';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('fabricators')
          .doc(uid)
          .get();
      final data = snap.data() ?? const <String, dynamic>{};
      vendorName =
          (data['fullName'] ?? data['name'] ?? data['displayName'] ?? '')
              .toString();
    } catch (_) {}

    await FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(widget.projectId)
        .collection('responses')
        .add({
          'vendorId': uid,
          'vendorName': vendorName,
          'quotationAmount': quote,
          'customerBudget': widget.customerBudget,
          'differenceValue': _differenceValue,
          'differencePercent': _differencePercent,
          'proposalText': proposal,
          'status': 'Submitted',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'source': 'fabricator_app',
        });

    final budgetLabel = widget.customerBudget > 0
        ? 'PKR ${_formatPkr(widget.customerBudget)}'
        : 'PKR —';
    FabricatorSubmittedBidsStore.instance.recordBidNowSubmission(
      bidListingId: widget.projectId,
      pendingProjectCard: FabricatorProjectCardData(
        designId: widget.projectId,
        title: _summaryTitle,
        status: 'Pending',
        location: _summaryCustomer,
        customerName: _summaryCustomer == '—' ? null : _summaryCustomer,
        windowsText: _summaryWindows,
        sizeText: _summarySize,
        tags: const <String>[],
        budgetText: budgetLabel,
        estimatesText: 'Awaiting customer response',
        dateText: 'Just now',
        postedAgoText: 'Just now',
        customerBudgetPkr: widget.customerBudget,
      ),
    );
  }

  String _formatPkr(int value) {
    final raw = value.abs().toString();
    final chars = raw.split('').reversed.toList();
    final chunks = <String>[];
    for (int i = 0; i < chars.length; i += 3) {
      final end = (i + 3 < chars.length) ? i + 3 : chars.length;
      chunks.add(chars.sublist(i, end).join(''));
    }
    final joined = chunks
        .map((e) => e.split('').reversed.join())
        .toList()
        .reversed
        .join(',');
    final sign = value < 0 ? '-' : '';
    return '$sign$joined';
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return Column(
          children: [
            _buildHeader(context, data),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  data.sx(14),
                  data.sy(24),
                  data.sx(14),
                  data.sy(24),
                ),
                child: Column(
                  children: [
                    _buildEstimateSummaryCard(data),
                    SizedBox(height: data.sy(24)),
                    _buildQuotationCard(data),
                    SizedBox(height: data.sy(24)),
                    _buildCompleteSpecsCard(data),
                    if (!widget.readOnly) ...[
                      SizedBox(height: data.sy(24)),
                      _buildSubmitButton(data),
                      SizedBox(height: data.sy(14)),
                      _buildNoteCard(data),
                    ] else ...[
                      SizedBox(height: data.sy(24)),
                      _buildSubmittedReadOnlyFooter(data),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    return Container(
      height: data.sy(81).clamp(79.0, 84.0),
      padding: EdgeInsets.fromLTRB(
        data.sx(24),
        data.sy(16),
        data.sx(24),
        data.sy(1),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: SizedBox(
              width: data.sr(24),
              height: data.sr(32),
              child: Icon(
                Icons.arrow_back_rounded,
                size: data.sr(16),
                color: const Color(0xFF0A0A0A),
              ),
            ),
          ),
          SizedBox(width: data.sx(8)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.readOnly ? 'Your proposal' : 'Submit Bid',
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(18).clamp(17.0, 18.0),
                    fontWeight: FontWeight.w400,
                    height: 28 / 18,
                  ),
                ),
                Text(
                  widget.readOnly ? 'Submitted · read-only' : 'QT-comp-1-#007',
                  style: TextStyle(
                    color: const Color(0xFF6A7282),
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w400,
                    height: 20 / 14,
                  ),
                ),
              ],
            ),
          ),
          if (!widget.readOnly)
            Container(
              width: data.sr(38),
              height: data.sr(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(data.sr(8)),
                border: Border.all(color: const Color(0x1A000000)),
              ),
              child: Icon(
                Icons.file_download_outlined,
                size: data.sr(16),
                color: const Color(0xFF4A5565),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEstimateSummaryCard(ResponsivePageData data) {
    final budgetLine = widget.customerBudget > 0
        ? 'PKR ${_formatPkr(widget.customerBudget)}'
        : '—';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(24),
        vertical: data.sy(24),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0x337A8391), width: 1.1),
      ),
      child: !_summaryLoaded
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: data.sy(24)),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimate Summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(18).clamp(17.0, 18.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: data.sy(26)),
                _summaryPair(
                  data,
                  label: 'Project',
                  value: _summaryTitle.replaceAll('\n', ' '),
                  fullWidth: true,
                ),
                SizedBox(height: data.sy(12)),
                Row(
                  children: [
                    Expanded(
                      child: _summaryPair(
                        data,
                        label: 'Customer',
                        value: _summaryCustomer,
                        fullWidth: true,
                      ),
                    ),
                    SizedBox(width: data.sx(8)),
                    Expanded(
                      child: _summaryPair(
                        data,
                        label: 'Size',
                        value: _summarySize,
                        fullWidth: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(12)),
                _summaryPair(
                  data,
                  label: 'Quantity',
                  value: _summaryQty,
                  fullWidth: true,
                ),
                SizedBox(height: data.sy(10)),
                const Divider(
                  color: Color(0x99FFFFFF),
                  height: 1,
                  thickness: 0.8,
                ),
                SizedBox(height: data.sy(10)),
                Text(
                  'Customer\'s Budget',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Text(
                  budgetLine,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(24).clamp(23.0, 24.0),
                    fontWeight: FontWeight.w600,
                    height: 32 / 24,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _summaryPair(
    ResponsivePageData data, {
    required String label,
    required String value,
    bool fullWidth = false,
  }) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w400,
              height: 20 / 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: const Color(0xFFCFCFCF),
              fontSize: data.sp(16).clamp(15.0, 16.0),
              fontWeight: FontWeight.w500,
              height: 24 / 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotationCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(24),
        vertical: data.sy(24),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0x1A000000), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              widget.readOnly ? 'Submitted quotation' : 'Your Quotation',
              style: TextStyle(
                color: const Color(0xFF4A5565),
                fontSize: data.sp(18).clamp(17.0, 18.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(height: data.sy(16)),
          Text(
            widget.readOnly
                ? 'Your quoted price (PKR)'
                : 'Your Quoted Price (PKR) *',
            style: TextStyle(
              color: const Color(0xFF0A0A0A),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Container(
            height: data.sy(48).clamp(46.0, 50.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F3F5),
              borderRadius: BorderRadius.circular(data.sr(8)),
            ),
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
            child: TextField(
              controller: _quoteController,
              readOnly: widget.readOnly,
              showCursor: !widget.readOnly,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                color: const Color(0xFF717182),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
          SizedBox(height: data.sy(12)),
          _buildDifferenceSummaryBox(data),
          SizedBox(height: data.sy(16)),
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: data.sr(16),
                color: const Color(0xFF4A5565),
              ),
              SizedBox(width: data.sx(8)),
              Text(
                widget.readOnly
                    ? 'Proposal description'
                    : 'Proposal Description *',
                style: TextStyle(
                  color: const Color(0xFF0A0A0A),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(8)),
          Container(
            height: data.sy(114).clamp(108.0, 118.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F3F5),
              borderRadius: BorderRadius.circular(data.sr(8)),
            ),
            padding: EdgeInsets.fromLTRB(
              data.sx(12),
              data.sy(8),
              data.sx(12),
              data.sy(8),
            ),
            child: TextField(
              controller: _proposalController,
              readOnly: widget.readOnly,
              showCursor: !widget.readOnly,
              maxLines: null,
              expands: true,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                color: const Color(0xFF364153),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.readOnly
                    ? null
                    : 'Describe your approach, materials to be used, quality assurance, '
                          'warranty details, and any other relevant information...',
                hintStyle: TextStyle(
                  color: const Color(0xFF9898A2),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          if (!widget.readOnly) ...[
            SizedBox(height: data.sy(8)),
            Text(
              '${_proposalController.text.characters.length} characters (Min 50 recommended)',
              style: TextStyle(
                color: const Color(0xFF6A7282),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDifferenceSummaryBox(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(12)),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(data.sr(10)),
      ),
      child: Column(
        children: [
          _comparisonRow(
            data,
            'Customer Budget:',
            'PKR ${_formatPkr(widget.customerBudget)}',
          ),
          SizedBox(height: data.sy(4)),
          _comparisonRow(
            data,
            'Your Quote:',
            'PKR ${_formatPkr(_quotedPrice)}',
          ),
          SizedBox(height: data.sy(8)),
          const Divider(color: Color(0x1A000000), height: 1, thickness: 0.8),
          SizedBox(height: data.sy(8)),
          Row(
            children: [
              Text(
                'Difference:',
                style: TextStyle(
                  color: const Color(0xFF4A5565),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_formatPkr(_differenceValue)} PKR',
                    style: TextStyle(
                      color: const Color(0xFF00A63E),
                      fontSize: data.sp(16).clamp(15.0, 16.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '(${_differencePercent.toStringAsFixed(1)}%)',
                    style: TextStyle(
                      color: const Color(0xFF00A63E),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _comparisonRow(ResponsivePageData data, String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF4A5565),
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: const Color(0xFF0A0A0A),
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCompleteSpecsCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(24),
        vertical: data.sy(24),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0x1A000000), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.settings_input_component_outlined,
                size: data.sr(16),
                color: const Color(0xFF4A5565),
              ),
              SizedBox(width: data.sx(8)),
              Text(
                'Complete Specifications',
                style: TextStyle(
                  color: const Color(0xFF4A5565),
                  fontSize: data.sp(18).clamp(17.0, 18.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          Text(
            'Basic Specifications',
            style: TextStyle(
              color: const Color(0xFF101828),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Row(
            children: [
              Expanded(child: _specPair(data, 'Frame Color:', _specFrame)),
              Expanded(child: _specPair(data, 'Openable Type:', _specOpenable)),
            ],
          ),
          SizedBox(height: data.sy(12)),
          const Divider(color: Color(0x1A000000), height: 1, thickness: 0.8),
          SizedBox(height: data.sy(12)),
          Text(
            'Materials & Safety',
            style: TextStyle(
              color: const Color(0xFF101828),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(8)),
          _specPair(data, 'Glazing / material:', _specGlazing),
        ],
      ),
    );
  }

  Widget _specPair(ResponsivePageData data, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF4A5565),
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: const Color(0xFF0A0A0A),
            fontSize: data.sp(16).clamp(15.0, 16.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(ResponsivePageData data) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(48).clamp(46.0, 50.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(data.sr(12)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(data.sr(12)),
            onTap: () async {
              try {
                await _submitBid();
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Bid submitted.')));
                Navigator.of(context).pop();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.send_outlined,
                  size: data.sr(16),
                  color: Colors.white,
                ),
                SizedBox(width: data.sx(10)),
                Text(
                  'Submit Bid to Customer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoteCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(24)),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFBEDBFF), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Note:',
            style: TextStyle(
              color: const Color(0xFF193CB8),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            'Once submitted, the customer will receive your bid and can contact '
            'you directly. Make sure your quotation is competitive and your '
            'description is detailed.',
            style: TextStyle(
              color: const Color(0xFF193CB8),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w400,
              height: 20 / 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmittedReadOnlyFooter(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(20)),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFF86EFAC), width: 0.7),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: data.sr(20),
            color: const Color(0xFF166534),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Text(
              'This is the proposal you submitted. It cannot be edited here. '
              'Use chat with the customer if you need to discuss changes.',
              style: TextStyle(
                color: const Color(0xFF166534),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
                height: 20 / 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:app/core/di/injector.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_submit_bid_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/shared/widgets/pending_sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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
  String _summarySize = '';
  String _summaryQty = '';
  String _specFrame = '—';
  String _specHinged = '—';
  String _specGlazing = '—';

  @override
  void initState() {
    super.initState();
    if (!widget.readOnly) {
      _quoteController.text = '3';
    }
    _summaryTitle = widget.projectTitle;
  }

  void _applyContext(FabricatorBidProjectContext context, bool readOnly) {
    final response = context.existingResponse;
    if (response != null) {
      if (response.quotationAmount > 0 &&
          _quoteController.text.trim() != '${response.quotationAmount}') {
        _quoteController.text = '${response.quotationAmount}';
      }
      if (_proposalController.text != response.proposalText) {
        _proposalController.text = response.proposalText;
      }
    }
    if (!readOnly && response == null && _quoteController.text.trim().isEmpty) {
      _quoteController.text = '3';
    }
    setState(() {
      _summaryLoaded = true;
      _summaryTitle = context.projectTitle;
      _summaryCustomer = context.customerName;
      _summarySize = context.sizeText;
      _summaryQty = context.quantityText;
      _specFrame = context.frameSpec;
      _specHinged = context.openableSpec;
      _specGlazing = context.materialSpec;
    });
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
    return BlocProvider(
      create: (_) =>
          getIt<FabricatorSubmitBidCubit>()
            ..load(projectId: widget.projectId, readOnly: widget.readOnly),
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: AppColors.textFor(context),
        builder: (context, data) {
          return BlocConsumer<
            FabricatorSubmitBidCubit,
            FabricatorSubmitBidState
          >(
            listener: (context, state) {
              final loadedContext = state.context;
              if (loadedContext != null) {
                _applyContext(loadedContext, state.readOnly);
              } else if (!_summaryLoaded) {
                setState(() => _summaryLoaded = true);
              }
              final success = state.successMessage;
              if (success != null && success.isNotEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(success)));
              }
              final error = state.error;
              if (error != null && error.isNotEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(error)));
              }
            },
            builder: (context, state) {
              final readOnly = state.readOnly;
              return Column(
                children: [
                  _buildHeader(context, data, readOnly: readOnly),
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
                          if (!readOnly)
                            const PendingSyncBanner(
                              operationType: 'bid_submission',
                            ),
                          _buildEstimateSummaryCard(data, state),
                          SizedBox(height: data.sy(24)),
                          _buildQuotationCard(
                            data,
                            state: state,
                            readOnly: readOnly,
                          ),
                          SizedBox(height: data.sy(24)),
                          _buildCompleteSpecsCard(data),
                          if (!readOnly) ...[
                            SizedBox(height: data.sy(24)),
                            _buildSubmitButton(
                              context,
                              data,
                              customerBudget:
                                  state.context?.customerBudgetPkr ??
                                  widget.customerBudget,
                              submitting: state.submitting,
                            ),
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
        },
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data, {
    required bool readOnly,
  }) {
    return Container(
      height: data.sy(81).clamp(79.0, 84.0),
      padding: EdgeInsets.fromLTRB(
        data.sx(24),
        data.sy(16),
        data.sx(24),
        data.sy(1),
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        border: Border(bottom: BorderSide(color: AppColors.borderFor(context))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.pop(),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: SizedBox(
              width: data.sr(24),
              height: data.sr(32),
              child: Icon(
                Icons.arrow_back_rounded,
                size: data.sr(16),
                color: AppColors.textFor(context),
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
                  readOnly ? 'Your proposal' : 'Submit Bid',
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(18).clamp(17.0, 18.0),
                    fontWeight: FontWeight.w400,
                    height: 28 / 18,
                  ),
                ),
                Text(
                  readOnly ? 'Submitted · read-only' : 'QT-comp-1-#007',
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
          if (!readOnly)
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

  Widget _buildEstimateSummaryCard(
    ResponsivePageData data,
    FabricatorSubmitBidState state,
  ) {
    final budgetPkr = state.context?.customerBudgetPkr ?? widget.customerBudget;
    final budgetLine = budgetPkr > 0 ? 'PKR ${_formatPkr(budgetPkr)}' : '—';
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

  Widget _buildQuotationCard(
    ResponsivePageData data, {
    required FabricatorSubmitBidState state,
    required bool readOnly,
  }) {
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
              readOnly ? 'Submitted quotation' : 'Your Quotation',
              style: TextStyle(
                color: const Color(0xFF4A5565),
                fontSize: data.sp(18).clamp(17.0, 18.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(height: data.sy(16)),
          Text(
            readOnly ? 'Your quoted price (PKR)' : 'Your Quoted Price (PKR) *',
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
              readOnly: readOnly,
              showCursor: !readOnly,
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
          _buildDifferenceSummaryBox(data, state),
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
              readOnly: readOnly,
              showCursor: !readOnly,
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
                hintText: readOnly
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
          if (!readOnly) ...[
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

  Widget _buildDifferenceSummaryBox(
    ResponsivePageData data,
    FabricatorSubmitBidState state,
  ) {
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
            'PKR ${_formatPkr(state.context?.customerBudgetPkr ?? widget.customerBudget)}',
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
              Expanded(child: _specPair(data, 'Hinged Type:', _specHinged)),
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

  Widget _buildSubmitButton(
    BuildContext context,
    ResponsivePageData data, {
    required int customerBudget,
    required bool submitting,
  }) {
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
            onTap: submitting
                ? null
                : () async {
                    await context.read<FabricatorSubmitBidCubit>().submit(
                      projectId: widget.projectId,
                      customerBudget: customerBudget,
                      quotationAmount: _quotedPrice,
                      proposalText: _proposalController.text.trim(),
                    );
                  },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (submitting) ...[
                  SizedBox(
                    width: data.sr(16),
                    height: data.sr(16),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: data.sx(10)),
                ] else ...[
                  Icon(
                    Icons.send_outlined,
                    size: data.sr(16),
                    color: Colors.white,
                  ),
                  SizedBox(width: data.sx(10)),
                ],
                Text(
                  submitting ? 'Submitting...' : 'Submit Bid to Customer',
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

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/features/fabricator_verification/domain/entities/fabricator_verification_record.dart';
import 'package:office_suite/features/fabricator_verification/fabricator_verification_feature.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_detail_cubit.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_detail_state.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_list_cubit.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_list_state.dart';
import 'package:office_suite/models/vendor_model.dart';
import 'package:office_suite/services/vendors_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kFabColor = Color(0xFF0F766E);

class VendorsScreen extends StatefulWidget {
  const VendorsScreen({super.key});

  @override
  State<VendorsScreen> createState() => _VendorsScreenState();
}

class _VendorsScreenState extends State<VendorsScreen> {
  final _service = VendorsService();
  String _search = '';
  String _filter = 'All';

  String get _traceId => OfficeSuiteLogger.ensureTraceId('vendors');

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FabricatorVerificationFeature.createListCubit(),
      child: BlocListener<FabricatorVerificationListCubit, FabricatorVerificationListState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _VendorsHeader(
                search: _search,
                filter: _filter,
                onSearchChanged: (value) => setState(() => _search = value),
                onFilterChanged: (value) => setState(() => _filter = value),
                onAddFabricator: () => _showCreateDialog(context),
              ),
              const Divider(height: 1),
              Expanded(
                child:
                    BlocBuilder<
                      FabricatorVerificationListCubit,
                      FabricatorVerificationListState
                    >(
                      builder: (context, state) {
                        if (state.isLoading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final items = _applyFilters(state.items);
                        if (items.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.precision_manufacturing_outlined,
                                  size: 56,
                                  color: AppColors.textHint.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No fabricators found',
                                  style: AppText.body.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Verified and pending verification records will appear here.',
                                  style: AppText.bodySmall,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: EdgeInsets.all(adaptivePagePadding(context)),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final record = items[index];
                            final isBusy = state.actionUid == record.uid;
                            return _FabricatorCard(
                              record: record,
                              isBusy: isBusy,
                              onView: () => _showProfile(context, record),
                              onApprove: record.isPending
                                  ? () async {
                                      await context
                                          .read<
                                            FabricatorVerificationListCubit
                                          >()
                                          .approve(
                                            record.uid,
                                            FabricatorVerificationFeature.currentReviewerContext(),
                                          );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Fabricator approved successfully.',
                                            ),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              onReject: record.isPending
                                  ? () async {
                                      await context
                                          .read<
                                            FabricatorVerificationListCubit
                                          >()
                                          .reject(
                                            record.uid,
                                            FabricatorVerificationFeature.currentReviewerContext(),
                                          );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Fabricator marked as rejected.',
                                            ),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              onDelete: () =>
                                  _confirmDeleteFabricator(context, record),
                            );
                          },
                        );
                      },
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<FabricatorVerificationRecord> _applyFilters(
    List<FabricatorVerificationRecord> items,
  ) {
    var filtered = items;
    if (_filter != 'All') {
      final normalized = _filter.toLowerCase();
      filtered = filtered
          .where((item) => item.verificationStatus == normalized)
          .toList();
    }
    if (_search.trim().isEmpty) {
      return filtered;
    }
    final q = _search.trim().toLowerCase();
    return filtered.where((item) {
      return item.businessName.toLowerCase().contains(q) ||
          item.ownerName.toLowerCase().contains(q) ||
          item.phone.toLowerCase().contains(q) ||
          item.workCategoryCode.toLowerCase().contains(q) ||
          item.displayWorkCategory.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    OfficeSuiteLogger.uiAction(
      'open_fabricator_create_dialog',
      feature: 'vendors',
      route: '/vendors',
      fields: <String, Object?>{
        'owner': '_VendorsScreenState',
        'traceId': _traceId,
      },
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FabricatorFormDialog(service: _service),
    );
  }

  void _showProfile(BuildContext context, FabricatorVerificationRecord record) {
    OfficeSuiteLogger.uiAction(
      'open_fabricator_profile',
      feature: 'vendors',
      route: '/vendors',
      uid: record.uid,
      fields: <String, Object?>{
        'owner': '_VendorsScreenState',
        'verificationStatus': record.verificationStatus,
        'hasLicenseDocument': record.licenseUrl.isNotEmpty,
        'legalDocumentCount': record.legalDocumentUrls.length,
        'traceId': _traceId,
      },
    );
    showDialog<void>(
      context: context,
      builder: (_) => _FabricatorProfileDialog(
        initialRecord: record,
        initialFabricator: _compatFabricator(record),
        service: _service,
      ),
    );
  }

  Future<void> _confirmDeleteFabricator(
    BuildContext context,
    FabricatorVerificationRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete fabricator?'),
        content: Text(
          'This will remove ${record.businessName} from the Fabricators directory and verification queue. The Firebase sign-in account will remain available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await context
        .read<FabricatorVerificationListCubit>()
        .delete(record.uid);
    if (!context.mounted || !deleted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fabricator deleted successfully.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  FabricatorModel _compatFabricator(FabricatorVerificationRecord record) {
    final now = DateTime.now();
    return FabricatorModel(
      id: record.uid,
      businessName: record.businessName,
      ownerName: record.ownerName.isEmpty ? null : record.ownerName,
      phone: record.phone.isEmpty ? null : record.phone,
      businessAddress: record.businessAddress.isEmpty
          ? null
          : record.businessAddress,
      legalDocumentUrls: record.legalDocumentUrls,
      kycStatus: record.kycStatus,
      verifiedAt: record.reviewedAt,
      createdAt: record.submittedAt ?? now,
      updatedAt: record.reviewedAt ?? record.submittedAt ?? now,
    );
  }
}

class _VendorsHeader extends StatelessWidget {
  const _VendorsHeader({
    required this.search,
    required this.filter,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onAddFabricator,
  });

  final String search;
  final String filter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onAddFabricator;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: adaptivePagePadding(context),
        vertical: 16,
      ),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kFabColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.precision_manufacturing_outlined,
                  color: _kFabColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Fabricators', style: AppText.h3),
                    Text(
                      'Verification review, business profile view, and approval status tracking',
                      style: AppText.bodySmall,
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: onAddFabricator,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Fabricator'),
                style: FilledButton.styleFrom(
                  backgroundColor: _kFabColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search fabricators...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: onSearchChanged,
                ),
              ),
              const SizedBox(width: 10),
              _FilterBar(selected: filter, onChanged: onFilterChanged),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  static const _options = ['All', 'Pending', 'Approved', 'Rejected'];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _options
            .map(
              (option) => Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(
                  label: Text(option),
                  selected: selected == option,
                  onSelected: (_) => onChanged(option),
                  selectedColor: _kFabColor,
                  labelStyle: TextStyle(
                    color: selected == option
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: BorderSide(
                    color: selected == option ? _kFabColor : AppColors.border,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _FabricatorCard extends StatelessWidget {
  const _FabricatorCard({
    required this.record,
    required this.isBusy,
    required this.onView,
    this.onApprove,
    this.onReject,
    required this.onDelete,
  });

  final FabricatorVerificationRecord record;
  final bool isBusy;
  final VoidCallback onView;
  final Future<void> Function()? onApprove;
  final Future<void> Function()? onReject;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HoverCard(
        padding: const EdgeInsets.all(16),
        onTap: onView,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _kFabColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.precision_manufacturing_outlined,
                color: _kFabColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          record.businessName,
                          style: AppText.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _StatusChip(
                        label: record.displayVerificationStatus,
                        color: _verificationColor(record.verificationStatus),
                      ),
                    ],
                  ),
                  if (record.ownerName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Owner: ${record.ownerName}',
                        style: AppText.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (record.phone.isNotEmpty)
                        _MiniInfo(
                          icon: Icons.phone_outlined,
                          text: record.phone,
                        ),
                      if (record.workCategoryCode.isNotEmpty)
                        _MiniInfo(
                          icon: Icons.category_outlined,
                          text: record.displayWorkCategory,
                        ),
                      if (record.businessAddress.isNotEmpty)
                        _MiniInfo(
                          icon: Icons.location_on_outlined,
                          text: record.businessAddress,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Account: ${record.displayAccountStatus}',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionBtn(
                  icon: Icons.visibility_outlined,
                  color: _kFabColor,
                  tooltip: 'View verification',
                  onTap: onView,
                ),
                if (record.isPending) ...[
                  const SizedBox(width: 4),
                  _ActionBtn(
                    icon: isBusy
                        ? Icons.hourglass_top_rounded
                        : Icons.check_circle_outline,
                    color: AppColors.success,
                    tooltip: 'Approve fabricator',
                    onTap: isBusy || onApprove == null
                        ? null
                        : () async => onApprove!.call(),
                  ),
                  const SizedBox(width: 4),
                  _ActionBtn(
                    icon: isBusy ? Icons.hourglass_top_rounded : Icons.cancel,
                    color: AppColors.error,
                    tooltip: 'Reject fabricator',
                    onTap: isBusy || onReject == null
                        ? null
                        : () async => onReject!.call(),
                  ),
                ],
                const SizedBox(width: 4),
                _ActionBtn(
                  icon: isBusy
                      ? Icons.hourglass_top_rounded
                      : Icons.delete_outline,
                  color: AppColors.error,
                  tooltip: 'Delete fabricator',
                  onTap: isBusy ? null : () async => onDelete.call(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FabricatorProfileDialog extends StatefulWidget {
  const _FabricatorProfileDialog({
    required this.initialRecord,
    required this.initialFabricator,
    required this.service,
  });

  final FabricatorVerificationRecord initialRecord;
  final FabricatorModel initialFabricator;
  final VendorsService service;

  @override
  State<_FabricatorProfileDialog> createState() =>
      _FabricatorProfileDialogState();
}

class _FabricatorProfileDialogState extends State<_FabricatorProfileDialog>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  late FabricatorModel _fabricator;

  @override
  void initState() {
    super.initState();
    _fabricator = widget.initialFabricator;
    _tabController = TabController(length: 3, vsync: this);
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return BlocProvider(
      create: (_) =>
          FabricatorVerificationFeature.createDetailCubit()
            ..load(widget.initialRecord.uid),
      child: Dialog(
        backgroundColor: const Color(0xFFF5F8F6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        insetPadding: isMobile
            ? const EdgeInsets.all(10)
            : const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900, maxHeight: 780),
          child:
              BlocBuilder<
                FabricatorVerificationDetailCubit,
                FabricatorVerificationDetailState
              >(
                builder: (context, state) {
                  final record = state.record ?? widget.initialRecord;
                  return Column(
                    children: [
                      AnimatedBuilder(
                        animation: _ambientController,
                        builder: (context, _) => Container(
                          padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0C4637), Color(0xFF238066)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(26),
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                right: -35 + (_ambientController.value * 22),
                                top: -78,
                                child: const _FabricatorRing(size: 170),
                              ),
                              Positioned(
                                right: 170 - (_ambientController.value * 18),
                                bottom: -100,
                                child: const _FabricatorRing(size: 140),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: .14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: .18,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons
                                              .precision_manufacturing_outlined,
                                          color: Colors.white,
                                          size: 23,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              record.businessName,
                                              style: AppText.h2.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${record.displayWorkCategory} • ${record.displayAccountStatus} account',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppText.bodySmall.copyWith(
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _StatusChip(
                                        label: record.displayVerificationStatus,
                                        color: Colors.white,
                                        light: true,
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.white70,
                                        ),
                                        onPressed: () => Navigator.pop(context),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 15),
                                  Center(
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        maxWidth: 540,
                                      ),
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: .12,
                                        ),
                                        borderRadius: BorderRadius.circular(15),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: .12,
                                          ),
                                        ),
                                      ),
                                      child: TabBar(
                                        controller: _tabController,
                                        dividerColor: Colors.transparent,
                                        indicatorSize: TabBarIndicatorSize.tab,
                                        indicator: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            11,
                                          ),
                                        ),
                                        labelColor: _kFabColor,
                                        unselectedLabelColor: Colors.white70,
                                        labelStyle: AppText.bodySmall.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                        tabs: const [
                                          Tab(
                                            icon: Icon(
                                              Icons.storefront_outlined,
                                              size: 18,
                                            ),
                                            text: 'Profile',
                                          ),
                                          Tab(
                                            icon: Icon(
                                              Icons.folder_copy_outlined,
                                              size: 18,
                                            ),
                                            text: 'Documents',
                                          ),
                                          Tab(
                                            icon: Icon(
                                              Icons.apartment_outlined,
                                              size: 18,
                                            ),
                                            text: 'Projects',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.isLoading)
                        const LinearProgressIndicator(minHeight: 2),
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _ProfileTab(
                              fabricator: _fabricator,
                              record: record,
                              entrance: _entranceController,
                            ),
                            _DocumentsTab(
                              fabricator: _fabricator,
                              record: record,
                              service: widget.service,
                              onUpdated: (updated) {
                                setState(() => _fabricator = updated);
                              },
                            ),
                            _ProjectsTab(
                              fabricator: _fabricator,
                              service: widget.service,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.fabricator,
    required this.record,
    required this.entrance,
  });

  final FabricatorModel fabricator;
  final FabricatorVerificationRecord record;
  final Animation<double> entrance;

  @override
  Widget build(BuildContext context) {
    final businessDetails = <Widget>[
      _ProfileRow(
        icon: Icons.business_outlined,
        label: 'Business Name',
        value: record.businessName,
      ),
      if (record.ownerName.isNotEmpty)
        _ProfileRow(
          icon: Icons.person_outline,
          label: 'Owner / Company Person',
          value: record.ownerName,
        ),
      if (record.contactPersonName.isNotEmpty)
        _ProfileRow(
          icon: Icons.badge_outlined,
          label: 'Contact Person',
          value: record.contactPersonName,
        ),
      if (record.phone.isNotEmpty)
        _ProfileRow(
          icon: Icons.phone_outlined,
          label: 'Phone',
          value: record.phone,
        ),
      if (record.contactPersonMobileNumber.isNotEmpty &&
          record.contactPersonMobileNumber != record.phone)
        _ProfileRow(
          icon: Icons.call_outlined,
          label: 'Contact Mobile',
          value: record.contactPersonMobileNumber,
        ),
      if (record.businessAddress.isNotEmpty)
        _ProfileRow(
          icon: Icons.location_on_outlined,
          label: 'Business Address',
          value: record.businessAddress,
        ),
      if (record.ntnNumber.isNotEmpty)
        _ProfileRow(
          icon: Icons.confirmation_number_outlined,
          label: 'NTN Number',
          value: record.ntnNumber,
        ),
      if (record.workCategoryCode.isNotEmpty)
        _ProfileRow(
          icon: Icons.category_outlined,
          label: 'Work Category',
          value: '${record.displayWorkCategory} (${record.workCategoryCode})',
        ),
    ];
    final verificationDetails = <Widget>[
      _ProfileRow(
        icon: Icons.verified_user_outlined,
        label: 'Verification Status',
        value: record.displayVerificationStatus,
        valueColor: _verificationColor(record.verificationStatus),
      ),
      _ProfileRow(
        icon: Icons.security_outlined,
        label: 'Account Status',
        value: record.displayAccountStatus,
      ),
      _ProfileRow(
        icon: Icons.rule_folder_outlined,
        label: 'KYC Status',
        value: record.kycStatus,
        valueColor: _verificationColor(record.verificationStatus),
      ),
      if (record.submittedAt != null)
        _ProfileRow(
          icon: Icons.calendar_today_outlined,
          label: 'Submitted',
          value: DateFormat('dd MMM yyyy, hh:mm a').format(record.submittedAt!),
        ),
      if (record.reviewedAt != null)
        _ProfileRow(
          icon: Icons.check_circle_outline,
          label: 'Reviewed',
          value: DateFormat('dd MMM yyyy, hh:mm a').format(record.reviewedAt!),
        ),
      if (record.reviewerName.isNotEmpty)
        _ProfileRow(
          icon: Icons.manage_accounts_outlined,
          label: 'Reviewed By',
          value: record.reviewerName,
        ),
      if (record.source.isNotEmpty)
        _ProfileRow(
          icon: Icons.sync_alt_outlined,
          label: 'Source',
          value: record.source,
        ),
      _ProfileRow(
        icon: Icons.history_toggle_off_outlined,
        label: 'Fabricator Record Created',
        value: DateFormat('dd MMM yyyy').format(fabricator.createdAt),
      ),
    ];

    return FadeTransition(
      opacity: CurvedAnimation(parent: entrance, curve: Curves.easeOut),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 620;
            final tileWidth = twoColumns
                ? (constraints.maxWidth - 44) / 2
                : constraints.maxWidth - 32;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileSection(
                  icon: Icons.storefront_outlined,
                  title: 'Business Profile',
                  subtitle: 'Identity, ownership, and contact information',
                  tileWidth: tileWidth,
                  children: businessDetails,
                ),
                const SizedBox(height: 14),
                _ProfileSection(
                  icon: Icons.verified_user_outlined,
                  title: 'Verification & Compliance',
                  subtitle: 'Account review, KYC, and audit history',
                  tileWidth: tileWidth,
                  children: verificationDetails,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DocumentsTab extends StatefulWidget {
  const _DocumentsTab({
    required this.fabricator,
    required this.record,
    required this.service,
    required this.onUpdated,
  });

  final FabricatorModel fabricator;
  final FabricatorVerificationRecord record;
  final VendorsService service;
  final ValueChanged<FabricatorModel> onUpdated;

  @override
  State<_DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<_DocumentsTab> {
  bool _uploading = false;
  late final List<FabricatorRegistrationDocument> _registrationDocuments;

  @override
  void initState() {
    super.initState();
    _registrationDocuments = [...widget.record.registrationDocuments];
  }

  Future<void> _pickAndUpload() async {
    final traceId = OfficeSuiteLogger.ensureTraceId('vendors');
    OfficeSuiteLogger.uiAction(
      'pick_verification_document',
      feature: 'vendors',
      route: '/vendors',
      uid: widget.fabricator.id,
      fields: <String, Object?>{
        'owner': '_DocumentsTabState',
        'documentGroup': 'legal_documents',
        'traceId': traceId,
      },
    );
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      OfficeSuiteLogger.info('ui_action', <String, Object?>{
        'action': 'pick_verification_document_cancelled',
        'feature': 'vendors',
        'route': '/vendors',
        'uid': widget.fabricator.id,
        'owner': '_DocumentsTabState',
        'documentGroup': 'legal_documents',
        'traceId': traceId,
      });
      return;
    }

    setState(() => _uploading = true);
    try {
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw Exception('Could not read file bytes.');
      }
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw Exception('Registration documents must be 5 MB or smaller.');
      }

      final extension = _fileExtension(file.name);
      final mimeType = _guessMime(file.name);
      final storagePath =
          'fabricators/${widget.fabricator.id}/docs/'
          '${DateTime.now().millisecondsSinceEpoch}_document.$extension';
      OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
        'feature': 'vendors',
        'route': '/vendors',
        'uid': widget.fabricator.id,
        'owner': '_DocumentsTabState',
        'collection': 'vendors',
        'operation': 'append_legal_document',
        'documentGroup': 'legal_documents',
        'existingDocumentCount': widget.fabricator.legalDocumentUrls.length,
        'selectedFileExtension': extension,
        'selectedFileSizeBytes': bytes.length,
        'traceId': traceId,
      });
      await FirebaseStorage.instance
          .ref(storagePath)
          .putData(
            bytes,
            SettableMetadata(
              contentType: mimeType,
              customMetadata: <String, String>{
                'ownerUid': widget.fabricator.id,
                'feature': 'fabricator_verification',
              },
            ),
          );
      final document = FabricatorRegistrationDocument(
        storagePath: storagePath,
        fileName: file.name,
        mimeType: mimeType,
        sizeBytes: bytes.length,
      );
      await FirebaseFirestore.instance
          .collection('fabricators_verification')
          .doc(widget.fabricator.id)
          .set(<String, Object?>{
            'registrationDocuments': FieldValue.arrayUnion([
              <String, Object?>{
                'storagePath': storagePath,
                'fileName': file.name,
                'mimeType': mimeType,
                'sizeBytes': bytes.length,
                'uploadedAt': Timestamp.now(),
                'uploadedBy': 'office_suite',
              },
            ]),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
        'feature': 'vendors',
        'route': '/vendors',
        'uid': widget.fabricator.id,
        'owner': '_DocumentsTabState',
        'collection': 'vendors',
        'operation': 'append_legal_document',
        'documentGroup': 'legal_documents',
        'documentCountAfter': _registrationDocuments.length + 1,
        'selectedFileExtension': extension,
        'selectedFileSizeBytes': bytes.length,
        'traceId': traceId,
      });
      if (mounted) {
        setState(() => _registrationDocuments.add(document));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document uploaded successfully.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error, stackTrace) {
      OfficeSuiteLogger.error(
        'firestore_write_error',
        <String, Object?>{
          'feature': 'vendors',
          'route': '/vendors',
          'uid': widget.fabricator.id,
          'owner': '_DocumentsTabState',
          'collection': 'vendors',
          'operation': 'append_legal_document',
          'documentGroup': 'legal_documents',
          'existingDocumentCount': widget.fabricator.legalDocumentUrls.length,
          'traceId': traceId,
        },
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  String _fileExtension(String fileName) {
    final parts = fileName.split('.');
    if (parts.length < 2) {
      return 'unknown';
    }
    return parts.last.toLowerCase();
  }

  String _guessMime(String fileName) {
    final ext = _fileExtension(fileName);
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      default:
        return 'image/jpeg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final legacyUrls = widget.fabricator.legalDocumentUrls;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Verification documents',
                style: AppText.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _kFabColor,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                icon: _uploading
                    ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined, size: 16),
                label: const Text('Upload'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kFabColor,
                  side: const BorderSide(color: _kFabColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.record.licenseUrl.isNotEmpty)
            _DocCard(
              title: 'Submitted License',
              documentUrl: widget.record.licenseUrl,
              documentPath: widget.record.licensePath,
              fabricatorName: _fabricatorDisplayName(widget.record),
              icon: Icons.verified_outlined,
            )
          else
            _EmptyDocsCard(
              message:
                  'No submitted license file was found on the verification record.',
            ),
          const SizedBox(height: 12),
          if (_registrationDocuments.isEmpty && legacyUrls.isEmpty)
            const _EmptyDocsCard(
              message: 'No additional legal documents uploaded yet.',
            )
          else ...[
            ..._registrationDocuments.map(
              (document) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DocCard(
                  title: document.fileName.isEmpty
                      ? 'Business Document'
                      : document.fileName,
                  documentUrl: '',
                  documentPath: document.storagePath,
                  fabricatorName: _fabricatorDisplayName(widget.record),
                  icon: Icons.description_outlined,
                ),
              ),
            ),
            ...legacyUrls.map(
              (url) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DocCard(
                  title: 'Business Document',
                  documentUrl: url,
                  fabricatorName: _fabricatorDisplayName(widget.record),
                  icon: Icons.description_outlined,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _fabricatorDisplayName(FabricatorVerificationRecord record) {
  final businessName = record.businessName.trim();
  if (businessName.isNotEmpty) {
    return businessName;
  }

  final ownerName = record.ownerName.trim();
  if (ownerName.isNotEmpty) {
    return ownerName;
  }

  return 'Fabricator document';
}

class _ProjectsTab extends StatefulWidget {
  const _ProjectsTab({required this.fabricator, required this.service});

  final FabricatorModel fabricator;
  final VendorsService service;

  @override
  State<_ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends State<_ProjectsTab> {
  int? _lastLoggedCount;
  String? _lastLoggedState;

  @override
  void initState() {
    super.initState();
    OfficeSuiteLogger.info('firestore_stream_subscribe', <String, Object?>{
      'feature': 'vendors',
      'route': '/vendors',
      'uid': widget.fabricator.id,
      'owner': '_ProjectsTabState',
      'collection': 'bid_projects',
      'query': 'fabricator_projects_stream',
      'traceId': OfficeSuiteLogger.ensureTraceId('vendors'),
    });
  }

  void _logStreamEvent(String state, int count) {
    if (_lastLoggedState == state && _lastLoggedCount == count) {
      return;
    }
    _lastLoggedState = state;
    _lastLoggedCount = count;
    OfficeSuiteLogger.info('firestore_stream_event', <String, Object?>{
      'feature': 'vendors',
      'route': '/vendors',
      'uid': widget.fabricator.id,
      'owner': '_ProjectsTabState',
      'collection': 'bid_projects',
      'query': 'fabricator_projects_stream',
      'streamState': state,
      'resultCount': count,
      'traceId': OfficeSuiteLogger.ensureTraceId('vendors'),
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: widget.service.getProjectsStream(widget.fabricator.id),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          OfficeSuiteLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'vendors',
            'route': '/vendors',
            'uid': widget.fabricator.id,
            'owner': '_ProjectsTabState',
            'collection': 'bid_projects',
            'query': 'fabricator_projects_stream',
            'streamState': 'error',
            'traceId': OfficeSuiteLogger.ensureTraceId('vendors'),
          }, error: snapshot.error);
        }
        if (docs.isEmpty) {
          _logStreamEvent('empty', 0);
          return const Center(
            child: _EmptyDocsCard(
              message: 'No projects linked to this fabricator yet.',
            ),
          );
        }
        _logStreamEvent('success', docs.length);
        final projects = docs
            .map(FabricatorProjectModel.fromFirestore)
            .toList();
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: projects.length,
          itemBuilder: (context, index) {
            final project = projects[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: HoverCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            project.projectTitle,
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _StatusChip(
                          label: project.status,
                          color: _projectColor(project.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (project.clientName != null &&
                        project.clientName!.trim().isNotEmpty)
                      Text(
                        'Client: ${project.clientName!}',
                        style: AppText.bodySmall,
                      ),
                    Text(
                      'Amount: PKR ${project.amount.toStringAsFixed(0)}',
                      style: AppText.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FabricatorFormDialog extends StatefulWidget {
  const _FabricatorFormDialog({required this.service});

  final VendorsService service;

  @override
  State<_FabricatorFormDialog> createState() => _FabricatorFormDialogState();
}

class _FabricatorFormDialogState extends State<_FabricatorFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _bizName = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _bizName.dispose();
    _owner.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('vendors');
    setState(() => _saving = true);
    try {
      OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
        'feature': 'vendors',
        'route': '/vendors',
        'owner': '_FabricatorFormDialogState',
        'collection': 'vendors',
        'operation': 'create_vendor',
        'hasOwnerName': _owner.text.trim().isNotEmpty,
        'hasPhone': _phone.text.trim().isNotEmpty,
        'hasBusinessAddress': _address.text.trim().isNotEmpty,
        'businessNameLength': _bizName.text.trim().length,
        'traceId': traceId,
      });
      await widget.service.createVendor(
        FabricatorModel(
          id: '',
          businessName: _bizName.text.trim(),
          ownerName: _owner.text.trim().isEmpty ? null : _owner.text.trim(),
          phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          businessAddress: _address.text.trim().isEmpty
              ? null
              : _address.text.trim(),
          kycStatus: FabricatorKycStatus.pending,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
        'feature': 'vendors',
        'route': '/vendors',
        'owner': '_FabricatorFormDialogState',
        'collection': 'vendors',
        'operation': 'create_vendor',
        'hasOwnerName': _owner.text.trim().isNotEmpty,
        'hasPhone': _phone.text.trim().isNotEmpty,
        'hasBusinessAddress': _address.text.trim().isNotEmpty,
        'businessNameLength': _bizName.text.trim().length,
        'traceId': traceId,
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fabricator profile created.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error, stackTrace) {
      OfficeSuiteLogger.error(
        'firestore_write_error',
        <String, Object?>{
          'feature': 'vendors',
          'route': '/vendors',
          'owner': '_FabricatorFormDialogState',
          'collection': 'vendors',
          'operation': 'create_vendor',
          'hasOwnerName': _owner.text.trim().isNotEmpty,
          'hasPhone': _phone.text.trim().isNotEmpty,
          'hasBusinessAddress': _address.text.trim().isNotEmpty,
          'businessNameLength': _bizName.text.trim().length,
          'traceId': traceId,
        },
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Register Fabricator', style: AppText.h3),
                const SizedBox(height: 16),
                _EditField(
                  label: 'Business Name *',
                  ctrl: _bizName,
                  icon: Icons.business_outlined,
                  required: true,
                ),
                const SizedBox(height: 12),
                _EditField(
                  label: 'Owner / Contact Person',
                  ctrl: _owner,
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 12),
                _EditField(
                  label: 'Phone',
                  ctrl: _phone,
                  icon: Icons.phone_outlined,
                  keyboard: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _EditField(
                  label: 'Business Address',
                  ctrl: _address,
                  icon: Icons.location_on_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _kFabColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create Profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.ctrl,
    required this.icon,
    this.keyboard,
    this.maxLines = 1,
    this.required = false,
  });

  final String label;
  final TextEditingController ctrl;
  final IconData icon;
  final TextInputType? keyboard;
  final int maxLines;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.bodySmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboard,
          maxLines: maxLines,
          validator: required
              ? (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null
              : null,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

class _DocCard extends StatefulWidget {
  const _DocCard({
    required this.title,
    required this.documentUrl,
    required this.fabricatorName,
    required this.icon,
    this.documentPath = '',
  });

  final String title;
  final String documentUrl;
  final String documentPath;
  final String fabricatorName;
  final IconData icon;

  @override
  State<_DocCard> createState() => _DocCardState();
}

class _DocCardState extends State<_DocCard> {
  bool _expanded = false;
  Future<Uint8List?>? _authenticatedBytes;

  @override
  void initState() {
    super.initState();
    if (widget.documentPath.isNotEmpty && _canPreviewInline) {
      _authenticatedBytes = FirebaseStorage.instance
          .ref(widget.documentPath)
          .getData(5 * 1024 * 1024);
    }
  }

  String get _documentKind => widget.title.toLowerCase().contains('license')
      ? 'license'
      : 'legal_document';

  Map<String, Object?> get _documentLogFields => <String, Object?>{
    'owner': '_DocCardState',
    'documentKind': _documentKind,
    'documentHasPath': widget.documentPath.isNotEmpty,
    'documentPreviewType': _canPreviewInline ? 'image' : 'file',
    'traceId': OfficeSuiteLogger.ensureTraceId('vendors'),
  };

  void _showPreviewDialog(BuildContext context) {
    OfficeSuiteLogger.uiAction(
      'open_document_preview_dialog',
      feature: 'vendors',
      route: '/vendors',
      fields: _documentLogFields,
    );
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900, maxHeight: 700),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _documentDisplayName,
                              style: AppText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _buildImagePreview(
                        fit: BoxFit.contain,
                        failureMessage: 'preview_dialog_image_load_failed',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String get _documentDisplayName {
    final resolved = _extractDocumentFileName(
      widget.documentPath.isNotEmpty ? widget.documentPath : widget.documentUrl,
    );
    if (resolved.isNotEmpty) {
      return resolved;
    }

    return widget.fabricatorName;
  }

  bool get _canPreviewInline => _isImageDocument(
    widget.documentPath.isNotEmpty ? widget.documentPath : widget.documentUrl,
  );

  Widget _buildImagePreview({
    required BoxFit fit,
    required String failureMessage,
  }) {
    Widget failure(Object? error, StackTrace? stackTrace) {
      OfficeSuiteLogger.error(
        'debug_log',
        <String, Object?>{
          'scope': 'vendors',
          'feature': 'vendors',
          'route': '/vendors',
          ..._documentLogFields,
          'message': failureMessage,
        },
        error: error,
        stackTrace: stackTrace,
      );
      return const _DocPreviewUnavailable(
        title: 'Preview unavailable',
        message: 'This image could not be loaded right now.',
      );
    }

    final bytesFuture = _authenticatedBytes;
    if (bytesFuture != null) {
      return FutureBuilder<Uint8List?>(
        future: bytesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return failure(snapshot.error, snapshot.stackTrace);
          }
          final bytes = snapshot.data;
          if (bytes != null && bytes.isNotEmpty) {
            return Image.memory(bytes, fit: fit);
          }
          return const Center(child: CircularProgressIndicator());
        },
      );
    }
    return Image.network(
      widget.documentUrl,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => failure(error, stackTrace),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _expanded
              ? _kFabColor.withValues(alpha: 0.22)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              final nextExpanded = !_expanded;
              OfficeSuiteLogger.uiAction(
                nextExpanded
                    ? 'expand_verification_document'
                    : 'collapse_verification_document',
                feature: 'vendors',
                route: '/vendors',
                fields: _documentLogFields,
              );
              setState(() => _expanded = nextExpanded);
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _kFabColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(widget.icon, color: _kFabColor, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: AppText.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _documentDisplayName,
                          style: AppText.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.fabricatorName,
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _kFabColor,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(12),
                child: _canPreviewInline
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: GestureDetector(
                              onTap: () => _showPreviewDialog(context),
                              child: AspectRatio(
                                aspectRatio: 16 / 10,
                                child: _buildImagePreview(
                                  fit: BoxFit.cover,
                                  failureMessage:
                                      'inline_document_preview_load_failed',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Tap the preview to open a larger view.',
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : const _DocPreviewUnavailable(
                        title: 'Preview unavailable',
                        message:
                            'This document is not an image, so no inline preview is shown.',
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocPreviewUnavailable extends StatelessWidget {
  const _DocPreviewUnavailable({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 180),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.textHint,
                size: 30,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _extractDocumentFileName(String source) {
  final trimmed = source.trim();
  if (trimmed.isEmpty) {
    return '';
  }

  final uri = Uri.tryParse(trimmed);
  var candidate = trimmed;

  if (uri != null && uri.pathSegments.isNotEmpty) {
    candidate = Uri.decodeComponent(uri.pathSegments.last);
  }

  candidate = candidate.split('?').first;
  if (candidate.contains('/')) {
    candidate = candidate.split('/').last;
  }

  return Uri.decodeComponent(candidate).trim();
}

bool _isImageDocument(String source) {
  final fileName = _extractDocumentFileName(source).toLowerCase();
  return fileName.endsWith('.png') ||
      fileName.endsWith('.jpg') ||
      fileName.endsWith('.jpeg') ||
      fileName.endsWith('.webp') ||
      fileName.endsWith('.gif');
}

class _EmptyDocsCard extends StatelessWidget {
  const _EmptyDocsCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.folder_open_outlined,
            size: 40,
            color: AppColors.textHint.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 8),
          Text(message, style: AppText.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.color,
    this.light = false,
  });

  final String label;
  final Color color;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: light
            ? Colors.white.withValues(alpha: 0.2)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: light ? Colors.white : color,
        ),
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: AppText.bodySmall, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _FabricatorRing extends StatelessWidget {
  const _FabricatorRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: .09),
            width: 2,
          ),
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.tileWidth,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final double tileWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _kFabColor.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: _kFabColor, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppText.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: children
                .map((child) => SizedBox(width: tileWidth, child: child))
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _kFabColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: _kFabColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value.isEmpty ? 'Not provided' : value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _verificationColor(String status) {
  switch (status) {
    case 'approved':
      return AppColors.success;
    case 'rejected':
      return AppColors.error;
    default:
      return AppColors.warning;
  }
}

Color _projectColor(String status) {
  final normalized = status.trim().toLowerCase();
  if (normalized == 'completed') return AppColors.success;
  if (normalized == 'active') return AppColors.info;
  if (normalized == 'rejected') return AppColors.error;
  return AppColors.warning;
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:office_suite/features/fabricator_verification/domain/entities/fabricator_verification_record.dart';
import 'package:office_suite/features/fabricator_verification/fabricator_verification_feature.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_list_cubit.dart';
import 'package:office_suite/features/fabricator_verification/presentation/cubit/fabricator_verification_list_state.dart';
import 'package:office_suite/modules/vendors/screens/vendors_screen.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/services/vendors_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/models/vendor_model.dart';
import 'package:office_suite/models/vetting_request_model.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

class QCDashboard extends StatelessWidget {
  const QCDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Quality Control (QC)',
      icon: Icons.verified_user,
      subtitle: 'Fabricator KYC & Vetting Pipeline',
      role: 'QC',
      capabilities: const [
        'Create and manage Fabricator profiles.',
        'Review and approve Fabricator KYC documents.',
        'Oversee the house inspection logging pipeline.',
        'Trigger and assign Vetting Requests to field officers.',
      ],
      homeBuilder: (context, role) => const _QCHomeView(),
    );
  }
}

class _QCHomeView extends StatelessWidget {
  const _QCHomeView();

  @override
  Widget build(BuildContext context) {
    final fabricatorService = VendorsService();
    final vettingService = VettingRequestsService();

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
        child:
            BlocBuilder<
              FabricatorVerificationListCubit,
              FabricatorVerificationListState
            >(
              builder: (context, state) {
                final records = state.items;
                final pending = records.where((item) => item.isPending).length;
                final approved = records
                    .where((item) => item.isApproved)
                    .length;
                final rejected = records
                    .where((item) => item.isRejected)
                    .length;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── KYC Stats ──────────────────────────────────────────────
                      FadeSlideIn(
                        child: Row(
                          children: [
                            _QCStat(
                              label: 'Pending KYC',
                              value: '$pending',
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 10),
                            _QCStat(
                              label: 'Approved',
                              value: '$approved',
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 10),
                            _QCStat(
                              label: 'Rejected',
                              value: '$rejected',
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 10),
                            _QCStat(
                              label: 'Total',
                              value: '${records.length}',
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Fabricator KYC section ─────────────────────────────────
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Fabricator KYC Management',
                              style: AppText.h3,
                            ),
                            FilledButton.icon(
                              onPressed: () => _showCreateFabricator(
                                context,
                                fabricatorService,
                              ),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Fabricator'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (state.isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (records.isEmpty)
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 80),
                          child: HoverCard(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.precision_manufacturing_outlined,
                                    size: 40,
                                    color: AppColors.textHint,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No fabricator verification records yet.',
                                    style: AppText.body.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        ...records.asMap().entries.map(
                          (e) => FadeSlideIn(
                            delay: Duration(milliseconds: 80 + e.key * 40),
                            child: _FabricatorKYCCard(
                              record: e.value,
                              isBusy: state.actionUid == e.value.uid,
                            ),
                          ),
                        ),

                      const SizedBox(height: 24),

                      // ── Architect KYC section ───────────────────────────────────
                      const _ArchitectKycQueue(),
                      const SizedBox(height: 24),

                      // ── Vetting Requests section ────────────────────────────────
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 200),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Vetting Requests', style: AppText.h3),
                            FilledButton.icon(
                              onPressed: () => _createVettingRequest(
                                context,
                                vettingService,
                              ),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('New Request'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot>(
                        stream: vettingService.getVettingRequestsStream(),
                        builder: (context, vSnap) {
                          final reqs = vSnap.hasData
                              ? vSnap.data!.docs
                                    .map(
                                      (d) =>
                                          VettingRequestModel.fromFirestore(d),
                                    )
                                    .toList()
                              : <VettingRequestModel>[];

                          if (reqs.isEmpty) {
                            return HoverCard(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  'No vetting requests yet.',
                                  style: AppText.body.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: reqs
                                .map(
                                  (r) => _VettingRow(
                                    req: r,
                                    service: vettingService,
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }

  void _showCreateFabricator(BuildContext context, VendorsService service) {
    final bizName = TextEditingController();
    final owner = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final address = TextEditingController();
    final share = TextEditingController();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.precision_manufacturing_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Register Fabricator',
                        style: AppText.h3.copyWith(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _QCField(
                        ctrl: bizName,
                        label: 'Business Name *',
                        icon: Icons.business_outlined,
                      ),
                      const SizedBox(height: 12),
                      _QCField(
                        ctrl: owner,
                        label: 'Owner Name',
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 12),
                      _QCField(
                        ctrl: address,
                        label: 'Business Address',
                        icon: Icons.location_on_outlined,
                        lines: 2,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _QCField(
                              ctrl: phone,
                              label: 'Phone',
                              icon: Icons.phone_outlined,
                              keyboard: TextInputType.phone,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QCField(
                              ctrl: email,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              keyboard: TextInputType.emailAddress,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _QCField(
                        ctrl: share,
                        label: 'Agreed Share %',
                        icon: Icons.percent,
                        keyboard: TextInputType.number,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () async {
                          if (bizName.text.trim().isEmpty) return;
                          await service.createVendor(
                            FabricatorModel(
                              id: '',
                              businessName: bizName.text.trim(),
                              ownerName: owner.text.trim().isEmpty
                                  ? null
                                  : owner.text.trim(),
                              phone: phone.text.trim().isEmpty
                                  ? null
                                  : phone.text.trim(),
                              email: email.text.trim().isEmpty
                                  ? null
                                  : email.text.trim(),
                              businessAddress: address.text.trim().isEmpty
                                  ? null
                                  : address.text.trim(),
                              agreedSharePercent: double.tryParse(
                                share.text.trim(),
                              ),
                              createdAt: DateTime.now(),
                              updatedAt: DateTime.now(),
                            ),
                          );
                          if (context.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Fabricator profile created'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Create Profile'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _createVettingRequest(
    BuildContext context,
    VettingRequestsService service,
  ) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Create Vetting Request'),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: 'Lead ID or notes',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              await service.createVettingRequest(
                VettingRequestModel(
                  id: '',
                  leadId: ctrl.text.trim(),
                  status: 'Pending',
                  createdAt: DateTime.now(),
                  createdBy: 'qc',
                ),
              );
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// ─── Fabricator KYC Card ──────────────────────────────────────────────────────

class _FabricatorKYCCard extends StatelessWidget {
  const _FabricatorKYCCard({required this.record, required this.isBusy});
  final FabricatorVerificationRecord record;
  final bool isBusy;

  Color _kycColor(String s) {
    if (s == 'approved') return AppColors.success;
    if (s == 'rejected') return AppColors.error;
    return AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    final color = _kycColor(record.verificationStatus);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HoverCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.precision_manufacturing_outlined,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.businessName,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (record.ownerName.isNotEmpty)
                    Text(record.ownerName, style: AppText.bodySmall),
                  Row(
                    children: [
                      if (record.phone.isNotEmpty)
                        Text(
                          record.phone,
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      if (record.phone.isNotEmpty &&
                          record.workCategoryCode.isNotEmpty)
                        Text(
                          ' • ',
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      if (record.workCategoryCode.isNotEmpty)
                        Expanded(
                          child: Text(
                            record.displayWorkCategory,
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.textHint,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      record.displayVerificationStatus,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _QCActionBtn(
              icon: Icons.visibility_outlined,
              color: AppColors.primary,
              tooltip: 'View in vendors screen',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorsScreen(),
                  ),
                );
              },
            ),
            if (record.isPending) ...[
              const SizedBox(width: 6),
              _QCActionBtn(
                icon: isBusy
                    ? Icons.hourglass_top_rounded
                    : Icons.check_circle_outline,
                color: AppColors.success,
                tooltip: 'Approve KYC',
                onTap: () async {
                  await context.read<FabricatorVerificationListCubit>().approve(
                    record.uid,
                    FabricatorVerificationFeature.currentReviewerContext(
                      role: 'qc',
                    ),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('KYC Approved'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 6),
              _QCActionBtn(
                icon: isBusy
                    ? Icons.hourglass_top_rounded
                    : Icons.cancel_outlined,
                color: AppColors.error,
                tooltip: 'Reject KYC',
                onTap: () async {
                  await context.read<FabricatorVerificationListCubit>().reject(
                    record.uid,
                    FabricatorVerificationFeature.currentReviewerContext(
                      role: 'qc',
                    ),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('KYC Rejected'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Architect KYC uses the same reviewer contract as fabricators, but remains in
// its own collection so role-specific data and permissions never get mixed.
class _ArchitectKycQueue extends StatelessWidget {
  const _ArchitectKycQueue();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('architect_verification')
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final pending = docs.where((doc) {
          final status = (doc.data()['status'] ?? doc.data()['verificationStatus'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          return status == 'pending';
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Architect KYC Management', style: AppText.h3),
                Text(
                  '${pending.length} pending',
                  style: AppText.bodySmall.copyWith(color: AppColors.warning),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (snapshot.hasError)
              HoverCard(
                padding: const EdgeInsets.all(18),
                child: Text(
                  'Architect approvals are unavailable right now.',
                  style: AppText.body.copyWith(color: AppColors.error),
                ),
              )
            else if (snapshot.connectionState == ConnectionState.waiting)
              const Center(child: Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(),
              ))
            else if (pending.isEmpty)
              HoverCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(Icons.architecture, color: AppColors.textHint),
                    const SizedBox(width: 10),
                    Text('No architect verification requests yet.', style: AppText.body),
                  ],
                ),
              )
            else
              ...pending.map((doc) => _ArchitectKycCard(document: doc)),
          ],
        );
      },
    );
  }
}

class _ArchitectKycCard extends StatelessWidget {
  const _ArchitectKycCard({required this.document});

  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  Future<void> _decide(BuildContext context, String status) async {
    final reviewer = FirebaseAuth.instance.currentUser;
    final reviewerName = reviewer?.displayName?.trim().isNotEmpty == true
        ? reviewer!.displayName!.trim()
        : 'Office Reviewer';
    final now = FieldValue.serverTimestamp();
    final userRef = FirebaseFirestore.instance.collection('users').doc(document.id);
    final userSnapshot = await userRef.get();
    final workspace = userSnapshot.data()?['architectWorkspace'];
    final profileComplete = workspace is Map && workspace['profileComplete'] == true;
    final batch = FirebaseFirestore.instance.batch();
    batch.set(document.reference, {
      'status': status,
      'verificationStatus': status,
      'accountStatus': status == 'approved' ? 'approved' : 'verification_rejected',
      'reviewedAt': now,
      'reviewedByUid': reviewer?.uid ?? '',
      'reviewedByName': reviewerName,
      'reviewedByRole': 'qc',
      'updatedAt': now,
    }, SetOptions(merge: true));
    batch.set(
      userRef,
      {
        'role': 'architect',
        'roles': FieldValue.arrayUnion(const ['architect']),
        'accountStatus': status == 'approved' ? 'approved' : 'verification_rejected',
        'verificationStatus': status,
        'updatedAt': now,
      },
      SetOptions(merge: true),
    );
    batch.set(FirebaseFirestore.instance.collection('architect_public_profiles').doc(document.id), {
      'uid': document.id,
      'role': 'architect',
      'verificationStatus': status,
      'profileComplete': profileComplete,
      'updatedAt': now,
    }, SetOptions(merge: true));
    batch.set(FirebaseFirestore.instance.collection('notifications').doc(), {
      'targetUserId': document.id,
      'recipientUid': document.id,
      'type': 'architect_verification',
      'action': status == 'approved' ? 'architect_approved' : 'architect_rejected',
      'title': status == 'approved' ? 'Congratulations — your profile is approved!' : 'Architect profile review update',
      'body': status == 'approved'
          ? 'Welcome to Get Estimates! Your architect profile is approved. Complete your profile, add your portfolio, and start connecting with homeowners.'
          : 'Your architect verification needs attention. Please review your details and submit again.',
      'isRead': false,
      'read': false,
      'createdAt': now,
      'senderRole': 'office',
      'role': 'architect',
    });
    await batch.commit();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'approved' ? 'Architect approved' : 'Architect rejected')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final name = (data['fullName'] ?? data['studioName'] ?? 'Architect').toString();
    final studio = (data['studioName'] ?? '').toString();
    final location = (data['location'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HoverCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFEAF4EF),
              child: Icon(Icons.architecture, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                  if (studio.isNotEmpty) Text(studio, style: AppText.bodySmall),
                  if (location.isNotEmpty) Text(location, style: AppText.label),
                  const SizedBox(height: 4),
                  Text('Pending architect verification', style: AppText.label.copyWith(color: AppColors.warning)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Approve architect',
              onPressed: () => _decide(context, 'approved'),
              icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
            ),
            IconButton(
              tooltip: 'Reject architect',
              onPressed: () => _decide(context, 'rejected'),
              icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
            ),
          ],
        ),
      ),
    );
  }
}

class _QCActionBtn extends StatelessWidget {
  const _QCActionBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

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

// ─── Vetting Request Row ──────────────────────────────────────────────────────

class _VettingRow extends StatelessWidget {
  const _VettingRow({required this.req, required this.service});
  final VettingRequestModel req;
  final VettingRequestsService service;

  Color _color(String s) {
    if (s == 'Completed') return AppColors.success;
    if (s == 'In Progress') return AppColors.info;
    return AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: HoverCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _color(req.status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                Icons.fact_check_outlined,
                color: _color(req.status),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    req.leadId ?? 'Request ${req.id}',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    req.assignedToEmail ?? 'Unassigned',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
            ),
            req.status == 'Pending'
                ? _QCActionBtn(
                    icon: Icons.assignment_ind_outlined,
                    color: AppColors.primary,
                    tooltip: 'Assign Officer',
                    onTap: () => _assignDialog(context),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _color(req.status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      req.status,
                      style: TextStyle(
                        color: _color(req.status),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  void _assignDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Assign Vetting Officer'),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: 'Officer email',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              await service.assignVettingRequest(
                req.id,
                ctrl.text.trim(),
                ctrl.text.trim(),
              );
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _QCStat extends StatelessWidget {
  const _QCStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: HoverCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: AppText.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _QCField extends StatelessWidget {
  const _QCField({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.keyboard,
    this.lines = 1,
  });
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final TextInputType? keyboard;
  final int lines;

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
        TextField(
          controller: ctrl,
          maxLines: lines,
          keyboardType: keyboard,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

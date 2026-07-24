import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/daily_task_submission_model.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/daily_tasks_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class DailyTasksScreen extends StatefulWidget {
  const DailyTasksScreen({super.key, required this.role});

  final String role;

  @override
  State<DailyTasksScreen> createState() => _DailyTasksScreenState();
}

class _DailyTasksScreenState extends State<DailyTasksScreen> {
  final DailyTasksService _service = DailyTasksService();
  final AuthService _auth = AuthService();
  final TextEditingController _summaryCtrl = TextEditingController();
  final List<PendingDailyTaskFile> _files = [];
  bool _saving = false;

  bool get _isCto => canonicalRole(widget.role) == 'cto';

  @override
  void dispose() {
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.any,
    );
    if (result == null) return;
    setState(() {
      for (final file in result.files) {
        if (file.bytes == null) continue;
        _files.add(
          PendingDailyTaskFile(
            name: file.name,
            bytes: file.bytes!,
            mimeType: _guessMime(file.name),
            sizeBytes: file.size,
          ),
        );
      }
    });
  }

  Future<void> _submit(Map<String, dynamic> profile) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final name = _displayName(profile);
      final employeeId = (profile['employeeId'] ?? '').toString();
      await _service.submitDailyTask(
        userId: uid,
        employeeName: name,
        employeeId: employeeId,
        role: widget.role,
        summary: _summaryCtrl.text,
        files: _files,
      );
      if (!mounted) return;
      _summaryCtrl.clear();
      setState(() => _files.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily task submitted to CTO.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submission failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Not signed in.'));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, profileSnap) {
        final profile = profileSnap.data?.data() ?? const <String, dynamic>{};
        final stream = _isCto
            ? _service.streamAllSubmissions()
            : _service.streamMySubmissions(uid);

        return StreamBuilder<List<DailyTaskSubmissionModel>>(
          stream: stream,
          builder: (context, snap) {
            final submissions = snap.data ?? const <DailyTaskSubmissionModel>[];
            final attachmentTotal = submissions.fold<int>(
              0,
              (total, item) => total + item.attachments.length,
            );

            return Container(
              color: AppColors.background,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _AnimatedEntrance(
                      child: _HeaderCard(
                        role: widget.role,
                        submissionCount: submissions.length,
                        attachmentCount: attachmentTotal,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!_isCto) ...[
                      _AnimatedEntrance(
                        child: _SubmissionComposer(
                          controller: _summaryCtrl,
                          files: _files,
                          saving: _saving,
                          onPickFiles: _pickFiles,
                          onRemoveFile: (index) =>
                              setState(() => _files.removeAt(index)),
                          onSubmit: () => _submit(profile),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    _SectionHeader(
                      title: _isCto
                          ? 'Incoming Daily Task Submissions'
                          : 'My Submissions',
                      subtitle: _isCto
                          ? 'Latest work updates routed to CTO review.'
                          : 'A clean record of the updates you sent to CTO.',
                      count: submissions.length,
                    ),
                    const SizedBox(height: 12),
                    if (submissions.isEmpty)
                      _DailyTaskEmptyState(isCto: _isCto)
                    else
                      ...submissions.toList().asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _AnimatedEntrance(
                            child: _SubmissionCard(
                              submission: entry.value,
                              index: entry.key,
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
      },
    );
  }
}

class _HeaderCard extends StatefulWidget {
  const _HeaderCard({
    required this.role,
    required this.submissionCount,
    required this.attachmentCount,
  });

  final String role;
  final int submissionCount;
  final int attachmentCount;

  @override
  State<_HeaderCard> createState() => _HeaderCardState();
}

class _HeaderCardState extends State<_HeaderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCto = canonicalRole(widget.role) == 'cto';
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final glow = 0.18 + (_pulse.value * 0.16);
          return Container(
            constraints: const BoxConstraints(minHeight: 150),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B4C3E), Color(0xFF147F69)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B4C3E).withValues(alpha: glow),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -40,
                  top: -60,
                  child: _SoftRing(
                    size: 170,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                Positioned(
                  right: 150,
                  bottom: -82,
                  child: _SoftRing(
                    size: 150,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth > 760;
                    final intro = _HeaderIntro(isCto: isCto);
                    final summary = _HeaderSummary(
                      submissionCount: widget.submissionCount,
                      attachmentCount: widget.attachmentCount,
                      isCto: isCto,
                    );
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: intro),
                              const SizedBox(width: 22),
                              SizedBox(width: 390, child: summary),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              intro,
                              const SizedBox(height: 18),
                              summary,
                            ],
                          );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderIntro extends StatelessWidget {
  const _HeaderIntro({required this.isCto});

  final bool isCto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            color: Colors.white,
            size: 30,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Tasks',
                style: AppText.h1.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isCto
                    ? 'Review work updates, attachments, and delivery notes from the team.'
                    : 'Submit a polished daily work update with supporting files for CTO review.',
                style: AppText.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.86),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(
                    icon: Icons.security_outlined,
                    text: isCto ? 'Reviewer workspace' : 'Private submission',
                  ),
                  _Pill(
                    icon: Icons.send_outlined,
                    text: isCto ? 'Incoming updates' : 'Recipient: CTO',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderSummary extends StatelessWidget {
  const _HeaderSummary({
    required this.submissionCount,
    required this.attachmentCount,
    required this.isCto,
  });

  final int submissionCount;
  final int attachmentCount;
  final bool isCto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HeaderMetric(
              label: 'Submissions',
              value: '$submissionCount',
              icon: Icons.inbox_outlined,
            ),
          ),
          _HeaderDivider(),
          Expanded(
            child: _HeaderMetric(
              label: 'Files',
              value: '$attachmentCount',
              icon: Icons.attach_file_outlined,
            ),
          ),
          _HeaderDivider(),
          Expanded(
            child: _HeaderMetric(
              label: 'Status',
              value: isCto ? 'Review' : 'Ready',
              icon: Icons.verified_outlined,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 54,
      color: Colors.white.withValues(alpha: 0.18),
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 19),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.h3.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.label.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}

class _SoftRing extends StatelessWidget {
  const _SoftRing({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.9)),
          const SizedBox(width: 6),
          Text(text, style: AppText.label.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.count,
  });

  final String title;
  final String subtitle;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.18),
            ),
          ),
          child: Text(
            '$count records',
            style: AppText.label.copyWith(
              color: AppColors.primaryHover,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _SubmissionComposer extends StatelessWidget {
  const _SubmissionComposer({
    required this.controller,
    required this.files,
    required this.saving,
    required this.onPickFiles,
    required this.onRemoveFile,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final List<PendingDailyTaskFile> files;
  final bool saving;
  final VoidCallback onPickFiles;
  final void Function(int index) onRemoveFile;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: AppShadow.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF8FCFA), Color(0xFFEFF8F4)],
                ),
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.edit_note_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Submit Daily Task',
                          style: AppText.h3.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Write the update, attach proof files, and send it to CTO.',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  _LiveDot(saving: saving),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: controller,
                    maxLines: 6,
                    decoration: InputDecoration(
                      labelText: 'Brief task summary',
                      hintText:
                          'What did you work on today? Add key details for CTO.',
                      alignLabelWithHint: true,
                      fillColor: const Color(0xFFF5FAF8),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Icon(
                          Icons.auto_awesome_outlined,
                          color: AppColors.primary.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: saving ? null : onPickFiles,
                        icon: const Icon(Icons.attach_file_outlined, size: 17),
                        label: const Text('Add Files'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          foregroundColor: AppColors.primaryHover,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: saving ? null : onSubmit,
                        icon: saving
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_outlined, size: 17),
                        label: Text(saving ? 'Submitting...' : 'Submit to CTO'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          backgroundColor: const Color(0xFF2E8B6C),
                        ),
                      ),
                    ],
                  ),
                  AnimatedSwitcher(
                    duration: AppDuration.normal,
                    child: files.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            key: ValueKey(files.length),
                            padding: const EdgeInsets.only(top: 14),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: files.asMap().entries.map((entry) {
                                final file = entry.value;
                                return _PendingFileChip(
                                  file: file,
                                  onDeleted: saving
                                      ? null
                                      : () => onRemoveFile(entry.key),
                                );
                              }).toList(),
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

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.saving});

  final bool saving;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDuration.normal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: saving
            ? AppColors.warningSurface
            : AppColors.successSurface.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: saving ? AppColors.warning : AppColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            saving ? 'Uploading' : 'Ready',
            style: AppText.label.copyWith(
              color: saving ? AppColors.warning : AppColors.success,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingFileChip extends StatelessWidget {
  const _PendingFileChip({required this.file, required this.onDeleted});

  final PendingDailyTaskFile file;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F8F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconForMime(file.mimeType), size: 16, color: AppColors.primary),
          const SizedBox(width: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onDeleted,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                Icons.close,
                size: 14,
                color: onDeleted == null
                    ? AppColors.textHint
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.submission, required this.index});

  final DailyTaskSubmissionModel submission;
  final int index;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(submission.createdAt);
    return AnimatedContainer(
      duration: AppDuration.normal,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        boxShadow: AppShadow.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 780;
          final identity = _SubmissionIdentity(
            submission: submission,
            date: date,
          );
          final body = _SubmissionBody(submission: submission);
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 285, child: identity),
                    const SizedBox(width: 18),
                    Expanded(child: body),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [identity, const SizedBox(height: 14), body],
                );
        },
      ),
    );
  }
}

class _SubmissionIdentity extends StatelessWidget {
  const _SubmissionIdentity({required this.submission, required this.date});

  final DailyTaskSubmissionModel submission;
  final String date;

  @override
  Widget build(BuildContext context) {
    final initial = submission.employeeName.trim().isEmpty
        ? 'E'
        : submission.employeeName.trim()[0].toUpperCase();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE5F7EF), Color(0xFFD4F1E7)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              initial,
              style: AppText.h3.copyWith(
                color: AppColors.primaryHover,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                submission.employeeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MetaBadge(
                    icon: Icons.badge_outlined,
                    text: submission.employeeId.isEmpty
                        ? 'No employee ID'
                        : submission.employeeId,
                  ),
                  _MetaBadge(icon: Icons.schedule_outlined, text: date),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubmissionBody extends StatelessWidget {
  const _SubmissionBody({required this.submission});

  final DailyTaskSubmissionModel submission;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7FBF9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
          ),
          child: Text(
            submission.summary,
            style: AppText.body.copyWith(
              color: AppColors.textPrimary,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (submission.attachments.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.folder_copy_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Files',
                style: AppText.label.copyWith(
                  color: AppColors.primaryHover,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...submission.attachments.map(
            (attachment) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _AttachmentRow(attachment: attachment),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DailyTaskEmptyState extends StatefulWidget {
  const _DailyTaskEmptyState({required this.isCto});

  final bool isCto;

  @override
  State<_DailyTaskEmptyState> createState() => _DailyTaskEmptyStateState();
}

class _DailyTaskEmptyStateState extends State<_DailyTaskEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final lift = -4 * _controller.value;
        return Transform.translate(offset: Offset(0, lift), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadow.card,
        ),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.task_alt_outlined,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No daily task submissions yet',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isCto
                  ? 'New employee updates will appear here as they submit work.'
                  : 'Your submitted updates will appear here after you send them.',
              textAlign: TextAlign.center,
              style: AppText.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedEntrance extends StatelessWidget {
  const _AnimatedEntrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({required this.attachment});

  final DailyTaskAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _iconForMime(attachment.mimeType),
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${attachment.mimeType} - ${_formatBytes(attachment.sizeBytes)}',
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy file URL',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: attachment.url));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('File URL copied')),
                );
              }
            },
            icon: const Icon(Icons.link_outlined, size: 18),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

String _displayName(Map<String, dynamic> data) {
  final full = (data['fullName'] as String?)?.trim() ?? '';
  if (full.isNotEmpty) return full;
  final name = (data['name'] as String?)?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final employeeId = (data['employeeId'] as String?)?.trim() ?? '';
  return employeeId.isNotEmpty ? employeeId : 'Employee';
}

String _guessMime(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'pdf':
      return 'application/pdf';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'ppt':
      return 'application/vnd.ms-powerpoint';
    case 'pptx':
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    case 'apk':
      return 'application/vnd.android.package-archive';
    case 'zip':
      return 'application/zip';
    case 'txt':
      return 'text/plain';
    default:
      return 'application/octet-stream';
  }
}

IconData _iconForMime(String mimeType) {
  if (mimeType.startsWith('image/')) return Icons.image_outlined;
  if (mimeType.contains('pdf')) return Icons.picture_as_pdf_outlined;
  if (mimeType.contains('word') || mimeType.contains('document')) {
    return Icons.description_outlined;
  }
  if (mimeType.contains('sheet') || mimeType.contains('excel')) {
    return Icons.table_chart_outlined;
  }
  if (mimeType.contains('presentation') || mimeType.contains('powerpoint')) {
    return Icons.slideshow_outlined;
  }
  if (mimeType.contains('android.package')) return Icons.android_outlined;
  if (mimeType.contains('zip')) return Icons.archive_outlined;
  return Icons.attach_file_outlined;
}

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

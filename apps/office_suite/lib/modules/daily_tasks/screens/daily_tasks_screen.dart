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
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeaderCard(
                    role: widget.role,
                    submissionCount: submissions.length,
                  ),
                  const SizedBox(height: 16),
                  if (!_isCto) ...[
                    _SubmissionComposer(
                      controller: _summaryCtrl,
                      files: _files,
                      saving: _saving,
                      onPickFiles: _pickFiles,
                      onRemoveFile: (index) =>
                          setState(() => _files.removeAt(index)),
                      onSubmit: () => _submit(profile),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    _isCto
                        ? 'Incoming Daily Task Submissions'
                        : 'My Submissions',
                    style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (submissions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No daily task submissions yet.'),
                      ),
                    )
                  else
                    ...submissions.map(
                      (submission) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SubmissionCard(submission: submission),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.role, required this.submissionCount});

  final String role;
  final int submissionCount;

  @override
  Widget build(BuildContext context) {
    final isCto = canonicalRole(role) == 'cto';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCto
              ? const [Color(0xFF0F172A), Color(0xFF334155)]
              : const [Color(0xFF0F766E), Color(0xFF115E59)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Tasks',
            style: AppText.h2.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isCto
                ? 'Review daily work updates submitted by Technology Development.'
                : 'Submit your daily work update with files for CTO review.',
            style: AppText.body.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(text: 'Submissions: $submissionCount'),
              _Pill(text: isCto ? 'Reviewer: CTO' : 'Recipient: CTO'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: AppText.label.copyWith(color: Colors.white)),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Submit Daily Task',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Brief task summary',
                hintText:
                    'What did you work on today? Add key details for CTO.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: saving ? null : onPickFiles,
                  icon: const Icon(Icons.attach_file_outlined, size: 16),
                  label: const Text('Add Files'),
                ),
                FilledButton.icon(
                  onPressed: saving ? null : onSubmit,
                  icon: saving
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined, size: 16),
                  label: Text(saving ? 'Submitting...' : 'Submit to CTO'),
                ),
              ],
            ),
            if (files.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: files.asMap().entries.map((entry) {
                  final file = entry.value;
                  return Chip(
                    label: Text(file.name),
                    onDeleted: saving ? null : () => onRemoveFile(entry.key),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.submission});

  final DailyTaskSubmissionModel submission;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(submission.createdAt);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  submission.employeeName,
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                _MetaBadge(text: submission.employeeId),
                _MetaBadge(text: date),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              submission.summary,
              style: AppText.body.copyWith(color: AppColors.textPrimary),
            ),
            if (submission.attachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Files',
                style: AppText.label.copyWith(fontWeight: FontWeight.w700),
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
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(text, style: AppText.label),
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({required this.attachment});

  final DailyTaskAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(_iconForMime(attachment.mimeType), color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${attachment.mimeType} • ${_formatBytes(attachment.sizeBytes)}',
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: attachment.url));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('File URL copied')),
                );
              }
            },
            icon: const Icon(Icons.link_outlined, size: 16),
            label: const Text('Copy URL'),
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

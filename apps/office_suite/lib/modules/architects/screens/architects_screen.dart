import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/modules/architects/data/architect_review_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

class ArchitectsScreen extends StatefulWidget {
  const ArchitectsScreen({super.key});
  @override
  State<ArchitectsScreen> createState() => _ArchitectsScreenState();
}

class _ArchitectsScreenState extends State<ArchitectsScreen> {
  String _filter = 'All';
  String _search = '';
  static String statusOf(Map<String, dynamic> data) {
    final value = (data['status'] ?? data['verificationStatus'] ?? 'pending')
        .toString()
        .trim()
        .toLowerCase();
    return value == 'approved' || value == 'rejected' ? value : 'pending';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('architect_verification')
          .snapshots(),
      builder: (context, snapshot) {
        final all =
            snapshot.data?.docs ??
            const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final query = _search.trim().toLowerCase();
        final docs = all.where((doc) {
          final data = doc.data();
          final text =
              '${data['fullName'] ?? ''} ${data['studioName'] ?? ''} ${data['phone'] ?? ''}'
                  .toLowerCase();
          return (_filter == 'All' ||
                  statusOf(data) == _filter.toLowerCase()) &&
              (query.isEmpty || text.contains(query));
        }).toList();
        final pending = all
            .where((doc) => statusOf(doc.data()) == 'pending')
            .length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              filter: _filter,
              pending: pending,
              onSearch: (v) => setState(() => _search = v),
              onFilter: (v) => setState(() => _filter = v),
              onAdd: () => _showCreateDialog(context),
            ),
            const Divider(height: 1),
            if (snapshot.hasError)
              const Expanded(
                child: _Message(
                  'Designer approvals are unavailable right now.',
                ),
              )
            else if (snapshot.connectionState == ConnectionState.waiting)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (docs.isEmpty)
              const Expanded(
                child: _Message('No Designer verification requests found.'),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: docs.length,
                  itemBuilder: (_, i) => _ArchitectCard(
                    document: docs[i],
                    onDelete: () => _confirmDelete(context, docs[i]),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

Future<void> _showCreateDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (_) => const _CreateArchitectDialog(),
  );
}

Future<void> _confirmDelete(
  BuildContext context,
  QueryDocumentSnapshot<Map<String, dynamic>> document,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete architect?'),
      content: const Text(
        'This removes the verification record. The sign-in account is not deleted.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true) {
    return;
  }
  await document.reference.delete();
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Architect removed.')));
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.filter,
    required this.pending,
    required this.onSearch,
    required this.onFilter,
    required this.onAdd,
  });
  final String filter;
  final int pending;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onFilter;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      adaptivePagePadding(context),
      20,
      adaptivePagePadding(context),
      16,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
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
                  Text('Designers', style: AppText.h2),
                  Text(
                    'Verification review and homeowner profile visibility',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Architect'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: onSearch,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search architects...',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: ['All', 'Pending', 'Approved', 'Rejected']
              .map(
                (item) => ChoiceChip(
                  label: Text(item),
                  selected: filter == item,
                  onSelected: (_) => onFilter(item),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Center(child: Text(text, style: AppText.body));
}

class _ArchitectCard extends StatelessWidget {
  const _ArchitectCard({required this.document, required this.onDelete});
  final QueryDocumentSnapshot<Map<String, dynamic>> document;
  final VoidCallback onDelete;
  Future<void> _decide(BuildContext context, String status) async {
    try {
      await ArchitectReviewService().review(
        uid: document.id,
        decision: status,
        expectedRevision:
            (document.data()['submissionRevision'] as num?)?.toInt() ?? 0,
        expectedStoragePath: (document.data()['credentialStoragePath'] ?? '')
            .toString(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? 'Designer approved and synchronized.'
                  : 'Designer rejected.',
            ),
            backgroundColor: status == 'approved'
                ? AppColors.success
                : AppColors.error,
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Approval failed: ${error.message ?? error.code}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Approval failed: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _showDetails(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ArchitectDetailsDialog(document: document),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final status = _ArchitectsScreenState.statusOf(data);
    final name = (data['fullName'] ?? data['studioName'] ?? 'Designer')
        .toString();
    final location = (data['location'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _showDetails(context),
        child: HoverCard(
          padding: const EdgeInsets.all(16),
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
                    Text(
                      name,
                      style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (location.isNotEmpty)
                      Text(location, style: AppText.bodySmall),
                    Text(
                      'Open to review full profile and document',
                      style: AppText.label.copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              Chip(label: Text(status[0].toUpperCase() + status.substring(1))),
              if (status == 'pending') ...[
                IconButton(
                  tooltip: 'Approve Designer',
                  onPressed: () => _decide(context, 'approved'),
                  icon: const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                  ),
                ),
                IconButton(
                  tooltip: 'Reject Designer',
                  onPressed: () => _decide(context, 'rejected'),
                  icon: const Icon(Icons.cancel, color: AppColors.error),
                ),
              ],
              IconButton(
                tooltip: 'Delete architect',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchitectDetailsDialog extends StatelessWidget {
  const _ArchitectDetailsDialog({required this.document});
  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  String _value(Map<String, dynamic> data, String key) =>
      (data[key] ?? 'Not provided').toString();

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final path = (data['credentialStoragePath'] ?? '').toString();
    final status = _ArchitectsScreenState.statusOf(data);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 27,
                    backgroundColor: Color(0xFFEAF4EF),
                    child: Icon(
                      Icons.architecture,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_value(data, 'fullName'), style: AppText.h2),
                        Text(
                          'Designer verification dossier',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Chip(label: Text(status.toUpperCase())),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Professional details', style: AppText.h3),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Detail(label: 'Full name', value: _value(data, 'fullName')),
                  _Detail(
                    label: 'Studio / firm',
                    value: _value(data, 'studioName'),
                  ),
                  _Detail(
                    label: 'Registration number',
                    value: _value(data, 'registrationNumber'),
                  ),
                  _Detail(
                    label: 'Qualification',
                    value: _value(data, 'qualification'),
                  ),
                  _Detail(
                    label: 'Experience',
                    value: _value(data, 'experience'),
                  ),
                  _Detail(
                    label: 'Practice location',
                    value: _value(data, 'location'),
                  ),
                  _Detail(label: 'Contact phone', value: _value(data, 'phone')),
                  _Detail(label: 'Designer UID', value: document.id),
                ],
              ),
              const SizedBox(height: 24),
              Text('Verification document', style: AppText.h3),
              const SizedBox(height: 10),
              _DocumentPreview(
                path: path,
                fileName: _value(data, 'credentialFileName'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 10),
                  if (status == 'pending') ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _ArchitectCard(
                          document: document,
                          onDelete: () {},
                        )._decide(context, 'rejected');
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Reject'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _ArchitectCard(
                          document: document,
                          onDelete: () {},
                        )._decide(context, 'approved');
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Approve'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 350,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DocumentPreview extends StatefulWidget {
  const _DocumentPreview({required this.path, required this.fileName});
  final String path, fileName;
  @override
  State<_DocumentPreview> createState() => _DocumentPreviewState();
}

class _DocumentPreviewState extends State<_DocumentPreview> {
  Future<void> _open() async {
    final url = await FirebaseStorage.instance
        .ref(widget.path)
        .getDownloadURL();
    await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4EF),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primary.withValues(alpha: .25)),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: Colors.white,
          child: Icon(Icons.verified_user_outlined, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.fileName,
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                widget.path.isEmpty
                    ? 'No secure document path found'
                    : 'Secure Firebase Storage document',
                style: AppText.bodySmall,
              ),
            ],
          ),
        ),
        if (widget.path.isNotEmpty)
          FilledButton.icon(
            onPressed: _open,
            icon: const Icon(Icons.open_in_new, size: 17),
            label: const Text('View document'),
          ),
      ],
    ),
  );
}

class _CreateArchitectDialog extends StatefulWidget {
  const _CreateArchitectDialog();
  @override
  State<_CreateArchitectDialog> createState() => _CreateArchitectDialogState();
}

class _CreateArchitectDialogState extends State<_CreateArchitectDialog> {
  final _name = TextEditingController();
  final _studio = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _studio.dispose();
    _phone.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    await FirebaseFirestore.instance.collection('architect_verification').add({
      'fullName': _name.text.trim(),
      'studioName': _studio.text.trim(),
      'phone': _phone.text.trim(),
      'location': _location.text.trim(),
      'status': 'pending',
      'verificationStatus': 'pending',
      'accountStatus': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add Architect'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name *'),
          ),
          TextField(
            controller: _studio,
            decoration: const InputDecoration(labelText: 'Studio / firm'),
          ),
          TextField(
            controller: _phone,
            decoration: const InputDecoration(labelText: 'Phone'),
          ),
          TextField(
            controller: _location,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const CircularProgressIndicator()
            : const Text('Create'),
      ),
    ],
  );
}

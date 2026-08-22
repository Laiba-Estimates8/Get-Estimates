import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';

class ArchitectDesignLibraryPage extends StatelessWidget {
  const ArchitectDesignLibraryPage({
    super.key,
    required this.onBack,
    this.onUpload,
  });

  final VoidCallback onBack;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Sign in to view your design library.'));
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to dashboard',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onBack,
        ),
        title: const Text('Design library'),
        backgroundColor: Colors.transparent,
        actions: [
          if (onUpload != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton.icon(
                onPressed: onUpload,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 17),
                label: const Text('Upload'),
              ),
            ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('product_drafts')
            .where('uid', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Design library could not be loaded.'),
            );
          }
          final docs = (snapshot.data?.docs ?? const [])
              .where((doc) => doc.data()['role'] == 'architect')
              .toList(growable: false);
          if (docs.isEmpty) {
            return const _EmptyLibrary();
          }
          final sorted = [...docs]
            ..sort((a, b) => _time(b).compareTo(_time(a)));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            itemCount: sorted.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = sorted[index].data();
              final status = (data['status'] ?? 'pending')
                  .toString()
                  .toLowerCase();
              final name = (data['fileName'] ?? 'Untitled design').toString();
              final path = (data['assetPath'] ?? name).toString();
              final url = (data['assetUrl'] ?? '').toString();
              return _DesignCard(
                index: index,
                name: name,
                path: path,
                status: status == 'draft' ? 'pending' : status,
                url: url,
                description:
                    (data['description'] ?? data['descriptionText'] ?? '')
                        .toString(),
                createdAt: _time(sorted[index]),
              );
            },
          );
        },
      ),
    );
  }

  static DateTime _time(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final value = doc.data()['createdAt'];
    return value is Timestamp
        ? value.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);
  }
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({
    required this.index,
    required this.name,
    required this.path,
    required this.status,
    required this.url,
    required this.description,
    required this.createdAt,
  });

  final String name;
  final String path;
  final int index;
  final String status;
  final String url;
  final String description;
  final DateTime createdAt;

  @override
  Widget build(BuildContext context) {
    final approved = status == 'approved';
    final rejected = status == 'rejected';
    final color = approved
        ? const Color(0xFF2F8C62)
        : rejected
        ? const Color(0xFFC34E54)
        : const Color(0xFFB77B23);
    final icon = approved
        ? Icons.verified_rounded
        : rejected
        ? Icons.cancel_rounded
        : Icons.hourglass_top_rounded;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 420 + (index.clamp(0, 5) * 70)),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: child,
        ),
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _preview(context, color),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: url.isEmpty
                      ? Icon(
                          Icons.design_services_rounded,
                          color: color,
                          size: 28,
                        )
                      : Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.design_services_rounded,
                            color: color,
                            size: 28,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(icon, size: 16, color: color),
                          const SizedBox(width: 5),
                          Text(
                            status[0].toUpperCase() + status.substring(1),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') _editDescription(context);
                    if (value == 'delete') _delete(context);
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit description'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete design'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _preview(BuildContext context, Color statusColor) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (url.isNotEmpty)
                AspectRatio(
                  aspectRatio: 1.25,
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const ColoredBox(
                          color: Color(0xFFEAF4EF),
                          child: Center(
                            child: Icon(Icons.broken_image_outlined, size: 48),
                          ),
                        ),
                  ),
                )
              else
                const SizedBox(
                  height: 170,
                  child: ColoredBox(
                    color: Color(0xFFEAF4EF),
                    child: Center(
                      child: Icon(Icons.image_not_supported_outlined, size: 48),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 17,
                          color: statusColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          status[0].toUpperCase() + status.substring(1),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      description.trim().isEmpty
                          ? 'No description provided.'
                          : description,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Close'),
                          ),
                        ),
                        if (url.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () async {
                                Navigator.pop(dialogContext);
                                await _showInAppPreview(context);
                              },
                              icon: const Icon(
                                Icons.fullscreen_rounded,
                                size: 18,
                              ),
                              label: const Text('View full'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showInAppPreview(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (previewContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 64,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton.filled(
                  onPressed: () => Navigator.pop(previewContext),
                  icon: const Icon(Icons.close_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white24,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editDescription(BuildContext context) async {
    final result = await showArchitectEditorSheet(
      context,
      title: 'Refine design story',
      label: 'Design description',
      initialValue: description,
      hint: 'Describe style, materials, and project context',
    );
    if (result == null || result.trim().isEmpty) return;
    await ArchitectWorkspaceStore.instance.updateDesignDescription(
      path,
      result,
    );
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showArchitectDeleteSheet(
      context,
      title: 'Delete this design?',
      message: 'This removes the design from your approval queue and library.',
    );
    if (confirmed) {
      await ArchitectWorkspaceStore.instance.deleteDesign(path);
    }
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_mosaic_rounded,
              size: 58,
              color: Colors.green.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Your design library is ready',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload original designs from your profile. Their approval status will appear here automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

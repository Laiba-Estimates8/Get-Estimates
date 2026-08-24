import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';

class ArchitectDesignLibraryPage extends StatelessWidget {
  const ArchitectDesignLibraryPage({
    super.key,
    required this.onBack,
    this.onUpload,
    this.onSectionSelected,
  });

  final VoidCallback onBack;
  final VoidCallback? onUpload;
  final ValueChanged<String>? onSectionSelected;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Sign in to view your design library.'));
    }
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('product_drafts')
              .where('uid', isEqualTo: uid)
              .where('role', isEqualTo: 'architect')
              .where('ownerRole', isEqualTo: 'architect')
              .where('type', isEqualTo: 'architect_design')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  ArchitectWorkspaceChrome(
                    title: 'My Designs',
                    selected: 'My Designs',
                    onBack: onBack,
                    onSectionSelected: onSectionSelected ?? (_) {},
                    showBack: false,
                  ),
                  const SizedBox(height: 18),
                  const ArchitectWorkspaceSearch(hint: 'Search designs...'),
                  const SizedBox(height: 24),
                  ArchitectSurface(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // const Icon(
                        //   Icons.cloud_off_rounded,
                        //   color: AppColors.primaryGrEnd,
                        //   size: 42,
                        // ),
                        const SizedBox(height: 12),
                        const Text(
                          'Your designs are temporarily unavailable',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Please check your connection and try again. Your uploaded designs remain safe in Firebase.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.mutedFor(context),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            final docs = snapshot.data?.docs ?? const [];
            if (docs.isEmpty) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  ArchitectWorkspaceChrome(
                    title: 'My Designs',
                    selected: 'My Designs',
                    onBack: onBack,
                    onSectionSelected: onSectionSelected ?? (_) {},
                  ),
                  const SizedBox(height: 18),
                  ArchitectWorkspaceSearch(hint: 'Search designs...'),
                  const SizedBox(height: 22),
                  if (onUpload != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: onUpload,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryGrEnd,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Upload design'),
                      ),
                    ),
                  const _EmptyLibrary(),
                ],
              );
            }
            final sorted = [...docs]
              ..sort((a, b) => _time(b).compareTo(_time(a)));
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                ArchitectWorkspaceChrome(
                  title: 'My Designs',
                  selected: 'My Designs',
                  onBack: onBack,
                  onSectionSelected: onSectionSelected ?? (_) {},
                  showBack: false,
                ),
                const SizedBox(height: 18),
                ArchitectWorkspaceSearch(hint: 'Search designs...'),
                if (onUpload != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onUpload,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryGrEnd,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Upload design'),
                    ),
                  ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: MediaQuery.sizeOf(context).width > 620
                      ? 3
                      : 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: .72,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: sorted.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value.data();
                    final status = (data['status'] ?? 'pending')
                        .toString()
                        .toLowerCase();
                    final name = (data['fileName'] ?? 'Untitled design')
                        .toString();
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
                      createdAt: _time(entry.value),
                    );
                  }).toList(),
                ),
              ],
            );
          },
        ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    SizedBox(
                      height: 154,
                      width: double.infinity,
                      child: url.isEmpty
                          ? ColoredBox(
                              color: color.withValues(alpha: .12),
                              child: Icon(
                                Icons.design_services_rounded,
                                color: color,
                                size: 42,
                              ),
                            )
                          : Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  ColoredBox(
                                    color: color.withValues(alpha: .12),
                                    child: Icon(
                                      Icons.design_services_rounded,
                                      color: color,
                                      size: 42,
                                    ),
                                  ),
                            ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 12, 6, 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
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
                if (description.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 0, 13, 14),
                    child: Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.mutedFor(context),
                        fontSize: 12,
                      ),
                    ),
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
            Image.asset(
              'assets/images/architect_design_library_3d.png',
              width: 156,
              height: 156,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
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

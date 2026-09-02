import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
<<<<<<< HEAD
=======
import 'package:app/shared/widgets/firestore_image.dart';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';

enum _DesignLibraryFilter { approved, pending }

class ArchitectDesignLibraryPage extends StatefulWidget {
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
  State<ArchitectDesignLibraryPage> createState() =>
      _ArchitectDesignLibraryPageState();
}

class _ArchitectDesignLibraryPageState
    extends State<ArchitectDesignLibraryPage> {
  _DesignLibraryFilter _filter = _DesignLibraryFilter.pending;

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
            if (snapshot.hasError) return _buildError(context);
            final docs = snapshot.data?.docs ?? const [];
            final sorted = [...docs]
              ..sort((a, b) => _time(b).compareTo(_time(a)));
            final filtered = sorted.where(_matchesFilter).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                _buildChrome(),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: ArchitectWorkspaceSearch(
                        hint: 'Search designs...',
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildUploadButton(),
                  ],
                ),
                const SizedBox(height: 18),
                _buildFilterToggle(),
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  _EmptyLibrary(
                    title: _filter == _DesignLibraryFilter.approved
                        ? 'No approved designs yet'
                        : 'No pending designs yet',
                    detail: _filter == _DesignLibraryFilter.approved
                        ? 'Approved designs will appear here after Admin review.'
                        : 'Upload a design to send it to the Admin approval queue.',
                  )
                else
                  GridView.count(
                    crossAxisCount: MediaQuery.sizeOf(context).width > 620
                        ? 3
                        : 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: .72,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: filtered.asMap().entries.map((entry) {
                      final index = entry.key;
                      final data = entry.value.data();
                      final status = _normalizedStatus(data['status']);
                      final name = (data['fileName'] ?? 'Untitled design')
                          .toString();
                      final path = (data['assetPath'] ?? name).toString();
                      final url = (data['assetUrl'] ?? '').toString();
                      return _DesignCard(
                        index: index,
                        name: name,
                        path: path,
                        status: status,
                        url: url,
                        description:
                            (data['description'] ??
                                    data['descriptionText'] ??
                                    '')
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

  Widget _buildChrome() => ArchitectWorkspaceChrome(
    title: 'Design Library',
    selected: '',
    onBack: widget.onBack,
    onSectionSelected: widget.onSectionSelected ?? (_) {},
    showBack: false,
    sectionLabels: const [],
  );

  Widget _buildUploadButton() => SizedBox(
    width: 52,
    height: 52,
    child: IconButton.filled(
      tooltip: 'Upload design',
      onPressed: widget.onUpload,
      icon: const Icon(Icons.add_rounded),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primaryGrStart,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );

  Widget _buildFilterToggle() => LayoutBuilder(
    builder: (context, constraints) => Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context).withValues(alpha: .72),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          _filterButton('Approved', _DesignLibraryFilter.approved),
          _filterButton('Pending', _DesignLibraryFilter.pending),
        ],
      ),
    ),
  );

  Widget _filterButton(String label, _DesignLibraryFilter value) {
    final selected = _filter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryGrStart : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textFor(context),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
    children: [
      _buildChrome(),
      const SizedBox(height: 18),
      _buildUploadButton(),
      const SizedBox(height: 24),
      ArchitectSurface(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Your designs are temporarily unavailable. Please check your connection and try again.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.mutedFor(context), height: 1.4),
        ),
      ),
    ],
  );

  bool _matchesFilter(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final status = _normalizedStatus(doc.data()['status']);
    return _filter == _DesignLibraryFilter.approved
        ? status == 'approved'
        : status != 'approved' && status != 'rejected';
  }

  static String _normalizedStatus(Object? raw) {
    final status = (raw ?? 'pending').toString().trim().toLowerCase();
    if (status == 'draft' || status == 'submitted' || status == 'review') {
      return 'pending';
    }
    return status.isEmpty ? 'pending' : status;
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
<<<<<<< HEAD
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
=======
                          : FirestoreImage(
                              uri: url,
                              fit: BoxFit.cover,
                              placeholder: ColoredBox(
                                color: color.withValues(alpha: .12),
                                child: Icon(
                                  Icons.design_services_rounded,
                                  color: color,
                                  size: 42,
                                ),
                              ),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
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
<<<<<<< HEAD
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
=======
                  child: FirestoreImage(
                    uri: url,
                    fit: BoxFit.cover,
                    placeholder: const ColoredBox(
                      color: Color(0xFFEAF4EF),
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 48),
                      ),
                    ),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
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
<<<<<<< HEAD
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
=======
                  child: FirestoreImage(
                    uri: url,
                    fit: BoxFit.contain,
                    placeholder: const Icon(
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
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
  const _EmptyLibrary({
    this.title = 'Your design library is ready',
    this.detail =
        'Upload original designs from your profile. Their approval status will appear here automatically.',
  });

  final String title;
  final String detail;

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
            Text(
              title,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

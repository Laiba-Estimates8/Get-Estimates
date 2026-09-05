import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import '../../domain/design_upload.dart';
import 'architect_design_upload_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'architect_design_preview_page.dart';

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
  String _search = '';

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
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                FabricatorBottomNav.height + 40,
              ),
              children: [
                _buildChrome(),
                const SizedBox(height: 18),
                _buildFilterToggle(),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => setState(
                          () => _search = value.trim().toLowerCase(),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search designs...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: AppColors.surfaceFor(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide(
                              color: AppColors.borderFor(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildUploadButton(),
                  ],
                ),
                const SizedBox(height: 18),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  const Center(child: CircularProgressIndicator())
                else if (filtered.isEmpty && _search.isNotEmpty)
                  const _EmptyLibrary(
                    title: 'No matching designs',
                    detail: 'Try a different title or description.',
                  )
                else if (filtered.isEmpty)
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
                    childAspectRatio: 1,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: filtered.asMap().entries.map((entry) {
                      final index = entry.key;
                      final data = entry.value.data();
                      final status = _normalizedStatus(data['status']);
                      final title = (data['title'] ?? '').toString().trim();
                      final name = title.isNotEmpty
                          ? title
                          : (data['fileName'] ?? 'Untitled design').toString();
                      final documentId = entry.value.id;
                      final url = (data['assetUrl'] ?? '').toString();
                      return ArchitectDesignCard(
                        initial: DesignUploadDraft(
                          documentId: documentId,
                          title: name,
                          description:
                              (data['descriptionText'] ??
                                      data['description'] ??
                                      '')
                                  .toString(),
                          descriptionHtml: (data['descriptionHtml'] ?? '')
                              .toString(),
                          categoryId: (data['categoryId'] ?? 'main_gate')
                              .toString(),
                          subcategoryId:
                              (data['subCategoryId'] ?? '').toString().isEmpty
                              ? null
                              : data['subCategoryId'].toString(),
                          paths: {
                            (data['assetUrl'] ?? '').toString(),
                            ...(data['assetUrls'] as List? ?? [])
                                .whereType<String>(),
                          }.where((p) => p.isNotEmpty).toList(),
                          categoryTags: (data['categoryTags'] as List? ?? [])
                              .whereType<String>()
                              .toList(),
                          keywords: (data['tags'] as List? ?? [])
                              .whereType<String>()
                              .toList(),
                        ),
                        index: index,
                        name: name,
                        documentId: documentId,
                        status: status,
                        url: url,
                        imageUrls:
                            (data['assetUrls'] as List?)
                                ?.whereType<String>()
                                .toList() ??
                            const [],
                        description:
                            (data['description'] ??
                                    data['descriptionText'] ??
                                    '')
                                .toString(),
                        descriptionHtml: (data['descriptionHtml'] ?? '')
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
    title: 'My Designs',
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
          _filterButton('Pending', _DesignLibraryFilter.pending),
          _filterButton('Approved', _DesignLibraryFilter.approved),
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
    final data = doc.data();
    if (_search.isNotEmpty &&
        ![
          data['title'],
          data['fileName'],
          data['description'],
          data['descriptionText'],
        ].whereType<String>().join(' ').toLowerCase().contains(_search)) {
      return false;
    }
    final status = _normalizedStatus(data['status']);
    return _filter == _DesignLibraryFilter.approved
        ? status == 'approved'
        : status == 'pending';
  }

  static String _normalizedStatus(Object? raw) {
    final status = (raw ?? 'pending').toString().trim().toLowerCase();
    if (status == 'draft' || status == 'submitted' || status == 'review') {
      return 'pending';
    }
    return status.isEmpty ? 'pending' : status;
  }
}

class ArchitectDesignCard extends StatelessWidget {
  const ArchitectDesignCard({
    super.key,
    this.submitDesign,
    this.initial,
    required this.index,
    required this.name,
    required this.documentId,
    required this.status,
    required this.url,
    this.imageUrls = const [],
    required this.description,
    this.descriptionHtml = '',
    required this.createdAt,
  });

  final String name;
  final String documentId;
  final SubmitDesignUpload? submitDesign;
  final DesignUploadDraft? initial;
  final int index;
  final String status;
  final String url;
  final List<String> imageUrls;

  List<String> get _images => {url, ...imageUrls}
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList();
  final String description;
  final String descriptionHtml;
  final DateTime createdAt;

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final color = status == 'approved'
        ? const Color(0xFF2F8C62)
        : status == 'rejected'
        ? const Color(0xFFC34E54)
        : const Color(0xFFB77B23);
    return Semantics(
      label: 'Preview $name',
      button: true,
      child: Material(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
            MaterialPageRoute(
              builder: (_) => ArchitectDesignPreviewPage(
                title: name,
                description: description,
                descriptionHtml: descriptionHtml,
                imageUrls: images,
                status: status,
              ),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (images.isNotEmpty)
                FirestoreImage(
                  uri: images.first,
                  fit: BoxFit.cover,
                  placeholder: const Center(
                    child: Icon(Icons.image_outlined, size: 40),
                  ),
                )
              else
                const Center(child: Icon(Icons.image_outlined, size: 40)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black54,
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Material(
                  color: Colors.transparent,
                  child: IconButton(
                    tooltip: 'Design actions',
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
                    ),
                    onPressed: () => _actions(context),
                  ),
                ),
              ),
              Positioned(
                left: 10,
                bottom: 10,
                right: 10,
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (images.length > 1) ...[
                      const Spacer(),
                      const Icon(
                        Icons.collections_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${images.length}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _actions(BuildContext context) async {
    final editable = ['pending', 'draft', 'rejected'].contains(status);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            if (editable) ...[
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: const Color(0xFFEAF4EE),
                leading: const Icon(
                  Icons.edit_outlined,
                  color: Color(0xFF4F9672),
                ),
                title: const Text('Edit design'),
                subtitle: const Text('Photos, categories and all details'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: const Color(0xFFFFF1F1),
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFC34E54),
                ),
                title: const Text(
                  'Delete design',
                  style: TextStyle(color: Color(0xFFC34E54)),
                ),
                subtitle: const Text('Remove this design from your library'),
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
            ] else
              const Text(
                'This design has been approved. Contact support to request changes.',
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'edit') {
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (editorContext) => ArchitectDesignUploadPage(
            initial:
                initial ??
                DesignUploadDraft(
                  documentId: documentId,
                  title: name,
                  description: description,
                  descriptionHtml: descriptionHtml,
                  categoryId: 'main_gate',
                  paths: _images,
                ),
            submitDesign: submitDesign,
            onBack: () => Navigator.pop(editorContext),
            onUploaded: () => Navigator.pop(editorContext),
          ),
        ),
      );
    }
    if (action == 'delete' && context.mounted) await _delete(context);
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showArchitectDeleteSheet(
      context,
      title: 'Delete this design?',
      message: 'This removes the design from your approval queue and library.',
    );
    if (confirmed) {
      try {
        await ArchitectWorkspaceStore.instance.deleteDesign(documentId);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to delete this design. Please retry.'),
            ),
          );
        }
      }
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

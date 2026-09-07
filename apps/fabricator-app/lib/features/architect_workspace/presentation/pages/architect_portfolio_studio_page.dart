import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class ArchitectPortfolioStudioPage extends StatefulWidget {
  const ArchitectPortfolioStudioPage({
    super.key,
    required this.onBack,
    required this.onSectionSelected,
  });

  final VoidCallback onBack;
  final ValueChanged<String> onSectionSelected;

  @override
  State<ArchitectPortfolioStudioPage> createState() =>
      _ArchitectPortfolioStudioPageState();
}

class _ArchitectPortfolioStudioPageState
    extends State<ArchitectPortfolioStudioPage> {
  final store = ArchitectWorkspaceStore.instance;
  String _search = '';

  @override
  void initState() {
    super.initState();
    store.addListener(_refresh);
    store.load();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: store.portfolio.isEmpty
            ? ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  ArchitectWorkspaceChrome(
                    title: 'Portfolio',
                    selected: 'Portfolio',
                    onBack: widget.onBack,
                    onSectionSelected: widget.onSectionSelected,
                  ),
                  const SizedBox(height: 18),
                  ArchitectWorkspaceSearch(
                    hint: 'Search portfolio...',
                    onChanged: (value) =>
                        setState(() => _search = value.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 22),
                  const _PortfolioEmptyState(),
                ],
              )
            : ArchitectReveal(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                  children: [
                    ArchitectWorkspaceChrome(
                      title: 'Portfolio',
                      selected: 'Portfolio',
                      onBack: widget.onBack,
                      onSectionSelected: widget.onSectionSelected,
                    ),
                    const SizedBox(height: 18),
                    ArchitectWorkspaceSearch(
                      hint: 'Search portfolio...',
                      onChanged: (value) =>
                          setState(() => _search = value.trim().toLowerCase()),
                    ),
                    const SizedBox(height: 22),
                    ...store.portfolio
                        .asMap()
                        .entries
                        .where(
                          (entry) =>
                              '${entry.value.title} ${entry.value.detail} ${entry.value.fileName ?? ''}'
                                  .toLowerCase()
                                  .contains(_search),
                        )
                        .map<Widget>((entry) {
                          final index = entry.key;
                          final item = entry.value;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(14),
                              onTap: item.documentUrl == null
                                  ? null
                                  : () => _openPortfolio(context, item),
                              leading: const CircleAvatar(
                                radius: 26,
                                backgroundColor: Color(0xFFEAF4EF),
                                child: Icon(
                                  Icons.picture_as_pdf_rounded,
                                  color: Color(0xFF3F7F62),
                                ),
                              ),
                              title: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(
                                  item.fileName ?? 'Portfolio document',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _editPortfolio(index, item);
                                  }
                                  if (value == 'delete') {
                                    _deletePortfolio(index);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit portfolio'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete portfolio'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _openPortfolio(
    BuildContext context,
    ArchitectPortfolioItem item,
  ) async {
    final url = item.documentUrl;
    if (url == null || url.isEmpty) return;
    final fileName = (item.fileName ?? '').toLowerCase();
    if (fileName.endsWith('.pdf')) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _PortfolioPdfViewerPage(title: item.title, url: url),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.title),
        content: Text(
          '${item.fileName ?? 'Document'} is saved securely in your portfolio. '
          'For the best in-app homeowner preview, import this portfolio as a PDF.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _editPortfolio(int index, ArchitectPortfolioItem item) async {
    final title = await showArchitectEditorSheet(
      context,
      title: 'Edit portfolio title',
      label: 'Portfolio title',
      initialValue: item.title,
      hint: 'Give this portfolio a clear, memorable name',
      maxLines: 2,
    );
    if (title == null || title.trim().isEmpty) return;
    await store.updatePortfolio(
      index,
      ArchitectPortfolioItem(
        title: title,
        detail: item.detail,
        imagePath: item.imagePath,
        documentUrl: item.documentUrl,
        documentPath: item.documentPath,
        fileName: item.fileName,
      ),
    );
  }

  Future<void> _deletePortfolio(int index) async {
    final confirmed = await showArchitectDeleteSheet(
      context,
      title: 'Delete this portfolio?',
      message:
          'This removes the imported document from your portfolio studio and Firebase storage.',
    );
    if (confirmed) await store.deletePortfolio(index);
  }
}

class _PortfolioEmptyState extends StatelessWidget {
  const _PortfolioEmptyState();

  @override
  Widget build(BuildContext context) {
    return ArchitectSurface(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 30),
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: AppColors.primaryGrStart.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.picture_as_pdf_rounded,
              color: AppColors.primaryGrEnd,
              size: 36,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Your portfolio is ready for its first story',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Import a PDF from your profile to give homeowners a complete view of your work.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedFor(context), height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _PortfolioPdfViewerPage extends StatelessWidget {
  const _PortfolioPdfViewerPage({required this.title, required this.url});

  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: AppColors.pageBackground(context),
      ),
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: SfPdfViewer.network(
          url,
          canShowScrollHead: true,
          canShowScrollStatus: true,
          enableDoubleTapZooming: true,
        ),
      ),
    );
  }
}

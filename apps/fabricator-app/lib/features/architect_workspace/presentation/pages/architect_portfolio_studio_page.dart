import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class ArchitectPortfolioStudioPage extends StatefulWidget {
  const ArchitectPortfolioStudioPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<ArchitectPortfolioStudioPage> createState() =>
      _ArchitectPortfolioStudioPageState();
}

class _ArchitectPortfolioStudioPageState
    extends State<ArchitectPortfolioStudioPage> {
  final store = ArchitectWorkspaceStore.instance;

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
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to dashboard',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Portfolio studio'),
      ),
      body: store.portfolio.isEmpty
          ? const Center(
              child: Text(
                'Import your complete portfolio from the Architect Profile.',
              ),
            )
          : ArchitectReveal(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                children: [
                  const Text(
                    'Complete portfolio',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Your professional portfolio documents are presented here exactly as homeowners will open them.',
                    style: TextStyle(color: Colors.grey.shade600, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  ...store.portfolio.asMap().entries.map<Widget>((entry) {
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
                          style: const TextStyle(fontWeight: FontWeight.w800),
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
                            if (value == 'edit') _editPortfolio(index, item);
                            if (value == 'delete') _deletePortfolio(index);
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

class _PortfolioPdfViewerPage extends StatelessWidget {
  const _PortfolioPdfViewerPage({required this.title, required this.url});

  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: const Color(0xFFF1F6F3),
      ),
      body: SfPdfViewer.network(
        url,
        canShowScrollHead: true,
        canShowScrollStatus: true,
        enableDoubleTapZooming: true,
      ),
    );
  }
}

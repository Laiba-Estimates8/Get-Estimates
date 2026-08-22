import 'package:app/core/navigation/route_args.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

const _pdfGreen = Color(0xFF4F9672);
const _pdfInk = Color(0xFF17252B);

class HomeownerPortfolioPdfViewerPage extends StatefulWidget {
  const HomeownerPortfolioPdfViewerPage({super.key});

  @override
  State<HomeownerPortfolioPdfViewerPage> createState() =>
      _HomeownerPortfolioPdfViewerPageState();
}

class _HomeownerPortfolioPdfViewerPageState
    extends State<HomeownerPortfolioPdfViewerPage> {
  bool _loadFailed = false;
  String _failureMessage = 'This portfolio document could not be loaded.';

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final url = RouteArgs.string(args, 'documentUrl')?.trim() ?? '';
    final title =
        RouteArgs.string(args, 'documentTitle')?.trim().isNotEmpty == true
        ? RouteArgs.string(args, 'documentTitle')!.trim()
        : 'Portfolio document';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Close document',
          onPressed: () => Navigator.of(context).maybePop(),
          color: _pdfGreen,
          icon: const Icon(Icons.arrow_back_rounded, color: _pdfInk),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _pdfInk, fontWeight: FontWeight.w800),
        ),
      ),
      body: url.isEmpty
          ? _buildFailure('This portfolio document has no valid URL.')
          : _loadFailed
          ? _buildFailure(_failureMessage)
          : SfPdfViewer.network(
              url,
              canShowScrollHead: true,
              canShowScrollStatus: true,
              enableDoubleTapZooming: true,
              onDocumentLoadFailed: (details) {
                if (!mounted) return;
                setState(() {
                  _loadFailed = true;
                  _failureMessage = details.description.isNotEmpty
                      ? 'Unable to display this PDF. Please try again later.'
                      : _failureMessage;
                });
              },
            ),
    );
  }

  Widget _buildFailure(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF4EF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_outlined,
                color: _pdfGreen,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Portfolio unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _pdfInk,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF6C7C74), height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(false),
              style: FilledButton.styleFrom(
                backgroundColor: _pdfGreen,
                foregroundColor: Colors.white,
              ),
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}

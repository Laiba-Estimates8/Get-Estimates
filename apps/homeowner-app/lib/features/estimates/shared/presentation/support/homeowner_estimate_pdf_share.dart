import 'dart:async' show unawaited;

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Builds a PDF and opens the system share sheet. Does **not** save to My Estimates.
///
/// Shows a blocking progress dialog immediately so the user sees feedback before
/// slow image/PDF work finishes.
Future<void> homeOwnerShareEstimatePdf(
  BuildContext context, {
  required Future<Uint8List> Function() buildPdf,
  required String filename,
}) async {
  if (!context.mounted) return;

  final nav = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) => const PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Card(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF4C8F70)),
                    SizedBox(height: 16),
                    Text(
                      'Preparing PDF…',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  try {
    final bytes = await buildPdf();
    if (!context.mounted) return;
    if (nav.canPop()) nav.pop();

    final safeName = filename.trim().isEmpty
        ? 'estimate.pdf'
        : filename.endsWith('.pdf')
        ? filename
        : '$filename.pdf';

    await Printing.sharePdf(bytes: bytes, filename: safeName);
  } catch (e, st) {
    HomeownerLogger.repositoryWriteError(
      feature: 'estimates',
      route: 'estimate_pdf_share',
      operation: 'shareEstimatePdf',
      durationMs: 0,
      error: e,
      stackTrace: st,
      fields: <String, Object?>{'filename': filename},
    );
    if (!context.mounted) return;
    if (nav.canPop()) nav.pop();
    await AppMessagePopup.show(
      context,
      message: 'Could not prepare the PDF. Please try again.',
      isError: true,
    );
  }
}

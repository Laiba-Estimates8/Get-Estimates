import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

enum FabricatorBackTitleAlign { center, start, end }

class FabricatorBackTitleHeaderRow extends StatefulWidget {
  const FabricatorBackTitleHeaderRow({
    super.key,
    required this.data,
    required this.title,
    required this.onBack,
    this.titleAlign = FabricatorBackTitleAlign.center,
    this.foregroundColor,
    this.titleGap = 12,
  });

  final ResponsivePageData data;
  final String title;
  final VoidCallback onBack;
  final FabricatorBackTitleAlign titleAlign;
  final Color? foregroundColor;
  final double titleGap;

  static TextStyle titleStyle(
    ResponsivePageData data, {
    Color color = const Color(0xFF0A0A0A),
  }) {
    return TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: data.sp(28).clamp(22.0, 28.0),
      height: 1.0,
      color: color,
    );
  }

  @override
  State<FabricatorBackTitleHeaderRow> createState() =>
      _FabricatorBackTitleHeaderRowState();
}

class _FabricatorBackTitleHeaderRowState
    extends State<FabricatorBackTitleHeaderRow> {
  ResponsivePageData get data => widget.data;

  Widget _backButton(double backSize, Color resolvedForegroundColor) {
    return InkWell(
      onTap: widget.onBack,
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
        width: backSize,
        height: backSize,
        decoration: BoxDecoration(
          border: Border.all(color: resolvedForegroundColor),
          borderRadius: BorderRadius.circular(data.sr(10)),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: data.sr(13).clamp(11.0, 13.0),
          color: resolvedForegroundColor,
        ),
      ),
    );
  }

  Widget _titleText({
    required Color resolvedForegroundColor,
    required TextAlign textAlign,
    AlignmentGeometry fittedAlignment = Alignment.center,
  }) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: fittedAlignment,
      child: Text(
        widget.title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: FabricatorBackTitleHeaderRow.titleStyle(
          data,
          color: resolvedForegroundColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backSize = data.sr(27).clamp(24.0, 27.0);
    final showTitle = widget.title.trim().isNotEmpty;
    final resolvedForegroundColor =
        widget.foregroundColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1F1F39));
    final inlineBack = _backButton(backSize, resolvedForegroundColor);

    Widget content;

    if (!showTitle) {
      content = Align(alignment: Alignment.centerLeft, child: inlineBack);
    } else if (widget.titleAlign == FabricatorBackTitleAlign.center) {
      content = SizedBox(
        height: backSize,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            inlineBack,
            Expanded(
              child: Center(
                child: _titleText(
                  resolvedForegroundColor: resolvedForegroundColor,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            SizedBox(width: backSize),
          ],
        ),
      );
    } else {
      final titleAlignment = widget.titleAlign == FabricatorBackTitleAlign.end
          ? Alignment.centerRight
          : Alignment.centerLeft;
      final textAlign = widget.titleAlign == FabricatorBackTitleAlign.end
          ? TextAlign.right
          : TextAlign.left;

      content = SizedBox(
        height: backSize,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            inlineBack,
            SizedBox(width: data.sx(widget.titleGap)),
            Expanded(
              child: Align(
                alignment: titleAlignment,
                child: _titleText(
                  resolvedForegroundColor: resolvedForegroundColor,
                  textAlign: textAlign,
                  fittedAlignment: titleAlignment,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return content;
  }
}

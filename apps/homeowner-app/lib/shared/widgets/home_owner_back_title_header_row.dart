import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Horizontal placement of the page title relative to the back control.
enum HomeOwnerBackTitleAlign {
  /// Title centred on the screen row (back chip stays leading).
  center,

  /// Title sits after the back chip on the left.
  start,

  /// Title sits on the trailing edge of the row.
  end,
}

/// Shared back chip + page title row used across homeowner routes.
///
/// Title and back control share one row and are vertically centred together.
class HomeOwnerBackTitleHeaderRow extends StatelessWidget {
  const HomeOwnerBackTitleHeaderRow({
    super.key,
    required this.data,
    required this.title,
    required this.onBack,
    this.titleAlign = HomeOwnerBackTitleAlign.center,
    this.foregroundColor,
    this.titleGap = 12,
  });

  final ResponsivePageData data;
  final String title;
  final VoidCallback onBack;
  final HomeOwnerBackTitleAlign titleAlign;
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

  Widget _backButton(double backSize, Color resolvedForegroundColor) {
    return InkWell(
      onTap: onBack,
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
        title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: titleStyle(data, color: resolvedForegroundColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backSize = data.sr(27).clamp(24.0, 27.0);
    final showTitle = title.trim().isNotEmpty;
    final resolvedForegroundColor =
        foregroundColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1F1F39));

    if (!showTitle) {
      return Align(
        alignment: Alignment.centerLeft,
        child: _backButton(backSize, resolvedForegroundColor),
      );
    }

    if (titleAlign == HomeOwnerBackTitleAlign.center) {
      return SizedBox(
        height: backSize,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _backButton(backSize, resolvedForegroundColor),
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
    }

    final titleAlignment = titleAlign == HomeOwnerBackTitleAlign.end
        ? Alignment.centerRight
        : Alignment.centerLeft;
    final textAlign = titleAlign == HomeOwnerBackTitleAlign.end
        ? TextAlign.right
        : TextAlign.left;

    return SizedBox(
      height: backSize,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _backButton(backSize, resolvedForegroundColor),
          SizedBox(width: data.sx(titleGap)),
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
}

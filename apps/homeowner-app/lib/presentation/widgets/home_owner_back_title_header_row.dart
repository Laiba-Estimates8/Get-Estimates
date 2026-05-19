import 'package:app/presentation/widgets/responsive_page.dart';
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
    this.foregroundColor = const Color(0xFF1F1F39),
    this.titleGap = 12,
  });

  final ResponsivePageData data;
  final String title;
  final VoidCallback onBack;
  final HomeOwnerBackTitleAlign titleAlign;
  final Color foregroundColor;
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

  Color get _titleColor =>
      foregroundColor == Colors.white ? Colors.white : const Color(0xFF0A0A0A);

  Widget _backButton(double backSize) {
    return InkWell(
      onTap: onBack,
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
        width: backSize,
        height: backSize,
        decoration: BoxDecoration(
          border: Border.all(color: foregroundColor),
          borderRadius: BorderRadius.circular(data.sr(10)),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: data.sr(13).clamp(11.0, 13.0),
          color: foregroundColor,
        ),
      ),
    );
  }

  Widget _titleText({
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
        style: titleStyle(data, color: _titleColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backSize = data.sr(27).clamp(24.0, 27.0);
    final showTitle = title.trim().isNotEmpty;

    if (!showTitle) {
      return Align(
        alignment: Alignment.centerLeft,
        child: _backButton(backSize),
      );
    }

    if (titleAlign == HomeOwnerBackTitleAlign.center) {
      return SizedBox(
        height: backSize,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _backButton(backSize),
            Expanded(
              child: Center(child: _titleText(textAlign: TextAlign.center)),
            ),
            SizedBox(width: backSize),
          ],
        ),
      );
    }

    final titleAlignment = titleAlign == HomeOwnerBackTitleAlign.end
        ? Alignment.centerRight
        : Alignment.centerLeft;
    final textAlign =
        titleAlign == HomeOwnerBackTitleAlign.end ? TextAlign.right : TextAlign.left;

    return SizedBox(
      height: backSize,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _backButton(backSize),
          SizedBox(width: data.sx(titleGap)),
          Expanded(
            child: Align(
              alignment: titleAlignment,
              child: _titleText(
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

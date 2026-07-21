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
  final OverlayPortalController _overlayController = OverlayPortalController();
  final GlobalKey _backAnchorKey = GlobalKey();
  Offset? _fixedBackPosition;
  bool _captureScheduled = false;
  bool _visibilitySyncScheduled = false;
  bool _shouldShowOverlay = false;

  ResponsivePageData get data => widget.data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleBackPositionCapture();
  }

  @override
  void didUpdateWidget(covariant FabricatorBackTitleHeaderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_fixedBackPosition == null) {
      _scheduleBackPositionCapture();
    }
  }

  void _scheduleBackPositionCapture() {
    if (_captureScheduled || _fixedBackPosition != null) return;
    _captureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _captureScheduled = false;
      if (!mounted || _fixedBackPosition != null) return;
      final box =
          _backAnchorKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) {
        _scheduleBackPositionCapture();
        return;
      }
      setState(() => _fixedBackPosition = box.localToGlobal(Offset.zero));
      _scheduleOverlayVisibility(_routeIsVisible);
    });
  }

  bool get _routeIsVisible {
    final route = ModalRoute.of(context);
    return (route?.isCurrent ?? true) && TickerMode.valuesOf(context).enabled;
  }

  void _scheduleOverlayVisibility(bool shouldShow) {
    _shouldShowOverlay = shouldShow;
    if (_visibilitySyncScheduled) return;
    _visibilitySyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilitySyncScheduled = false;
      if (!mounted) return;
      if (_shouldShowOverlay && _fixedBackPosition != null) {
        if (!_overlayController.isShowing) _overlayController.show();
      } else if (_overlayController.isShowing) {
        _overlayController.hide();
      }
    });
  }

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

  Widget _overlayBackButton(
    double backSize,
    Color resolvedForegroundColor,
    Color backgroundColor,
  ) {
    return InkWell(
      onTap: widget.onBack,
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
        width: backSize,
        height: backSize,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(data.sr(10)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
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
    _scheduleOverlayVisibility(_routeIsVisible);
    final backSize = data.sr(27).clamp(24.0, 27.0);
    final showTitle = widget.title.trim().isNotEmpty;
    final resolvedForegroundColor =
        widget.foregroundColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1F1F39));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fixedForegroundColor = isDark
        ? Colors.white
        : const Color(0xFF1F1F39);
    final fixedBackgroundColor = isDark
        ? const Color(0xEE20252B)
        : const Color(0xF7FFFFFF);

    final inlineBack = _fixedBackPosition == null
        ? KeyedSubtree(
            key: _backAnchorKey,
            child: _backButton(backSize, resolvedForegroundColor),
          )
        : SizedBox(key: _backAnchorKey, width: backSize, height: backSize);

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

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (context) {
        final position = _fixedBackPosition;
        if (position == null) return const SizedBox.shrink();
        return Positioned(
          left: position.dx,
          top: position.dy,
          child: Material(
            color: Colors.transparent,
            child: _overlayBackButton(
              backSize,
              fixedForegroundColor,
              fixedBackgroundColor,
            ),
          ),
        );
      },
      child: content,
    );
  }
}

import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Anchored popup to pick an estimate row icon by stable id (tree-shake friendly).
Future<void> showEstimateFolderIconAnchorMenu({
  required BuildContext context,
  required ResponsivePageData data,
  required GlobalKey anchorKey,
  required String selectedId,
  required ValueChanged<String> onSelected,
}) async {
  final buttonContext = anchorKey.currentContext;
  if (buttonContext == null) return;

  final buttonRenderObject = buttonContext.findRenderObject();
  final overlayRenderObject = Overlay.of(context).context.findRenderObject();
  if (buttonRenderObject is! RenderBox || overlayRenderObject is! RenderBox) {
    return;
  }
  final buttonRenderBox = buttonRenderObject;
  final overlayRenderBox = overlayRenderObject;

  final buttonOffset = buttonRenderBox.localToGlobal(
    Offset.zero,
    ancestor: overlayRenderBox,
  );
  final buttonRect = buttonOffset & buttonRenderBox.size;

  final menuWidth = data.sx(220).clamp(200.0, 260.0);
  final menuHeight = data.sy(248).clamp(220.0, 280.0);
  final menuGap = data.sy(8).clamp(6.0, 10.0);
  final overlayWidth = overlayRenderBox.size.width;
  final menuLeft = buttonRect.left.clamp(
    data.sx(8),
    (overlayWidth - menuWidth - data.sx(8)).clamp(data.sx(8), overlayWidth),
  );
  final preferredTop = buttonRect.top - menuHeight - menuGap;
  final menuTop = preferredTop < data.sy(8)
      ? buttonRect.bottom + menuGap
      : preferredTop;

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Estimate list icon',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(dialogContext).pop(),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: menuLeft,
              top: menuTop,
              child: FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.06),
                    end: Offset.zero,
                  ).animate(curved),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      width: menuWidth,
                      constraints: BoxConstraints(minHeight: menuHeight),
                      padding: EdgeInsets.fromLTRB(
                        data.sx(12),
                        data.sy(10),
                        data.sx(12),
                        data.sy(10),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimate list icon',
                            style: TextStyle(
                              color: const Color(0xFF1F1F39),
                              fontSize: data.sp(13).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: data.sy(4)),
                          Text(
                            'Shown next to this estimate in My Estimates',
                            style: TextStyle(
                              color: const Color(0xFF6B7280),
                              fontSize: data.sp(11).clamp(10.0, 12.0),
                              height: 1.25,
                            ),
                          ),
                          SizedBox(height: data.sy(10)),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: EstimateFolderIcons.pickerOptions.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: data.sx(8),
                              mainAxisSpacing: data.sy(8),
                              childAspectRatio: 0.95,
                            ),
                            itemBuilder: (context, index) {
                              final opt = EstimateFolderIcons.pickerOptions[index];
                              final selected = opt.id == selectedId;
                              return InkWell(
                                borderRadius: BorderRadius.circular(data.sr(10)),
                                onTap: () {
                                  onSelected(opt.id);
                                  Navigator.of(dialogContext).pop();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  curve: Curves.easeOut,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(6),
                                    vertical: data.sy(6),
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFFE8EEEB)
                                        : const Color(0xFFF9FAFB),
                                    borderRadius:
                                        BorderRadius.circular(data.sr(10)),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFF4C8F70)
                                          : const Color(0xFFE5E7EB),
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        opt.icon,
                                        size: data.sr(22),
                                        color: const Color(0xFF4C8F70),
                                      ),
                                      SizedBox(height: data.sy(4)),
                                      Text(
                                        opt.shortLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: const Color(0xFF374151),
                                          fontSize:
                                              data.sp(11).clamp(10.0, 12.0),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(height: data.sy(2)),
                                      Text(
                                        opt.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color(0xFF6B7280),
                                          fontSize:
                                              data.sp(9).clamp(8.0, 10.0),
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

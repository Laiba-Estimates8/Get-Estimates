import 'package:go_router/go_router.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

String _normalizeProjectLabel(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return value.trim();
  return cleaned
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

/// My Projects list card — layout aligned with internal Figma (node 127-6777) /
/// Bid-on-Estimates card: title, customer, status pill, specs, tags, budget
/// footer, optional chat (Active only).
class FabricatorMyProjectCard extends StatelessWidget {
  const FabricatorMyProjectCard({
    super.key,
    required this.data,
    required this.item,
    required this.statusLabel,
    required this.showChat,
    this.compact = false,
    this.onCustomerAcceptedBid,
    this.onChatTap,
  });

  final ResponsivePageData data;
  final FabricatorShellProject item;
  final String statusLabel;
  final bool showChat;
  final bool compact;

  /// Pending projects from Bid on Estimates: wire to backend when customer accepts.
  final VoidCallback? onCustomerAcceptedBid;

  /// Opens the 1:1 bid thread for this listing. Required when [showChat] is true.
  final VoidCallback? onChatTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.surfaceFor(context);
    final border = AppColors.borderFor(context);
    final primaryText = isDark ? AppColors.darkText : const Color(0xFF4A5565);
    final secondaryText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF6A7282);
    final bodyText = isDark ? AppColors.darkText : const Color(0xFF364153);
    final divider = isDark ? AppColors.darkBorder : const Color(0xFFF3F4F6);
    final pad = compact ? data.sr(12) : data.sr(16);
    final titleSize = compact
        ? data.sp(14).clamp(13.0, 15.0)
        : data.sp(16).clamp(15.0, 16.0);
    final customerSize = compact
        ? data.sp(12).clamp(11.0, 13.0)
        : data.sp(14).clamp(13.0, 14.0);
    final budgetSize = compact
        ? data.sp(18).clamp(16.0, 20.0)
        : data.sp(30).clamp(20.0, 22.0);
    final customerLine =
        (item.customerName != null && item.customerName!.trim().isNotEmpty)
        ? item.customerName!.trim()
        : item.location;

    final statusStyle = _statusPillStyle(statusLabel);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: border, width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: titleSize,
                        fontWeight: FontWeight.w600,
                        height: 24 / 16,
                      ),
                    ),
                    SizedBox(height: data.sy(2)),
                    Text(
                      customerLine,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: customerSize,
                        fontWeight: FontWeight.w400,
                        height: 20 / 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(9),
                  vertical: data.sy(3),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(data.sr(8)),
                  border: Border.all(color: statusStyle.border, width: 0.7),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusStyle.foreground,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                    height: 16 / 12,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(compact ? 8 : 12)),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: data.sr(compact ? 14 : 16),
                      color: secondaryText,
                    ),
                    SizedBox(width: data.sx(8)),
                    Flexible(
                      child: Text(
                        _normalizeProjectLabel(item.windowsText),
                        style: TextStyle(
                          color: bodyText,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.straighten_rounded,
                      size: data.sr(compact ? 14 : 16),
                      color: secondaryText,
                    ),
                    SizedBox(width: data.sx(8)),
                    Flexible(
                      child: Text(
                        item.sizeText,
                        style: TextStyle(
                          color: bodyText,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.tags.isNotEmpty) ...[
            SizedBox(height: data.sy(10)),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  for (int i = 0; i < item.tags.length; i++) ...[
                    _FabricatorProjectTagChip(data: data, text: item.tags[i]),
                    if (i != item.tags.length - 1) SizedBox(width: data.sx(8)),
                  ],
                ],
              ),
            ),
          ],
          if (item.estimatesText.isNotEmpty) ...[
            SizedBox(height: data.sy(8)),
            Text(
              item.estimatesText,
              style: TextStyle(
                color: secondaryText,
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          SizedBox(height: data.sy(10)),
          Divider(height: 1, color: divider, thickness: 0.8),
          SizedBox(height: data.sy(10)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Budget',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      item.budgetText,
                      style: TextStyle(
                        color: const Color(0xFF00A63E),
                        fontSize: budgetSize,
                        fontWeight: FontWeight.w600,
                        height: 28 / 20,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: data.sr(12),
                        color: secondaryText,
                      ),
                      SizedBox(width: data.sx(4)),
                      Text(
                        item.postedAgoText ?? item.dateText,
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: data.sy(6)),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        final traceId = FabricatorLogger.traceId('shell-bid');
                        FabricatorLogger.activateTrace(traceId);
                        FabricatorLogger.uiAction(
                          'shell_project_view_bid',
                          <String, Object?>{
                            'traceId': traceId,
                            'feature': 'shell_projects',
                            'projectId': item.projectId,
                            'projectSource': item.source.name,
                            'readOnly': true,
                          },
                        );
                        context.pushNamed(
                          AppRouter.fabricatorViewSubmittedBid,
                          extra: SubmitBidRoutePayload(
                            projectId: item.projectId,
                            customerBudget: item.customerBudgetPkr,
                            projectTitle: item.title,
                            readOnly: true,
                            traceId: traceId,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(data.sr(8)),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(14),
                            vertical: data.sy(6),
                          ),
                          child: Text(
                            'View Bid',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                              fontWeight: FontWeight.w600,
                              height: 16 / 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (showChat && onChatTap != null) ...[
                SizedBox(width: data.sx(12)),
                InkWell(
                  onTap: onChatTap,
                  borderRadius: BorderRadius.circular(data.sr(111)),
                  child: Container(
                    width: data.sr(compact ? 42 : 47),
                    height: data.sr(compact ? 42 : 47),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGrGradient,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(data.sr(11)),
                        topRight: Radius.circular(data.sr(111)),
                        bottomLeft: Radius.circular(data.sr(111)),
                        bottomRight: Radius.circular(data.sr(111)),
                      ),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/images/ChatIcon.svg',
                        width: data.sr(compact ? 20 : 24),
                        height: data.sr(compact ? 20 : 24),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (onCustomerAcceptedBid != null) ...[
            SizedBox(height: data.sy(10)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onCustomerAcceptedBid,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Customer accepted bid',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  _StatusPillStyle _statusPillStyle(String label) {
    final key = label.trim().toLowerCase();
    if (key.contains('active') || key.contains('accepted')) {
      return const _StatusPillStyle(
        border: Color(0xFF4C8F70),
        foreground: Color(0xFF4C8F70),
      );
    }
    if (key.contains('reject')) {
      return const _StatusPillStyle(
        border: Color(0xFFDC2626),
        foreground: Color(0xFFDC2626),
      );
    }
    return const _StatusPillStyle(
      border: Color(0xFFE17100),
      foreground: Color(0xFFE17100),
    );
  }
}

class _StatusPillStyle {
  const _StatusPillStyle({required this.border, required this.foreground});

  final Color border;
  final Color foreground;
}

class _FabricatorProjectTagChip extends StatelessWidget {
  const _FabricatorProjectTagChip({required this.data, required this.text});

  final ResponsivePageData data;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(21).clamp(20.0, 22.0),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(9),
        vertical: data.sy(2),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(8)),
      ),
      child: Center(
        child: Text(
          _normalizeProjectLabel(text),
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w500,
            height: 16 / 12,
          ),
        ),
      ),
    );
  }
}

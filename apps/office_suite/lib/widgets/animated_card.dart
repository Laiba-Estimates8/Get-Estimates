import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:office_suite/theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HoverCard — floating white card with lift animation on hover
// ─────────────────────────────────────────────────────────────────────────────

class HoverCard extends StatefulWidget {
  const HoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: widget.color ?? AppColors.cardSurface,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: _hovered ? AppShadow.cardHover : AppShadow.card,
          ),
          transform: _hovered
              ? (Matrix4.identity()..scaleByDouble(1.015, 1.015, 1.015, 1.0))
              : Matrix4.identity(),
          transformAlignment: Alignment.center,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TrendBadge — coloured pill showing ↑/↓ and a percentage label
// ─────────────────────────────────────────────────────────────────────────────

class TrendBadge extends StatelessWidget {
  const TrendBadge({super.key, required this.label, required this.isUp});

  final String label;
  final bool isUp;

  @override
  Widget build(BuildContext context) {
    final color = isUp ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SparklinePainter — draws a mini wave line from a list of normalised values
// ─────────────────────────────────────────────────────────────────────────────

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.color, required this.points});
  final Color color;
  final List<double> points; // values 0.0 – 1.0

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = size.height * (1.0 - points[i]);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = size.width * (i - 1) / (points.length - 1);
        final prevY = size.height * (1.0 - points[i - 1]);
        final cpX = (prevX + x) / 2;
        path.cubicTo(cpX, prevY, cpX, y, x, y);
        fillPath.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.color != color || old.points != points;
}

// ─────────────────────────────────────────────────────────────────────────────
// AnimatedStatCard — primary KPI card matching the reference design
//   icon box  |  label
//             |  animated value   [trend badge]
//   ───────────────────────────
//   mini sparkline
// ─────────────────────────────────────────────────────────────────────────────

class AnimatedStatCard extends StatelessWidget {
  const AnimatedStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.trend,
    this.trendUp,
    this.sparkPoints,
    this.onTap,
    this.dense = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  /// e.g. "+3.2%", "+5". When provided, TrendBadge is shown.
  final String? trend;

  /// true = green ↑,  false = red ↓. Required when [trend] is set.
  final bool? trendUp;

  /// 6–10 normalised (0–1) data points for the sparkline.
  final List<double>? sparkPoints;

  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final spark = sparkPoints;
    return HoverCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Top section ──
          Padding(
            padding: EdgeInsets.fromLTRB(
              dense ? 12 : 18,
              dense ? 12 : 18,
              dense ? 12 : 18,
              dense ? 8 : 12,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon box
                Container(
                  width: dense ? 38 : 48,
                  height: dense ? 38 : 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: dense ? 18 : 22),
                ),
                SizedBox(width: dense ? 10 : 14),
                // Label + value + trend
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: dense ? 11 : null,
                        ),
                      ),
                      SizedBox(height: dense ? 2 : 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: _CounterText(
                              value: value,
                              color: color,
                              dense: dense,
                            ),
                          ),
                          if (trend != null && trendUp != null) ...[
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: TrendBadge(label: trend!, isUp: trendUp!),
                            ),
                          ],
                        ],
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: dense ? 2 : 3),
                        Text(
                          subtitle!,
                          style: AppText.label.copyWith(
                            color: AppColors.textHint,
                            fontSize: dense ? 10 : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (spark != null && spark.isNotEmpty)
            SizedBox(
              height: dense ? 24 : 40,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
                child: CustomPaint(
                  painter: _SparklinePainter(color: color, points: spark),
                ),
              ),
            )
          else
            SizedBox(height: dense ? 8 : 12),
        ],
      ),
    );
  }
}

// Animated counter text  0 → value
class _CounterText extends StatefulWidget {
  const _CounterText({
    required this.value,
    required this.color,
    this.dense = false,
  });
  final String value;
  final Color color;
  final bool dense;

  @override
  State<_CounterText> createState() => _CounterTextState();
}

class _CounterTextState extends State<_CounterText>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  int? _parsedInt;

  @override
  void initState() {
    super.initState();
    _parsedInt = int.tryParse(widget.value);
    _ctrl = AnimationController(vsync: this, duration: AppDuration.slow);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    if (_parsedInt != null) _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tiny = MediaQuery.of(context).size.width < 430;
    final style = TextStyle(
      fontSize: widget.dense ? 13 : (tiny ? 18 : 28),
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      height: 1.1,
    );

    if (_parsedInt == null) {
      return Text(
        widget.value,
        style: style,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    return AnimatedBuilder(
      animation: _anim,
      builder: (BuildContext context, _) => Text(
        '${(_anim.value * _parsedInt!).round()}',
        style: style,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DashboardAlertCard — compact notification / quick-access card
// (matches the top row in the reference: Notification, Message, Calendar)
// ─────────────────────────────────────────────────────────────────────────────

class DashboardAlertCard extends StatefulWidget {
  const DashboardAlertCard({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    this.count,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final int? count;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  State<DashboardAlertCard> createState() => _DashboardAlertCardState();
}

class _DashboardAlertCardState extends State<DashboardAlertCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: _hovered
                ? widget.color.withValues(alpha: 0.1)
                : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _hovered ? AppShadow.cardHover : AppShadow.card,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.icon, color: widget.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.label,
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (widget.count != null)
                      Text(
                        '${widget.count} unread',
                        style: AppText.bodySmall.copyWith(
                          color: widget.color,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else if (widget.subtitle != null)
                      Text(widget.subtitle!, style: AppText.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// QuickActionCard — solid-colour CTA card (e.g. "Create New Lead")
// ─────────────────────────────────────────────────────────────────────────────

class QuickActionCard extends StatefulWidget {
  const QuickActionCard({
    super.key,
    required this.label,
    required this.icon,
    this.color = AppColors.primary,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  State<QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<QuickActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = _hovered
        ? Color.lerp(widget.color, Colors.black, 0.08)!
        : widget.color;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.35),
                blurRadius: _hovered ? 18 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// KpiProgressCard — white card containing a title + labelled progress bars
// ─────────────────────────────────────────────────────────────────────────────

class KpiProgressCard extends StatelessWidget {
  const KpiProgressCard({
    super.key,
    required this.title,
    required this.rows,
    this.icon,
    this.color = AppColors.primary,
  });

  final String title;
  final List<KpiProgressRow> rows;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return HoverCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
              ],
              Text(
                title,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...rows.map((r) => _ProgressRow(row: r)),
        ],
      ),
    );
  }
}

class KpiProgressRow {
  const KpiProgressRow({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    this.valueLabel,
  });
  final String label;
  final int value;
  final int max;
  final Color color;
  final String? valueLabel;
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.row});
  final KpiProgressRow row;

  @override
  Widget build(BuildContext context) {
    final pct = row.max > 0 ? (row.value / row.max).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                row.label,
                style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w500),
              ),
              Text(
                row.valueLabel ?? '${row.value}',
                style: AppText.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: row.color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(row.color),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MiniStatChip — tiny inline stat pill (value + label)
// ─────────────────────────────────────────────────────────────────────────────

class MiniStatChip extends StatelessWidget {
  const MiniStatChip({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: AppText.label.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AppStatusBadge — coloured pill for statuses
// ─────────────────────────────────────────────────────────────────────────────

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: AppText.label.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AppSectionHeader — section title + optional trailing action
// ─────────────────────────────────────────────────────────────────────────────

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.bodySmall),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FadeSlideIn — entry animation wrapper
// ─────────────────────────────────────────────────────────────────────────────

enum FadeSlideDir { up, right, left }

class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.direction = FadeSlideDir.up,
  });

  final Widget child;
  final Duration delay;
  final FadeSlideDir direction;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: AppDuration.slow);
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    final offset = switch (widget.direction) {
      FadeSlideDir.up => const Offset(0, 0.12),
      FadeSlideDir.right => const Offset(-0.12, 0),
      FadeSlideDir.left => const Offset(0.12, 0),
    };
    _slide = Tween(
      begin: offset,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HoverListTile — sidebar/list item with highlight on hover
// ─────────────────────────────────────────────────────────────────────────────

class HoverListTile extends StatefulWidget {
  const HoverListTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isSelected = false,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  State<HoverListTile> createState() => _HoverListTileState();
}

class _HoverListTileState extends State<HoverListTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered || widget.isSelected;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            dense: true,
            leading: widget.leading,
            title: Text(
              widget.title,
              style: AppText.body.copyWith(
                fontWeight: widget.isSelected
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: widget.isSelected
                    ? AppColors.primary
                    : AppColors.textPrimary,
              ),
            ),
            subtitle: widget.subtitle != null
                ? Text(widget.subtitle!, style: AppText.bodySmall)
                : null,
            trailing: widget.trailing,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SectionCard — white card with a title row + body content
// ─────────────────────────────────────────────────────────────────────────────

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.color = AppColors.primary,
    this.action,
    this.padding = const EdgeInsets.all(20),
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final Color color;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return HoverCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                ?action,
              ],
            ),
          ),
          const SizedBox(height: 4),
          Divider(height: 20, color: AppColors.border.withValues(alpha: 0.5)),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DonutGauge — simple circular progress indicator with label
// ─────────────────────────────────────────────────────────────────────────────

class DonutGauge extends StatelessWidget {
  const DonutGauge({
    super.key,
    required this.value,
    required this.color,
    required this.label,
    this.size = 80,
    this.strokeWidth = 9,
  });

  final double value; // 0.0 – 1.0
  final Color color;
  final String label;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutPainter(
              value: value,
              color: color,
              background: AppColors.border,
              strokeWidth: strokeWidth,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: size * 0.18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.value,
    required this.color,
    required this.background,
    required this.strokeWidth,
  });
  final double value;
  final Color color;
  final Color background;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final arc = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );

    final bgPaint = Paint()
      ..color = background
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arc, -math.pi / 2, 2 * math.pi, false, bgPaint);
    if (value > 0) {
      canvas.drawArc(
        arc,
        -math.pi / 2,
        2 * math.pi * value.clamp(0, 1),
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.value != value || old.color != color;
}

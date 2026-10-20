import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

const layoutGreen = AppColors.primaryGrEnd;
const _champagne = Color(0xFFE3CF9C);

Duration layoutMotion(BuildContext context, [int milliseconds = 320]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Presentation-only styling, scoped to the layout planning journey.
class LayoutDesignTheme extends StatelessWidget {
  const LayoutDesignTheme({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final dark = base.brightness == Brightness.dark;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: base.colorScheme.outlineVariant),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          primary: dark ? AppColors.primaryGrStart : layoutGreen,
          onPrimary: Colors.white,
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: dark ? AppColors.darkSurface : AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(
              color: AppColors.primaryGrStart,
              width: 1.6,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: layoutGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 54),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            shape: shape,
            textStyle: base.textTheme.labelLarge?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            shape: shape,
            side: BorderSide(color: base.colorScheme.outlineVariant),
          ),
        ),
        cardTheme: base.cardTheme.copyWith(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: base.colorScheme.outlineVariant.withValues(alpha: .6),
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

class LayoutEntrance extends StatelessWidget {
  const LayoutEntrance({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: layoutMotion(context, 480),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (_, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - value)),
        child: child,
      ),
    ),
  );
}

class LayoutHero extends StatelessWidget {
  const LayoutHero({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.compact = false,
    super.key,
  });
  final String eyebrow, title, subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF173D31), layoutGreen],
      ),
      border: Border.all(color: _champagne.withValues(alpha: .3)),
      boxShadow: [
        BoxShadow(
          color: layoutGreen.withValues(alpha: .16),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: layoutMotion(context, 900),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) =>
                  CustomPaint(painter: _PlanArtwork(value)),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(compact ? 22 : 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  const Icon(
                    Icons.architecture_rounded,
                    color: _champagne,
                    size: 19,
                  ),
                  Text(
                    eyebrow.toUpperCase(),
                    style: const TextStyle(
                      color: _champagne,
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 14 : 24),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontSize: compact ? 24 : 30,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFFE0EAE3),
                  height: 1.5,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Decorative architectural motif. Never presented as a generated customer plan.
class _PlanArtwork extends CustomPainter {
  _PlanArtwork(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .035)
      ..strokeWidth = .6;
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas.translate(size.width - 145, -20);
    canvas.rotate(.22);
    final plan = Path()
      ..addRect(const Rect.fromLTWH(0, 0, 190, 230))
      ..moveTo(70, 0)
      ..lineTo(70, 90)
      ..lineTo(190, 90)
      ..moveTo(0, 145)
      ..lineTo(120, 145)
      ..lineTo(120, 230)
      ..moveTo(70, 45)
      ..lineTo(190, 45)
      ..addRect(const Rect.fromLTWH(12, 18, 42, 58))
      ..addRect(const Rect.fromLTWH(18, 174, 58, 30))
      ..addOval(const Rect.fromLTWH(90, 103, 30, 28));
    final pen = Paint()
      ..color = _champagne.withValues(alpha: .10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in plan.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), pen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlanArtwork oldDelegate) =>
      oldDelegate.progress != progress;
}

class LayoutStepHeader extends StatelessWidget {
  const LayoutStepHeader({required this.step, required this.saved, super.key});
  final int step;
  final bool saved;
  static const labels = ['Your plot', 'Your spaces', 'Inspiration', 'Review'];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: List.generate(
          4,
          (index) => Expanded(
            child: Semantics(
              label: '${labels[index]}, step ${index + 1} of 4',
              selected: step == index,
              child: Padding(
                padding: EdgeInsets.only(right: index == 3 ? 0 : 8),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: layoutMotion(context),
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: index <= step
                            ? AppColors.primaryGrStart
                            : Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      labels[index],
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: index == step
                            ? FontWeight.w800
                            : FontWeight.w400,
                        color: index == step
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(
            saved ? Icons.check_circle_outline : Icons.lock_outline_rounded,
            size: 14,
            color: Theme.of(context).colorScheme.primary,
          ),
          Text(
            'Step ${step + 1} of 4 · ${saved ? 'Draft saved on this device' : 'Your draft, on this device'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ],
  );
}

class LayoutSection extends StatelessWidget {
  const LayoutSection({
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LayoutIcon(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 12),
            Text(
              subtitle!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(height: 1.5),
            ),
          ],
          const SizedBox(height: 20),
          child,
        ],
      ),
    ),
  );
}

class LayoutIcon extends StatelessWidget {
  const LayoutIcon({required this.icon, super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: AppColors.primaryGrStart.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
  );
}

class LayoutBadge extends StatelessWidget {
  const LayoutBadge({required this.label, super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.primaryGrStart.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

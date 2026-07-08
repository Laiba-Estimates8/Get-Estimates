import 'package:flutter/material.dart';
import 'package:office_suite/theme/breakpoints.dart';

class ResponsiveActionBar extends StatelessWidget {
  const ResponsiveActionBar({
    super.key,
    required this.children,
    this.spacing = 10,
    this.runSpacing = 10,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final compact = AppBreakpoints.isCompact(context);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children:
            children
                .map(
                  (w) => Padding(
                    padding: EdgeInsets.only(bottom: runSpacing),
                    child: w,
                  ),
                )
                .toList()
              ..removeLast(),
      );
    }
    return Wrap(spacing: spacing, runSpacing: runSpacing, children: children);
  }
}

class ResponsiveStatsRow extends StatelessWidget {
  const ResponsiveStatsRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = adaptiveColumns(
      context,
      compact: 1,
      medium: 2,
      expanded: children.length >= 4 ? 4 : children.length,
    );
    if (columns <= 1) {
      return Column(
        children:
            children
                .map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: c,
                  ),
                )
                .toList()
              ..removeLast(),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final cardWidth =
        (width - (adaptivePagePadding(context) * 2) - ((columns - 1) * 12)) /
        columns;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: children
          .map(
            (c) =>
                SizedBox(width: cardWidth.clamp(220, 420).toDouble(), child: c),
          )
          .toList(),
    );
  }
}

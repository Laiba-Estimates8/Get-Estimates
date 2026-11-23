import 'fabricator_glass_panel.dart';

import 'dart:math' as math;

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/fabricator_business_overview.dart';

class FabricatorBusinessOverviewCard extends StatelessWidget {
  const FabricatorBusinessOverviewCard({
    super.key,
    required this.overview,
    required this.period,
    required this.metric,
    required this.onPeriodChanged,
    required this.onMetricChanged,
    this.loading = false,
    this.signedOut = false,
    this.hasError = false,
    this.onRetry,
    this.onSignIn,
  });
  final FabricatorBusinessOverview overview;
  final FabricatorOverviewPeriod period;
  final FabricatorOverviewMetric metric;
  final ValueChanged<FabricatorOverviewPeriod> onPeriodChanged;
  final ValueChanged<FabricatorOverviewMetric> onMetricChanged;
  final bool loading, signedOut, hasError;
  final VoidCallback? onRetry, onSignIn;

  @override
  Widget build(BuildContext context) {
    final unavailable = signedOut || loading || hasError;
    return FabricatorGlassPanel(
      key: const ValueKey('fabricator-business-overview'),
      padding: const EdgeInsets.all(18),
      radius: 24,
      tone: FabricatorGlassTone.deep,
      blur: true,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppColors.darkText),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Business overview',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final value in FabricatorOverviewPeriod.values)
                  _Choice(
                    label: switch (value) {
                      FabricatorOverviewPeriod.today => 'Today',
                      FabricatorOverviewPeriod.week => 'Week',
                      FabricatorOverviewPeriod.month => 'Month',
                      FabricatorOverviewPeriod.year => 'Year',
                    },
                    selected: value == period,
                    onTap: () => onPeriodChanged(value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final value in FabricatorOverviewMetric.values)
                  Expanded(
                    child: InkWell(
                      onTap: () => onMetricChanged(value),
                      borderRadius: BorderRadius.circular(8),
                      child: Semantics(
                        selected: value == metric,
                        button: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: value == metric
                                    ? AppColors.primaryGrStart
                                    : AppColors.darkBorder,
                                width: value == metric ? 3 : 1,
                              ),
                            ),
                          ),
                          child: Text(
                            value == FabricatorOverviewMetric.bids
                                ? 'Bids'
                                : 'Jobs',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: value == metric
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: value == metric
                                  ? AppColors.darkText
                                  : AppColors.darkMutedText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  unavailable ? '—' : '${overview.chartTotal}',
                  style: const TextStyle(
                    color: AppColors.darkText,
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    metric == FabricatorOverviewMetric.bids
                        ? 'Bids submitted'
                        : 'Accepted bids',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.darkMutedText,
                    ),
                  ),
                ),
                const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.primaryGrStart,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (unavailable)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 126),
                child: Center(
                  child: loading && !signedOut
                      ? const CircularProgressIndicator(
                          color: AppColors.primaryGrStart,
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              signedOut
                                  ? 'Log in to see your business stats'
                                  : 'Could not refresh business stats',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.darkMutedText,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: signedOut ? onSignIn : onRetry,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.darkText,
                              ),
                              child: Text(signedOut ? 'Log in' : 'Try again'),
                            ),
                          ],
                        ),
                ),
              )
            else ...[
              _Bars(buckets: overview.buckets),
              if (overview.chartTotal == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No activity in this period',
                    style: TextStyle(
                      color: AppColors.darkMutedText,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 14),
            const Divider(color: AppColors.darkBorder, height: 1),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final children = [
                  _Summary(
                    label: 'Bids',
                    value: unavailable ? '—' : '${overview.submittedBids}',
                    accent: const Color(0xFF6FCBFF),
                    graphic: const Icon(
                      Icons.bar_chart_rounded,
                      color: Color(0xFF6FCBFF),
                      size: 28,
                    ),
                  ),
                  _Summary(
                    label: 'Accepted',
                    value: unavailable ? '—' : '${overview.activeJobs}',
                    accent: const Color(0xFFFFCF70),
                    graphic: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        value: unavailable || overview.submittedBids == 0
                            ? 0
                            : overview.activeJobs / overview.submittedBids,
                        backgroundColor: const Color(0xFF8F713D),
                        color: const Color(0xFFFFCF70),
                      ),
                    ),
                  ),
                  _Summary(
                    label: 'Pending',
                    value: unavailable ? '—' : '${overview.pendingBids}',
                    accent: const Color(0xFFC8A4FF),
                    graphic: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFFC8A4FF),
                      size: 26,
                    ),
                  ),
                ];
                return constraints.maxWidth < 260 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.3
                    ? Wrap(
                        spacing: 24,
                        runSpacing: 12,
                        children: [
                          for (final child in children)
                            SizedBox(width: 100, child: child),
                        ],
                      )
                    : Row(
                        children: [
                          for (final child in children) Expanded(child: child),
                        ],
                      );
              },
            ),
            const SizedBox(height: 12),
            Text(
              metric == FabricatorOverviewMetric.jobs
                  ? 'Accepted bids grouped by submission date'
                  : 'Activity by submission date',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.darkMutedText,
              ),
            ),
            if (!unavailable && overview.undatedBids > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${overview.undatedBids} bids without dates excluded',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.darkMutedText,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.surface,
                    AppColors.surface.withValues(alpha: .86),
                  ],
                )
              : null,
          color: selected ? null : Colors.white.withValues(alpha: .035),
          border: Border.all(
            color: Colors.white.withValues(alpha: selected ? .85 : .08),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryGrStart.withValues(alpha: .16),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected ? AppColors.text : AppColors.darkMutedText,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    ),
  );
}

class _Bars extends StatelessWidget {
  const _Bars({required this.buckets});
  final List<FabricatorOverviewBucket> buckets;
  @override
  Widget build(BuildContext context) {
    final peak = buckets.fold<int>(1, (n, bucket) => math.max(n, bucket.count));
    return Semantics(
      label:
          'Activity chart. ${buckets.map((b) => "${b.label}: ${b.count}").join(", ")}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < buckets.length; i++)
                    Expanded(
                      child: Tooltip(
                        message: '${buckets[i].label}: ${buckets[i].count}',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (buckets[i].count > 0)
                                Text(
                                  '${buckets[i].count}',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.darkMutedText,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                height: buckets[i].count == 0
                                    ? 2
                                    : 88 * buckets[i].count / peak,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: buckets[i].count == 0
                                      ? AppColors.darkBorder
                                      : null,
                                  gradient: buckets[i].count == 0
                                      ? null
                                      : AppColors.primaryGrGradient,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  border: buckets[i].count == 0
                                      ? null
                                      : Border.all(
                                          color: Colors.white.withValues(
                                            alpha: .16,
                                          ),
                                          width: .6,
                                        ),
                                  boxShadow: buckets[i].count == 0
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: AppColors.primaryGrStart
                                                .withValues(alpha: .16),
                                            blurRadius: 8,
                                          ),
                                        ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final bucket in buckets)
                  Expanded(
                    child: Text(
                      bucket.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.darkMutedText,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.value,
    required this.graphic,
    required this.accent,
  });
  final String label, value;
  final Widget graphic;
  final Color accent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 3),
            graphic,
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.darkMutedText),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/responsive_page.dart';

/// Shared entrance motion for the architect workspace. The movement is subtle
/// and consistent so every tool feels like part of the same premium product.
class ArchitectReveal extends StatelessWidget {
  const ArchitectReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 620),
    this.distance = 18,
  });

  final Widget child;
  final Duration duration;
  final double distance;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: duration,
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, distance * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Shared page chrome for architect tools. Keeping this in one place makes
/// portfolio, projects, settings, rates, and design tools feel like the same
/// product as the fabricator workspace while their content remains role-specific.
class ArchitectPageHeader extends StatelessWidget {
  const ArchitectPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.action,
    this.centerTitle = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? action;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final text = AppColors.textFor(context);
    final muted = AppColors.mutedFor(context);
    final data = _architectResponsiveData(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (centerTitle && onBack != null)
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _ArchitectBackButton(onTap: onBack!),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 58),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: FabricatorBackTitleHeaderRow.titleStyle(
                      data,
                      color: text,
                    ),
                  ),
                ),
                if (action != null)
                  Align(alignment: Alignment.centerRight, child: action!),
              ],
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: onBack == null
                    ? Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FabricatorBackTitleHeaderRow.titleStyle(
                          data,
                          color: text,
                        ),
                      )
                    : FabricatorBackTitleHeaderRow(
                        data: data,
                        title: title,
                        onBack: onBack!,
                        titleAlign: FabricatorBackTitleAlign.start,
                        foregroundColor: text,
                      ),
              ),
              if (action != null) ...[const SizedBox(width: 12), action!],
            ],
          ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            textAlign: centerTitle ? TextAlign.center : TextAlign.start,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 13, height: 1.25),
          ),
        ],
      ],
    );
  }
}

ResponsivePageData _architectResponsiveData(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final padding = MediaQuery.paddingOf(context);
  return ResponsivePageData(
    width: size.width,
    height: size.height,
    scaleX: size.width / 375,
    scaleY: size.height / 812,
    topOffset: padding.top,
    bottomOffset: padding.bottom,
  );
}

class _ArchitectBackButton extends StatelessWidget {
  const _ArchitectBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceFor(context),
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: const Color(0x220F172A),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: const SizedBox(
          width: 46,
          height: 46,
          child: Icon(Icons.arrow_back_rounded),
        ),
      ),
    );
  }
}

class ArchitectSurface extends StatelessWidget {
  const ArchitectSurface({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(18),
        child: child,
      ),
    );
  }
}

/// Shared section chrome for the architect's work areas. It mirrors the
/// homeowner saved/designs layout while keeping the labels role-specific.
class ArchitectWorkspaceChrome extends StatelessWidget {
  const ArchitectWorkspaceChrome({
    super.key,
    required this.title,
    required this.selected,
    required this.onBack,
    required this.onSectionSelected,
    this.showBack = true,
    this.sectionLabels = const ['My Leads', 'My Designs', 'Portfolio'],
  });

  final String title;
  final String selected;
  final VoidCallback onBack;
  final ValueChanged<String> onSectionSelected;
  final bool showBack;
  final List<String> sectionLabels;

  @override
  Widget build(BuildContext context) {
    final data = _architectResponsiveData(context);
    final labels = sectionLabels;
    return Column(
      children: [
        SizedBox(
          height: data.sr(54),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (showBack)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: AppColors.surfaceFor(context),
                    shape: const CircleBorder(),
                    elevation: 1,
                    shadowColor: const Color(0x220F172A),
                    child: InkWell(
                      onTap: onBack,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: data.sr(46),
                        height: data.sr(46),
                        child: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                  ),
                ),
              Text(
                title,
                style: TextStyle(
                  color: AppColors.textFor(context),
                  fontSize: data.sr(27),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceFor(context).withValues(alpha: .72),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                for (final label in labels)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onSectionSelected(label),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          color: selected == label
                              ? AppColors.primaryGrStart
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected == label
                                ? Colors.white
                                : AppColors.textFor(context),
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class ArchitectWorkspaceSearch extends StatelessWidget {
  const ArchitectWorkspaceSearch({
    super.key,
    required this.hint,
    this.onChanged,
  });

  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded, size: 28),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
          hintStyle: TextStyle(color: AppColors.mutedFor(context)),
        ),
      ),
    );
  }
}

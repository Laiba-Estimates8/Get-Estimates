import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

@immutable
class HomeOwnerSavedDesignItem {
  const HomeOwnerSavedDesignItem({
    required this.designId,
    required this.title,
    this.previewImageUrl = '',
    this.productId,
  });

  final String designId;
  final String title;
  final String previewImageUrl;
  final String? productId;
}

@immutable
class HomeOwnerSavedAssetItem {
  const HomeOwnerSavedAssetItem({
    required this.productId,
    required this.title,
    this.subtitle = '',
    this.previewImageUrl = '',
    this.remainingLabel,
  });

  final String productId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final String? remainingLabel;
}

class HomeOwnerSavedDesignGrid extends StatelessWidget {
  const HomeOwnerSavedDesignGrid({
    super.key,
    required this.data,
    required this.items,
    required this.onItemTap,
    this.onFavoriteTap,
    this.padding = EdgeInsets.zero,
    this.horizontal = false,
  });

  final ResponsivePageData data;
  final List<HomeOwnerSavedDesignItem> items;
  final ValueChanged<HomeOwnerSavedDesignItem> onItemTap;
  final ValueChanged<HomeOwnerSavedDesignItem>? onFavoriteTap;
  final EdgeInsetsGeometry padding;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      return _HorizontalPreviewStrip<HomeOwnerSavedDesignItem>(
        data: data,
        items: items,
        padding: padding,
        itemBuilder: (context, item) => _SavedDesignCard(
          data: data,
          item: item,
          onTap: () => onItemTap(item),
          onFavoriteTap: onFavoriteTap == null
              ? null
              : () => onFavoriteTap!(item),
        ),
      );
    }

    return _TwoColumnPreviewGrid<HomeOwnerSavedDesignItem>(
      data: data,
      items: items,
      padding: padding,
      itemBuilder: (context, item) => _SavedDesignCard(
        data: data,
        item: item,
        onTap: () => onItemTap(item),
        onFavoriteTap: onFavoriteTap == null
            ? null
            : () => onFavoriteTap!(item),
      ),
    );
  }
}

class _HorizontalPreviewStrip<T> extends StatelessWidget {
  const _HorizontalPreviewStrip({
    required this.data,
    required this.items,
    required this.itemBuilder,
    required this.padding,
  });

  final ResponsivePageData data;
  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = data.sx(12).clamp(10.0, 14.0);
        final cardSide = ((constraints.maxWidth - (gap * 1.5)) / 2.5).clamp(
          132.0,
          180.0,
        );
        return SizedBox(
          height: cardSide,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            clipBehavior: Clip.none,
            padding: padding,
            itemCount: items.length,
            separatorBuilder: (context, index) => SizedBox(width: gap),
            itemBuilder: (context, index) {
              return SizedBox(
                width: cardSide,
                child: itemBuilder(context, items[index]),
              );
            },
          ),
        );
      },
    );
  }
}

class HomeOwnerSavedAssetGrid extends StatelessWidget {
  const HomeOwnerSavedAssetGrid({
    super.key,
    required this.data,
    required this.items,
    required this.onItemTap,
    this.padding = EdgeInsets.zero,
  });

  final ResponsivePageData data;
  final List<HomeOwnerSavedAssetItem> items;
  final ValueChanged<HomeOwnerSavedAssetItem> onItemTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return _TwoColumnPreviewGrid<HomeOwnerSavedAssetItem>(
      data: data,
      items: items,
      padding: padding,
      itemBuilder: (context, item) =>
          _SavedAssetCard(data: data, item: item, onTap: () => onItemTap(item)),
    );
  }
}

class _TwoColumnPreviewGrid<T> extends StatelessWidget {
  const _TwoColumnPreviewGrid({
    required this.data,
    required this.items,
    required this.itemBuilder,
    required this.padding,
  });

  final ResponsivePageData data;
  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final leftItems = <T>[];
    final rightItems = <T>[];
    for (int i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }

    Widget buildColumn(List<T> columnItems) {
      return Column(
        children: List.generate(columnItems.length, (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == columnItems.length - 1 ? 0 : data.sy(12),
            ),
            child: itemBuilder(context, columnItems[index]),
          );
        }),
      );
    }

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: buildColumn(leftItems)),
          SizedBox(width: data.sx(12)),
          Expanded(child: buildColumn(rightItems)),
        ],
      ),
    );
  }
}

class _SavedAssetCard extends StatelessWidget {
  const _SavedAssetCard({
    required this.data,
    required this.item,
    required this.onTap,
  });

  final ResponsivePageData data;
  final HomeOwnerSavedAssetItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AspectRatio(
          aspectRatio: 1,
          child: Ink(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(data.sr(12)),
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE5E7EB),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(data.sr(12)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PreviewImage(url: item.previewImageUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0022141E), Color(0x6612141E)],
                        stops: [0.55, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: data.sx(8),
                    right: data.sx(8),
                    bottom: data.sy(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(12).clamp(11.0, 13.0),
                            height: 1.2,
                            shadows: const [
                              Shadow(color: Color(0x99000000), blurRadius: 6),
                            ],
                          ),
                        ),
                        if (item.remainingLabel != null) ...[
                          SizedBox(height: data.sy(2)),
                          Text(
                            item.remainingLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: const Color(0xFF86EFAC),
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(10).clamp(9.0, 11.0),
                              height: 1.2,
                              shadows: const [
                                Shadow(color: Color(0x99000000), blurRadius: 6),
                              ],
                            ),
                          ),
                        ] else if (item.subtitle.trim().isNotEmpty) ...[
                          SizedBox(height: data.sy(2)),
                          Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: const Color(0xFFE5E7EB),
                              fontSize: data.sp(10).clamp(9.0, 11.0),
                              height: 1.2,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    top: data.sy(6),
                    right: data.sx(6),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(8),
                        vertical: data.sy(3),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGrStart.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(data.sr(999)),
                      ),
                      child: Text(
                        'Owned',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(10).clamp(9.0, 11.0),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedDesignCard extends StatelessWidget {
  const _SavedDesignCard({
    required this.data,
    required this.item,
    required this.onTap,
    this.onFavoriteTap,
  });

  final ResponsivePageData data;
  final HomeOwnerSavedDesignItem item;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AspectRatio(
          aspectRatio: 1,
          child: Ink(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(data.sr(12)),
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE5E7EB),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(data.sr(12)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PreviewImage(url: item.previewImageUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0022141E), Color(0x4D22141E)],
                        stops: [0.65, 1.0],
                      ),
                    ),
                  ),
                  if (onFavoriteTap != null)
                    Positioned(
                      top: data.sy(6),
                      right: data.sx(6),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onFavoriteTap,
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: EdgeInsets.all(data.sr(4)),
                            child: Icon(
                              Icons.favorite,
                              color: const Color(0xFFE74C5B),
                              size: data.sr(22).clamp(20.0, 24.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewImage extends StatelessWidget {
  const _PreviewImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trimmedUrl = url.trim();
    final placeholder = ColoredBox(
      color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFE5E7EB),
    );

    if (trimmedUrl.isEmpty) {
      return placeholder;
    }

    return CachedNetworkImage(
      imageUrl: trimmedUrl,
      fit: BoxFit.cover,
      placeholder: (context, url) => placeholder,
      errorWidget: (context, url, error) => placeholder,
    );
  }
}

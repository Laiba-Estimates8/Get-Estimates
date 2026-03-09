import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

typedef ResponsivePageBuilder =
    Widget Function(BuildContext context, ResponsivePageData data);

class ResponsivePageData {
  const ResponsivePageData({
    required this.width,
    required this.height,
    required this.scaleX,
    required this.scaleY,
    required this.topOffset,
    required this.bottomOffset,
  });

  final double width;
  final double height;
  final double scaleX;
  final double scaleY;
  final double topOffset;
  final double bottomOffset;

  double sx(double value) => value * scaleX;
  double sy(double value) => value * scaleY;
  double sr(double value) => value * (scaleX < scaleY ? scaleX : scaleY);
  double sp(double value) => value.sp;
}

class ResponsivePage extends StatelessWidget {
  const ResponsivePage({
    super.key,
    required this.designWidth,
    required this.designHeight,
    required this.builder,
    this.backgroundColor,
    this.decoration,
  });

  final double designWidth;
  final double designHeight;
  final ResponsivePageBuilder builder;
  final Color? backgroundColor;
  final Decoration? decoration;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scaleX = width / designWidth;
        final scaleY = height / designHeight;
        final safePadding = MediaQuery.viewPaddingOf(context);

        final data = ResponsivePageData(
          width: width,
          height: height,
          scaleX: scaleX,
          scaleY: scaleY,
          topOffset: (safePadding.top - (44 * scaleY)).clamp(0.0, 24.0),
          bottomOffset: safePadding.bottom.clamp(0.0, 20.0),
        );

        return Scaffold(
          backgroundColor: backgroundColor,
          body: SizedBox.expand(
            child: Container(
              decoration: decoration,
              child: Padding(
                padding: EdgeInsets.only(
                  top: data.topOffset,
                  bottom: data.bottomOffset,
                ),
                child: builder(context, data),
              ),
            ),
          ),
        );
      },
    );
  }
}

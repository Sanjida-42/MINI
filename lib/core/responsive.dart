import 'package:flutter/widgets.dart';

enum DeviceType { mobile, tablet, desktop }

DeviceType deviceTypeForWidth(double width) {
  if (width < 600) return DeviceType.mobile;
  if (width < 1024) return DeviceType.tablet;
  return DeviceType.desktop;
}

int responsiveColumns(double width) {
  switch (deviceTypeForWidth(width)) {
    case DeviceType.mobile:
      return 1;
    case DeviceType.tablet:
      return 2;
    case DeviceType.desktop:
      return 3;
  }
}

extension ResponsiveContext on BuildContext {
  DeviceType get deviceType =>
      deviceTypeForWidth(MediaQuery.sizeOf(this).width);
  bool get isWide => deviceType != DeviceType.mobile;
}

/// Centers content and caps its width on large/web screens.
class MaxWidthContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const MaxWidthContainer({
    super.key,
    required this.child,
    this.maxWidth = 1100,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

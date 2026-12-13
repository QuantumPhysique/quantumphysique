import 'package:material_ui/material_ui.dart';

/// Material 3 window size class of the width an app has to lay out in.
///
/// See the [window size classes](https://m3.material.io/foundations/layout/applying-layout/window-size-classes).
enum QPWindowSize {
  /// Narrower than 600 dp: phones in portrait.
  compact,

  /// 600 to 839 dp: tablets in portrait, phones in landscape.
  medium,

  /// 840 to 1199 dp: tablets in landscape, unfolded book foldables.
  expanded,

  /// 1200 to 1599 dp: large tablets and desktop windows.
  large,

  /// 1600 dp and wider: desktop windows.
  extraLarge;

  /// The size class of a window [width] logical pixels wide.
  static QPWindowSize fromWidth(double width) => QPWindowSize.values.lastWhere(
    (QPWindowSize size) => width >= size.minWidth,
  );

  /// The size class of the window [context] lays out in.
  static QPWindowSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);
}

/// Breakpoints and comparisons of [QPWindowSize].
extension QPWindowSizeExtension on QPWindowSize {
  /// Narrowest width of this size class, in logical pixels.
  double get minWidth => switch (this) {
    QPWindowSize.compact => 0,
    QPWindowSize.medium => 600,
    QPWindowSize.expanded => 840,
    QPWindowSize.large => 1200,
    QPWindowSize.extraLarge => 1600,
  };

  /// Whether this size class is [other] or wider.
  bool isAtLeast(QPWindowSize other) => index >= other.index;
}

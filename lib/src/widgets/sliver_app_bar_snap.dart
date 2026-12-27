import 'dart:math';

import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/src/theme/qp_adaptive.dart';
import 'package:quantumphysique/src/theme/qp_theme.dart';
import 'package:quantumphysique/src/types/font.dart';
import 'package:quantumphysique/src/types/string_extension.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';

/// A large snapping [SliverAppBar] wrapping a list of sliver children.
///
/// Used by all QP settings pages to provide a consistent collapsible-header
/// layout.
class QPSliverAppBarSnap extends StatefulWidget {
  /// Creates a [QPSliverAppBarSnap].
  const QPSliverAppBarSnap({
    super.key,
    required this.title,
    required this.sliverlist,
    this.bottom,
  });

  /// Page title displayed in the app bar.
  final String title;

  /// Sliver widgets rendered below the app bar.
  final List<Widget> sliverlist;

  /// Widget at the bottom of the app bar, below which [sliverlist] scrolls.
  final PreferredSizeWidget? bottom;

  @override
  State<QPSliverAppBarSnap> createState() => _QPSliverAppBarSnapState();
}

class _QPSliverAppBarSnapState extends State<QPSliverAppBarSnap> {
  final ScrollController _controller = ScrollController();

  double get maxHeight => 150 + MediaQuery.of(context).padding.top;
  double get minHeight => kToolbarHeight + MediaQuery.of(context).padding.top;

  /// Margin beside the content, so that settings do not stretch across wide
  /// windows.
  double _sideMargin(double width) =>
      max(QPLayout.padding, (width - qpMaxListWidth) / 2);

  /// The [QPSliverAppBarSnap.bottom] in line with the content below it.
  PreferredSizeWidget? get _bottom {
    final PreferredSizeWidget? bottom = widget.bottom;
    if (bottom == null) {
      return null;
    }
    return PreferredSize(
      preferredSize: Size.fromHeight(
        bottom.preferredSize.height + QPLayout.smallPadding + QPLayout.padding,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double side = _sideMargin(constraints.maxWidth);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              side,
              QPLayout.smallPadding,
              side,
              QPLayout.padding,
            ),
            child: SizedBox.fromSize(size: bottom.preferredSize, child: bottom),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    // True black turns every page background black, not only surface.
    final Color background = (QPTheme.of(context)?.isAmoled ?? false)
        ? colorScheme.surface
        : colorScheme.surfaceContainer;
    final PreferredSizeWidget? bottom = _bottom;
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _snap();
        return false;
      },
      child: ColoredBox(
        color: background,
        child: CustomScrollView(
          controller: _controller,
          slivers: <Widget>[
            SliverSafeArea(
              top: false,
              sliver: SliverAppBar.large(
                pinned: true,
                stretch: true,
                title: Text(
                  widget.title.allInCaps,
                  style: Theme.of(context).textTheme.sporty.headlineMedium
                      ?.apply(color: Theme.of(context).colorScheme.onSurface),
                ),
                backgroundColor: background,
                automaticallyImplyLeading: false,
                // None on the first page of a navigator, as in a detail pane.
                leading: Navigator.of(context).canPop()
                    ? IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: PhosphorIcon(
                          PhosphorIconsDuotone.arrowLeft,
                          duotoneSecondaryColor: Theme.of(
                            context,
                          ).colorScheme.surfaceBright,
                          duotoneSecondaryOpacity: 1.0,
                        ),
                      )
                    : null,
                expandedHeight:
                    maxHeight -
                    MediaQuery.of(context).padding.top +
                    (bottom?.preferredSize.height ?? 0),
                bottom: bottom,
              ),
            ),
            SliverLayoutBuilder(
              builder: (BuildContext context, SliverConstraints constraints) {
                return SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: _sideMargin(constraints.crossAxisExtent),
                    vertical: QPLayout.padding,
                  ),
                  sliver: SliverList.list(children: widget.sliverlist),
                );
              },
            ),
            const SliverFillRemaining(
              hasScrollBody: false,
              child: SizedBox.shrink(),
            ),
            SliverToBoxAdapter(child: SizedBox(height: maxHeight - minHeight)),
          ],
        ),
      ),
    );
  }

  void _snap() {
    final double scrollDistance = maxHeight - minHeight;
    if (_controller.offset > 0 && _controller.offset < scrollDistance) {
      final double snapOffset = _controller.offset / scrollDistance > 0.5
          ? scrollDistance
          : 0;
      Future<void>.microtask(
        () => _controller.animateTo(
          snapOffset,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
        ),
      );
    }
  }
}

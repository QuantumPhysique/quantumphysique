import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';
import 'package:quantumphysique/src/widgets/tile_group/tile_group.dart';

/// Default shape builder for [QPSelectionCarousel] items.
///
/// Returns a [StadiumBorder] for selected items and an asymmetric
/// [RoundedRectangleBorder] (outer radius 16, inner radius 4) for the rest.
ShapeBorder qpSelectionCarouselItemShape(
  BuildContext context,
  int index,
  int length,
  bool isSelected,
) {
  if (isSelected) {
    return const StadiumBorder();
  }
  const double outerRadius = QPLayout.borderRadius;
  const double innerRadius = QPLayout.innerBorderRadius;
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.horizontal(
      left: Radius.circular(index == 0 ? outerRadius : innerRadius),
      right: Radius.circular(index == length - 1 ? outerRadius : innerRadius),
    ),
  );
}

/// Narrowest an item shown in full gets: the wider the carousel, the more
/// items it shows in full.
const double _minItemWidth = 6 * QPLayout.padding;

/// Fewest items the carousel shows in full while it scrolls.
const int _minFullItems = 3;

/// Flex weight of an item shown in full; one peeking in at either end has 1.
const int _fullItemWeight = 3;

/// A generic horizontal carousel for selecting from a list of items.
///
/// Shows as many items in full as its width fits, and all of them without
/// scrolling once they fit. Used by [QPThemeSettingsPage] for palette and
/// scheme-variant selection.
class QPSelectionCarousel<T> extends StatefulWidget {
  /// Creates a [QPSelectionCarousel].
  const QPSelectionCarousel({
    super.key,
    required this.items,
    required this.isSelected,
    required this.onSelected,
    required this.previewBuilder,
    this.shapeBuilder,
  });

  /// Items to display.
  final List<T> items;

  /// Returns `true` if [item] is the currently selected value.
  final bool Function(T item) isSelected;

  /// Called when the user selects [item].
  final void Function(T item) onSelected;

  /// Builds the preview widget shown inside each carousel card; its text or
  /// semantic label names the item for screen readers.
  final Widget Function(BuildContext context, T item) previewBuilder;

  /// Optional custom shape per item. Defaults to [qpSelectionCarouselItemShape].
  final ShapeBorder Function(
    BuildContext context,
    int index,
    int length,
    bool isSelected,
  )?
  shapeBuilder;

  @override
  State<QPSelectionCarousel<T>> createState() => _QPSelectionCarouselState<T>();
}

class _QPSelectionCarouselState<T> extends State<QPSelectionCarousel<T>> {
  CarouselController? _carouselController;

  // A new list of weights re-snaps the carousel, so the list is replaced
  // only when the items shown in full change.
  ({int fullItems, int count})? _layout;
  List<int> _flexWeights = const <int>[];

  @override
  void dispose() {
    _carouselController?.dispose();
    super.dispose();
  }

  /// Items shown in full on [width]: all of them once they fit at
  /// [_minItemWidth], else as many as fit between two peeking ones.
  int _fullItemsFor(double width) {
    final int count = widget.items.length;
    if (width >= count * _minItemWidth) {
      return count;
    }
    const double peekWidth = _minItemWidth / _fullItemWeight;
    final int fitting = ((width - 2 * peekWidth) / _minItemWidth).floor();
    return min(max(_minFullItems, fitting), count);
  }

  /// Flex weights with [fullItems] of the items shown in full.
  List<int> _flexWeightsFor(int fullItems) {
    final ({int fullItems, int count}) layout = (
      fullItems: fullItems,
      count: widget.items.length,
    );
    if (layout != _layout) {
      _layout = layout;
      _flexWeights = fullItems == layout.count
          ? List<int>.filled(layout.count, 1)
          : <int>[1, ...List<int>.filled(fullItems, _fullItemWeight), 1];
    }
    return _flexWeights;
  }

  double _estimateHeight(BuildContext context, double itemWidth) {
    const double padding = QPLayout.padding;
    const double space = QPLayout.space;
    final double labelHeight =
        Theme.of(context).textTheme.labelMedium!.fontSize! * 1.2;
    const double radioBlockHeight = 24.0 + 0.5 * padding;
    // The colour preview is as tall as the item is wide.
    return (0.5 * padding) +
        labelHeight +
        (0.5 * padding) +
        itemWidth +
        (2 * space) +
        radioBlockHeight;
  }

  @override
  Widget build(BuildContext context) {
    const double padding = QPLayout.padding;
    const double space = QPLayout.space;
    final List<T> items = widget.items;
    final T selectedItem = items.firstWhere(
      widget.isSelected,
      orElse: () => items.first,
    );

    final ShapeBorder Function(BuildContext, int, int, bool) shapeFn =
        widget.shapeBuilder ?? qpSelectionCarouselItemShape;

    Widget buildCarousel(List<int> flexWeights) {
      return CarouselView.weighted(
        controller: _carouselController,
        scrollDirection: Axis.horizontal,
        flexWeights: flexWeights,
        padding: const EdgeInsets.symmetric(horizontal: space),
        itemSnapping: true,
        backgroundColor: Colors.transparent,
        // Its ink well would be a button without a name beside the item.
        enableSplash: false,
        shape: QPLayout.innerBorderShape,
        children: List<Widget>.generate(items.length, (int index) {
          final T item = items[index];
          final bool isSelected = widget.isSelected(item);
          final ShapeBorder shape = shapeFn(
            context,
            index,
            items.length,
            isSelected,
          );
          final Widget card = QPGroupedWidget(
            shape: shape,
            color: isSelected
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceBright,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 0.5 * padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: widget.previewBuilder(context, item)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      0.5 * padding,
                      0,
                      0.5 * padding,
                      0.5 * padding,
                    ),
                    // The whole item is the choice.
                    child: ExcludeSemantics(
                      child: SizedBox(
                        height: 24,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            height: 24,
                            child: Center(
                              child: Radio<T>(
                                value: item,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: const VisualDensity(
                                  horizontal: -4,
                                  vertical: -4,
                                ),
                                splashRadius: 0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          return MergeSemantics(
            key: ValueKey<T>(item),
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: isSelected,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  card,
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: shape,
                      onTap: () => widget.onSelected(item),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      );
    }

    return RadioGroup<T>(
      groupValue: selectedItem,
      onChanged: (T? value) {
        if (value != null && !widget.isSelected(value)) {
          widget.onSelected(value);
        }
      },
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width =
              constraints.hasBoundedWidth && constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.of(context).size.width;
          final int fullItems = _fullItemsFor(width);
          final List<int> flexWeights = _flexWeightsFor(fullItems);
          final int selected = items.indexWhere(widget.isSelected);
          _carouselController ??= CarouselController(
            initialItem: selected.clamp(0, items.length - fullItems),
          );
          final Widget carousel = buildCarousel(flexWeights);
          if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
            return carousel;
          }
          final int totalWeight = flexWeights.reduce((int a, int b) => a + b);
          return SizedBox(
            height: _estimateHeight(
              context,
              width * flexWeights.reduce(max) / totalWeight,
            ),
            child: carousel,
          );
        },
      ),
    );
  }
}

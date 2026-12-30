import 'dart:math' as math;
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:quantumphysique/src/theme/qp_theme.dart';
import 'package:quantumphysique/src/types/font.dart';
import 'package:quantumphysique/src/widgets/animate_in_effect.dart';
import 'package:quantumphysique/src/widgets/bento_stat.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';

/// The internal layout mode selected by each [QPBentoCard] constructor.
enum _BentoCardMode { custom, text, textEmphasized, textInline }

/// Height in grid rows of a stat card with texts in their normal size.
const int _statRows = 2;

/// Smallest font size of a label, for long words and narrow cards.
const double _minLabelSize = 8;

/// A card widget for use within a [BentoGrid].
class QPBentoCard extends StatelessWidget {
  /// Default constructor with a custom child widget.
  const QPBentoCard({
    required Widget this.child,
    this.columnSpan = 6,
    this.rowSpan = 2,
    this.backgroundColor,
    this.delayInMilliseconds = 0,
    this.pillShape = false,
    this.onTap,
    super.key,
  }) : _mode = _BentoCardMode.custom,
       _label = null,
       _value = null,
       _sublabel = null,
       _textColor = null,
       _m3eShape = null,
       _rotateDuration = Duration.zero,
       _reversed = false,
       _labelMaxLines = 3,
       _valueVariant = QPFontVariant.sporty;

  /// Two centered text rows: a small label on top and a bold value below.
  const QPBentoCard.text({
    required String label,
    required String value,
    this.columnSpan = 6,
    this.rowSpan = 2,
    this.backgroundColor,
    this.delayInMilliseconds = 0,
    this.pillShape = false,
    this.onTap,
    super.key,
  }) : _mode = _BentoCardMode.text,
       child = null,
       _label = label,
       _value = value,
       _sublabel = null,
       _textColor = null,
       _m3eShape = null,
       _rotateDuration = Duration.zero,
       _reversed = false,
       _labelMaxLines = 3,
       _valueVariant = QPFontVariant.sporty;

  /// Vertical card with a small label and a large value in [valueVariant].
  const QPBentoCard.textEmphasized({
    required String label,
    required String value,
    String? sublabel,
    bool reversed = false,
    Color? textColor,
    QPFontVariant valueVariant = QPFontVariant.sporty,
    this.columnSpan = 6,
    this.rowSpan = 2,
    this.backgroundColor,
    this.delayInMilliseconds = 0,
    this.pillShape = false,
    this.onTap,
    super.key,
  }) : _mode = _BentoCardMode.textEmphasized,
       child = null,
       _label = label,
       _value = value,
       _sublabel = sublabel,
       _textColor = textColor,
       _m3eShape = null,
       _rotateDuration = Duration.zero,
       _reversed = reversed,
       _labelMaxLines = 3,
       _valueVariant = valueVariant;

  /// Horizontal card with a label and a large value in [valueVariant] placed
  /// side by side.
  ///
  /// The label shrinks until it fits on [labelMaxLines] lines.
  const QPBentoCard.textInline({
    required String label,
    required String value,
    bool reversed = false,
    Color? textColor,
    int labelMaxLines = 3,
    QPFontVariant valueVariant = QPFontVariant.sporty,
    this.columnSpan = 6,
    this.rowSpan = 2,
    this.backgroundColor,
    this.delayInMilliseconds = 0,
    this.pillShape = false,
    this.onTap,
    super.key,
  }) : _mode = _BentoCardMode.textInline,
       child = null,
       _label = label,
       _value = value,
       _sublabel = null,
       _textColor = textColor,
       _m3eShape = null,
       _rotateDuration = Duration.zero,
       _reversed = reversed,
       _labelMaxLines = labelMaxLines,
       _valueVariant = valueVariant;

  /// Square card with a custom child, optional M3E shape background,
  /// and optional continuous rotation.
  const QPBentoCard.shaped({
    required Widget this.child,
    int span = 6,
    this.backgroundColor,
    this.delayInMilliseconds = 0,
    this.pillShape = false,
    this.onTap,
    RoundedPolygon? m3eShape,
    Duration rotateDuration = Duration.zero,
    super.key,
  }) : _mode = _BentoCardMode.custom,
       _label = null,
       _value = null,
       _sublabel = null,
       _textColor = null,
       columnSpan = span,
       rowSpan = span,
       _m3eShape = m3eShape,
       _rotateDuration = rotateDuration,
       _reversed = false,
       _labelMaxLines = 3,
       _valueVariant = QPFontVariant.sporty;

  /// Large hero number in [valueVariant] on top with a subtitle below.
  factory QPBentoCard.hero({
    required String label,
    required String value,
    Color? textColor,
    QPFontVariant valueVariant = QPFontVariant.sporty,
    int valueFlex = 2,
    int labelFlex = 1,
    int span = 6,
    Color? backgroundColor,
    int delayInMilliseconds = 0,
    bool pillShape = false,
    RoundedPolygon? m3eShape,
    Duration rotateDuration = Duration.zero,
    VoidCallback? onTap,
    Key? key,
  }) {
    return QPBentoCard.shaped(
      span: span,
      backgroundColor: backgroundColor,
      delayInMilliseconds: delayInMilliseconds,
      pillShape: pillShape,
      onTap: onTap,
      m3eShape: m3eShape,
      rotateDuration: rotateDuration,
      key: key,
      child: _HeroContent(
        label: label,
        value: value,
        textColor: textColor,
        valueVariant: valueVariant,
        valueFlex: valueFlex,
        labelFlex: labelFlex,
      ),
    );
  }

  /// Card of a stat: its [name], its [unit] in quieter type and its [value] as
  /// a large number.
  ///
  /// On a card more than twice as wide as high the number stands beside the
  /// name, on other cards below it. [progress], from 0 to 1, is the outline of
  /// the card, or on a card up to two rows high a bar between the two. The
  /// stat cards of a grid share their look.
  factory QPBentoCard.stat({
    required String name,
    required String value,
    String unit = '',
    double? progress,
    Color? textColor,
    int columnSpan = 6,
    int rowSpan = 3,
    Color? backgroundColor,
    int delayInMilliseconds = 0,
    VoidCallback? onTap,
    Key? key,
  }) => QPBentoCard(
    columnSpan: columnSpan,
    rowSpan: rowSpan,
    backgroundColor: backgroundColor,
    delayInMilliseconds: delayInMilliseconds,
    onTap: onTap,
    key: key,
    child: columnSpan > 2 * rowSpan
        ? BentoStatInline(
            name: name,
            unit: unit,
            value: value,
            textScale: math.max(1, rowSpan / _statRows),
            outlined: progress != null && rowSpan > _statRows,
            progress: progress,
            color: textColor,
          )
        : progress == null
        ? BentoStatStacked(
            name: name,
            unit: unit,
            value: value,
            color: textColor,
          )
        : BentoStatOutlined(
            name: name,
            unit: unit,
            value: value,
            progress: progress,
            color: textColor,
          ),
  );

  /// Card across the grid with several [values] of a stat, each above its
  /// label, beside its [name] and [unit].
  factory QPBentoCard.statValues({
    required String name,
    required List<QPStatValue> values,
    String unit = '',
    Color? textColor,
    int columnSpan = 12,
    int rowSpan = 2,
    Color? backgroundColor,
    int delayInMilliseconds = 0,
    VoidCallback? onTap,
    Key? key,
  }) => QPBentoCard(
    columnSpan: columnSpan,
    rowSpan: rowSpan,
    backgroundColor: backgroundColor,
    delayInMilliseconds: delayInMilliseconds,
    onTap: onTap,
    key: key,
    child: BentoStatValues(
      name: name,
      unit: unit,
      values: values,
      color: textColor,
    ),
  );

  /// Child widget for the default and [BentoCard.shaped] constructors.
  final Widget? child;

  /// Number of grid columns this card spans.
  final int columnSpan;

  /// Number of grid rows this card spans.
  final int rowSpan;

  /// Background color. Defaults to [ColorScheme.surfaceContainer].
  final Color? backgroundColor;

  /// Delay before the entrance animation starts.
  final int delayInMilliseconds;

  /// Whether to use a pill (stadium) shape instead of the bento border shape.
  final bool pillShape;

  /// Optional tap callback.
  final VoidCallback? onTap;

  final Color? _textColor;
  final RoundedPolygon? _m3eShape;
  final Duration _rotateDuration;
  final _BentoCardMode _mode;
  final String? _label;
  final String? _value;
  final String? _sublabel;
  final bool _reversed;
  final int _labelMaxLines;
  final QPFontVariant _valueVariant;

  // ── Build helpers ─────────────────────────────────────────────────────────

  Widget _buildText(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QPLayout.smallPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          // Bounded by the height the value leaves, so that the label
          // shrinks instead of overflowing a short card.
          Flexible(
            child: AutoSizeText(
              _label!,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              maxLines: 3,
              textAlign: TextAlign.center,
            ),
          ),
          AutoSizeText(
            _value!,
            style: Theme.of(context).textTheme.emphasized.bodyLarge!.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildTextEmphasized(BuildContext context) {
    const double pad = QPLayout.smallPadding;
    final Widget labelWidget = Padding(
      padding: _reversed
          ? const EdgeInsets.only(left: pad, right: pad, bottom: pad)
          : const EdgeInsets.only(left: pad, right: pad, top: pad),
      child: AutoSizeText(
        _label!,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge!.onSurface(context).copyWith(color: _textColor),
        maxLines: 3,
        wrapWords: false,
        minFontSize: _minLabelSize,
        textAlign: TextAlign.center,
      ),
    );
    final Widget valueWidget = Expanded(
      child: Padding(
        padding: _reversed
            ? const EdgeInsets.only(left: pad / 2, right: pad / 2, top: pad / 2)
            : const EdgeInsets.only(
                left: pad / 2,
                right: pad / 2,
                bottom: pad / 2,
              ),
        child: Align(
          alignment: Alignment.center,
          child: AutoSizeText(
            _value!,
            style: Theme.of(context).textTheme
                .variant(_valueVariant)
                .bodyMedium!
                .onSurface(context)
                .copyWith(fontSize: 200, height: 0.7, color: _textColor),
            maxLines: 1,
          ),
        ),
      ),
    );
    final List<Widget> children = _reversed
        ? <Widget>[valueWidget, labelWidget]
        : <Widget>[labelWidget, valueWidget];
    if (_sublabel != null) {
      final Widget sublabelWidget = Padding(
        padding: _reversed
            ? const EdgeInsets.only(left: pad, right: pad, top: pad)
            : const EdgeInsets.only(left: pad, right: pad, bottom: pad),
        child: AutoSizeText(
          _sublabel,
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.onSurface(context).copyWith(color: _textColor),
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      );
      if (_reversed) {
        children.insert(0, sublabelWidget);
      } else {
        children.add(sublabelWidget);
      }
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );
  }

  Widget _buildTextInline(BuildContext context) {
    final Color labelColor =
        _textColor ?? Theme.of(context).colorScheme.onSurface;
    final Widget valueWidget = Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QPLayout.smallPadding),
        child: Align(
          alignment: Alignment.center,
          child: AutoSizeText(
            _value!,
            style: Theme.of(context).textTheme
                .variant(_valueVariant)
                .displayLarge!
                .copyWith(fontSize: 200, color: _textColor),
            maxLines: 1,
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Widget labelWidget = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
            child: AutoSizeText(
              _label!,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(height: 1.0, color: labelColor),
              maxLines: _labelMaxLines,
              wrapWords: false,
              minFontSize: _minLabelSize,
              textAlign: TextAlign.center,
            ),
          ),
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _reversed
              ? <Widget>[valueWidget, labelWidget]
              : <Widget>[labelWidget, valueWidget],
        );
      },
    );
  }

  /// [child] as one button for screen readers, named by its content, or just
  /// [child] without an [onTap].
  Widget _tappable(Widget child) => onTap == null
      ? child
      : MergeSemantics(
          child: Semantics(
            button: true,
            child: GestureDetector(onTap: onTap, child: child),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final Color bgColor =
        backgroundColor ?? Theme.of(context).colorScheme.surfaceContainer;

    final ShapeBorder shape = _m3eShape != null
        ? MaterialShapeBorder(shape: _m3eShape)
        : pillShape
        ? const StadiumBorder()
        : QPLayout.bentoBorderShape;

    final Widget content = switch (_mode) {
      _BentoCardMode.custom => child!,
      _BentoCardMode.text => _buildText(context),
      _BentoCardMode.textEmphasized => _buildTextEmphasized(context),
      _BentoCardMode.textInline => _buildTextInline(context),
    };

    if (_rotateDuration > Duration.zero && _m3eShape != null) {
      return _tappable(
        QPAnimateInEffect(
          delayInMilliseconds: delayInMilliseconds,
          durationInMilliseconds: QPLayout.transitionSlow.inMilliseconds,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double side = constraints.biggest.shortestSide;
              const double padding = QPLayout.smallPadding;
              final double diameter = side - padding * 2;
              final double innerSide = diameter / math.sqrt2;
              return Center(
                child: SizedBox(
                  width: diameter,
                  height: diameter,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      _RotatingShape(
                        shape: _m3eShape,
                        color: bgColor,
                        duration: _rotateDuration,
                      ),
                      ClipOval(
                        child: SizedBox(
                          width: innerSide,
                          height: innerSide,
                          child: content,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    return QPAnimateInEffect(
      delayInMilliseconds: delayInMilliseconds,
      durationInMilliseconds: QPLayout.transitionSlow.inMilliseconds,
      child: _tappable(
        Card(
          shape: shape,
          color: bgColor,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.hardEdge,
          child: content,
        ),
      ),
    );
  }
}

// ── Private helpers ───────────────────────────────────────────────────────────

class _HeroContent extends StatelessWidget {
  const _HeroContent({
    required this.label,
    required this.value,
    required this.valueVariant,
    this.textColor,
    this.valueFlex = 2,
    this.labelFlex = 1,
  });

  final String label;
  final String value;
  final QPFontVariant valueVariant;
  final Color? textColor;
  final int valueFlex;
  final int labelFlex;

  @override
  Widget build(BuildContext context) {
    final Color color = textColor ?? Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.all(QPLayout.smallPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Expanded(
            flex: valueFlex,
            child: Align(
              alignment: Alignment.center,
              child: AutoSizeText(
                value,
                style: Theme.of(context).textTheme
                    .variant(valueVariant)
                    .displayLarge!
                    .copyWith(color: color, fontSize: 200),
                maxLines: 1,
              ),
            ),
          ),
          Expanded(
            flex: labelFlex,
            child: Align(
              alignment: Alignment.topCenter,
              child: AutoSizeText(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge!.copyWith(color: color, height: 1.0),
                maxLines: 3,
                wrapWords: false,
                minFontSize: _minLabelSize,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RotatingShape extends StatefulWidget {
  const _RotatingShape({
    required this.shape,
    required this.color,
    required this.duration,
  });

  final RoundedPolygon shape;
  final Color color;
  final Duration duration;

  @override
  State<_RotatingShape> createState() => _RotatingShapeState();
}

class _RotatingShapeState extends State<_RotatingShape>
    with TickerProviderStateMixin {
  late final AnimationController _rotation;

  // Unbounded so that the expressive spring overshoots the new shape.
  late final AnimationController _morph;

  late RoundedPolygon _morphStart;

  @override
  void initState() {
    super.initState();
    _rotation = AnimationController(vsync: this, duration: widget.duration);
    _morph = AnimationController.unbounded(vsync: this, value: 1);
    _morphStart = widget.shape;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rotation.stop();
    } else {
      _rotation.repeat();
    }
  }

  @override
  void didUpdateWidget(_RotatingShape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shape == oldWidget.shape) {
      return;
    }
    _morphStart = oldWidget.shape;
    if (QPTheme.of(context)!.expressive) {
      _morph.animateWith(
        SpringSimulation(
          Springs.expressiveDefaultSpatial,
          0,
          1,
          0,
          snapToEnd: true,
        ),
      );
    } else {
      _morph
        ..value = 0
        ..animateTo(
          1,
          duration: QPLayout.transitionSlow,
          curve: Curves.easeInOut,
        );
    }
  }

  @override
  void dispose() {
    _morph.dispose();
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _rotation,
      child: AnimatedBuilder(
        animation: _morph,
        builder: (BuildContext context, Widget? child) => DecoratedBox(
          decoration: ShapeDecoration(
            shape: ShapeBorder.lerp(
              MaterialShapeBorder(shape: _morphStart),
              MaterialShapeBorder(shape: widget.shape),
              _morph.value,
            )!,
            color: widget.color,
          ),
          child: child,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/src/theme/qp_theme.dart';

// The medium size of the Material 3 Expressive floating action button.
const double _size = 80;
const double _iconSize = 28;
const double _radius = 20;
const double _extendedPadding = 26;
const double _labelSpacing = 12;

/// A Material 3 Expressive floating action button of the medium size, compact
/// (icon only) or extended (icon and label).
///
/// It is a [FloatingActionButton] in the Material 3 Expressive style, sized as
/// `FloatingActionButton.medium` and the medium `FloatingActionButton.extended`
/// of material_ui, which are not released yet.
///
/// Use [M3EFloatingActionButton.medium] for a static 80×80 compact FAB.
/// Use [M3EFloatingActionButton.extended] for a FAB that starts fully expanded
/// with a visible label and collapses to the compact form while the user scrolls
/// down, then re-expands on scroll-up.
class M3EFloatingActionButton extends StatefulWidget {
  /// Medium FAB: 80×80, icon size 28, corner radius 20. Icon-only.
  const M3EFloatingActionButton.medium({
    super.key,
    required this.onPressed,
    this.icon,
    this.tooltip,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.enableFeedback = true,
  }) : label = null,
       scrollController = null;

  /// Extended pill-shaped FAB. Starts showing [label] next to [icon] and
  /// collapses to the compact 80×80 form while the user scrolls down (using
  /// [scrollController]). Expands again on scroll-up.
  const M3EFloatingActionButton.extended({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.tooltip,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.enableFeedback = true,
    this.scrollController,
  });

  /// Callback invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Icon displayed in the button centre. Defaults to a plus icon.
  final Widget? icon;

  /// Optional tooltip text.
  final String? tooltip;

  /// Button background colour. Defaults to [ColorScheme.primaryContainer].
  final Color? backgroundColor;

  /// Icon / foreground colour. Defaults to [ColorScheme.onPrimaryContainer].
  final Color? foregroundColor;

  /// Elevation of the button surface.
  final double elevation;

  /// Whether to enable haptic / audio feedback.
  final bool enableFeedback;

  /// Text widget shown in the extended state. `null` for the [medium] variant.
  final Widget? label;

  /// Drives the collapse / expand animation. When the user scrolls down the
  /// FAB collapses; scrolling up expands it again. Has no effect for [medium].
  final ScrollController? scrollController;

  @override
  State<M3EFloatingActionButton> createState() =>
      _M3EFloatingActionButtonState();
}

class _M3EFloatingActionButtonState extends State<M3EFloatingActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final CurvedAnimation _labelFade;
  late double _target;

  @override
  void initState() {
    super.initState();
    // Start fully extended when a label is present.
    _target = widget.label != null ? 1.0 : 0.0;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: _target,
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    // Fade the label over the first 60 % of the animation so text disappears
    // before the pill becomes too narrow to contain it.
    _labelFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
    );
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(M3EFloatingActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    _labelFade.dispose();
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted) return;
    switch (widget.scrollController!.position.userScrollDirection) {
      case ScrollDirection
          .reverse: // finger up → content scrolls down → collapse
        _animateTo(0);
      case ScrollDirection.forward: // finger down → content scrolls up → expand
        _animateTo(1);
      case ScrollDirection.idle:
        break;
    }
  }

  void _animateTo(double target) {
    // Every scroll tick reports the direction; restarting the spring on each
    // would discard its momentum.
    if (target == _target) return;
    _target = target;
    if (QPTheme.of(context)!.expressive) {
      _controller.animateWith(
        SpringSimulation(
          Springs.standardDefaultSpatial,
          _controller.value,
          target,
          _controller.velocity,
          snapToEnd: true,
        ),
      );
    } else if (target == 1) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget icon = widget.icon ?? const Icon(PhosphorIconsRegular.plus);
    final double elevation = widget.elevation;
    final Widget button = widget.label == null
        ? FloatingActionButton(
            onPressed: widget.onPressed,
            tooltip: widget.tooltip,
            heroTag: null,
            backgroundColor: widget.backgroundColor,
            foregroundColor: widget.foregroundColor,
            elevation: elevation,
            focusElevation: elevation,
            hoverElevation: elevation,
            highlightElevation: elevation,
            enableFeedback: widget.enableFeedback,
            child: icon,
          )
        : FloatingActionButton.extended(
            onPressed: widget.onPressed,
            tooltip: widget.tooltip,
            heroTag: null,
            backgroundColor: widget.backgroundColor,
            foregroundColor: widget.foregroundColor,
            elevation: elevation,
            focusElevation: elevation,
            hoverElevation: elevation,
            highlightElevation: elevation,
            enableFeedback: widget.enableFeedback,
            icon: icon,
            label: _collapsingLabel(),
          );
    // Until material_ui releases its medium sizes (flutter/packages#13970,
    // #14065), the theme gives them to the regular and extended button.
    return FloatingActionButtonTheme(
      data: FloatingActionButtonTheme.of(context).copyWith(
        variant: StyleVariant.material3Expressive,
        sizeConstraints: const BoxConstraints.tightFor(
          width: _size,
          height: _size,
        ),
        extendedSizeConstraints: const BoxConstraints.tightFor(height: _size),
        iconSize: _iconSize,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(_radius)),
        ),
        extendedPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: _extendedPadding,
        ),
        // The label carries the spacing, so that it collapses with the label.
        extendedIconLabelSpacing: 0,
        extendedTextStyle: Theme.of(context).textTheme.titleLarge,
      ),
      child: button,
    );
  }

  /// The label of the extended button, shrinking and fading as it collapses.
  Widget _collapsingLabel() {
    // The spring eases by itself; the curve only shapes the fixed tween.
    final Animation<double> extent = QPTheme.of(context)!.expressive
        ? _controller
        : _curved;
    return SizeTransition(
      axis: Axis.horizontal,
      sizeFactor: extent,
      alignment: AlignmentDirectional.centerStart,
      child: FadeTransition(
        opacity: _labelFade,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(width: _labelSpacing),
            widget.label!,
          ],
        ),
      ),
    );
  }
}

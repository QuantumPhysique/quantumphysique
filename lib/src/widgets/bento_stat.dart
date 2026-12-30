/// Typesetting of the stat cards of a bento grid.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/src/types/font.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';

/// One of several values of a stat, and the label that tells it apart.
typedef QPStatValue = ({String value, String label});

/// Smallest font size of a name or unit that still reads well.
const double _minTextSize = 10.5;

/// Smallest font size of a name whose words would break on a narrow screen.
const double _leastTextSize = 8.5;

/// Font size down to which a name keeps to one line.
const double _oneLineSize = 12;

/// Font size of a name that takes more than one line, or a tight one.
const double _tightNameSize = 13;

/// Optical sizes a number narrows through before its font size gives way.
const List<double> _opticalSizes = <double>[14, 28, 48, 72, 100];

/// Narrowest look a number passes on to the other cards of its grid.
const double _maxSharedOpticalSize = 72;

/// Largest font size of the number of a card.
const double _numberSize = 40;

typedef _Caption = ({TextSpan text, int lines, double height});
typedef _Number = ({double size, double opticalSize});

/// What the stat cards of a grid share, so that they read as one set.
typedef BentoStatLook = ({
  double opticalSize,
  bool captionOnOneLine,
  double numberSize,
});

/// The look the stat [cards] share in the sizes the grid gives them.
BentoStatLook bentoStatLook(
  BuildContext context,
  Iterable<(BentoStat, Size)> cards,
) {
  final _Typesetter type = _Typesetter(context, null);
  final List<(BentoStatStacked, Size)> flat = <(BentoStatStacked, Size)>[
    for (final (BentoStat stat, Size size) in cards)
      if (stat is BentoStatStacked && !stat._isTall(size)) (stat, size),
  ];
  final bool oneLine = flat.every(
    ((BentoStatStacked, Size) card) => card.$1._fitsOneLine(type, card.$2),
  );
  double numberSize = _numberSize;
  for (final (BentoStatStacked stat, Size size) in flat) {
    numberSize = math.min(numberSize, stat._numberSizeIn(type, size, oneLine));
  }
  final BentoStatLook look = (
    opticalSize: _opticalSizes.first,
    captionOnOneLine: oneLine,
    numberSize: numberSize,
  );
  double opticalSize = look.opticalSize;
  for (final (BentoStat stat, Size size) in cards) {
    opticalSize = math.max(opticalSize, stat._opticalSizeIn(type, size, look));
  }
  return (
    opticalSize: math.min(opticalSize, _maxSharedOpticalSize),
    captionOnOneLine: oneLine,
    numberSize: numberSize,
  );
}

/// Passes the look the stat cards of a grid share down to them.
class BentoStatScope extends InheritedWidget {
  /// Constructor.
  const BentoStatScope({required this.look, required super.child, super.key});

  /// The shared look.
  final BentoStatLook look;

  @override
  bool updateShouldNotify(BentoStatScope oldWidget) => look != oldWidget.look;
}

/// Content of a stat card: the name of the stat, its unit and its number.
abstract class BentoStat extends StatelessWidget {
  /// Constructor.
  const BentoStat({
    required this.name,
    required this.unit,
    required this.color,
    super.key,
  });

  /// Name of the stat.
  final String name;

  /// Unit or period of the value, set quieter than [name]; may be empty.
  final String unit;

  /// Color of everything on the card, or null for the colors on a surface.
  final Color? color;

  /// What a screen reader says for the card.
  String get _spoken;

  /// Progress the card shows, from 0 to 1.
  double? get progress => null;

  /// The least optical size with which the number fits a card of [size].
  double _opticalSizeIn(_Typesetter type, Size size, BentoStatLook look) =>
      _opticalSizes.first;

  Widget _build(_Typesetter type, Size size, BentoStatLook look);

  @override
  Widget build(BuildContext context) => Semantics(
    // As its value, TalkBack would say the progress first.
    label: progress == null
        ? _spoken
        : '$_spoken, ${(100 * progress!).round()}%',
    excludeSemantics: true,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.biggest;
        final BentoStatLook look =
            context
                .dependOnInheritedWidgetOfExactType<BentoStatScope>()
                ?.look ??
            bentoStatLook(context, <(BentoStat, Size)>[(this, size)]);
        return _build(_Typesetter(context, color), size, look);
      },
    ),
  );
}

/// The name and the unit beside the number, with [progress] as a bar between
/// them or as the outline of the card.
class BentoStatInline extends BentoStat {
  /// Constructor.
  const BentoStatInline({
    required super.name,
    required super.unit,
    required super.color,
    required this.value,
    this.textScale = 1,
    this.outlined = false,
    this.progress,
    super.key,
  });

  /// The number.
  final String value;

  /// Size of all texts relative to those of a card two rows high.
  final double textScale;

  /// Whether [progress] is the outline of the card rather than a bar.
  final bool outlined;

  /// Share of the bar or outline that is filled, from 0 to 1, or null for
  /// neither.
  @override
  final double? progress;

  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(
    start: 20,
    end: 22,
  );
  static const EdgeInsetsDirectional _outlinedPadding =
      EdgeInsetsDirectional.symmetric(horizontal: 28);
  static const double _gap = 12;
  static const double _barHeight = 16;
  static const double _minBarWidth = 64;

  /// Width of the number beside a bar.
  static const double _numberWidth = 90;

  /// Font size down to which the number makes way for its name.
  static const double _minNumberSize = 36;

  /// Width left to the number where the name has a very long word.
  static const double _minNumberWidth = 56;

  @override
  String get _spoken => '$name: $value $unit';

  EdgeInsetsDirectional get _insets => outlined ? _outlinedPadding : _padding;

  /// Size of the number, for a [type] in [textScale].
  _Number _number(_Typesetter type, Size size, double opticalSize) {
    final double maxSize = _numberSize * textScale;
    if (progress != null && !outlined) {
      return type.number(
        value,
        width: _numberWidth,
        maxSize: maxSize,
        opticalSize: opticalSize,
      );
    }
    final double width = size.width - _insets.horizontal - _gap;
    _Number beside(double caption) => type.number(
      value,
      width: math.max(_minNumberWidth, width - caption),
      maxSize: maxSize,
      opticalSize: opticalSize,
    );
    final _Number besideWhole = beside(
      type.captionWidth(name, unit, type.nameSize),
    );
    if (besideWhole.size >= _numberSize) {
      return besideWhole;
    }
    final _Number besideSmall = beside(
      type.captionWidth(name, unit, _oneLineSize * type.scale),
    );
    return besideSmall.size >= _minNumberSize
        ? besideSmall
        : beside(type.longestWord(name, unit));
  }

  @override
  double _opticalSizeIn(_Typesetter type, Size size, BentoStatLook look) =>
      _number(type.scaledBy(textScale), size, look.opticalSize).opticalSize;

  @override
  Widget _build(_Typesetter type, Size size, BentoStatLook look) {
    final double? progress = this.progress;
    if (progress == null) {
      return _row(type.scaledBy(textScale), size, look, null);
    }
    return _AnimatedProgress(
      progress: progress,
      builder: (double progress) => outlined
          ? CustomPaint(
              painter: _OutlinePainter(
                progress: progress,
                color: type.progressColor,
                trackColor: type.trackColor,
              ),
              child: _row(type.scaledBy(textScale), size, look, null),
            )
          : _row(type.scaledBy(textScale), size, look, progress),
    );
  }

  /// The texts, with a bar between them for a progress of [bar].
  Widget _row(_Typesetter type, Size size, BentoStatLook look, double? bar) {
    final _Number number = _number(type, size, look.opticalSize);
    final double inner = size.width - _insets.horizontal;
    final double numberWidth = type.widthOf(value, type.numberStyle(number));
    final double captionWidth = bar == null
        ? inner - _gap - numberWidth
        : math.min(
            type.captionWidth(name, unit, type.nameSize),
            inner - numberWidth - 2 * QPLayout.padding - _minBarWidth,
          );
    final Widget caption = type.captionText(
      type.caption(
        name,
        unit,
        width: captionWidth,
        height: size.height - (outlined ? 3 : 1) * QPLayout.smallPadding,
      ),
    );
    return Padding(
      padding: _insets,
      child: Row(
        children: <Widget>[
          if (bar == null)
            Expanded(child: caption)
          else ...<Widget>[
            SizedBox(width: captionWidth, child: caption),
            const SizedBox(width: QPLayout.padding),
            Expanded(
              child: LinearProgressIndicator(
                value: bar,
                minHeight: _barHeight,
                borderRadius: BorderRadius.circular(_barHeight / 2),
                color: type.progressColor,
                backgroundColor: type.trackColor,
                stopIndicatorColor: type.progressColor,
              ),
            ),
            const SizedBox(width: QPLayout.padding),
          ],
          type.numberText(value, number),
        ],
      ),
    );
  }
}

/// The name and the unit above the number.
class BentoStatStacked extends BentoStat {
  /// Constructor.
  const BentoStatStacked({
    required super.name,
    required super.unit,
    required super.color,
    required this.value,
    super.key,
  });

  /// The number.
  final String value;

  /// Largest font size of the number of a card as high as wide.
  static const double _tallNumberSize = 50;

  /// Least gap between the caption and the number.
  static const double _gap = 3;

  /// Height kept free for the number, whatever the caption takes.
  static const double _minNumberHeight = 15;

  @override
  String get _spoken => '$name: $value $unit';

  bool _isTall(Size size) => size.height >= size.width;

  EdgeInsetsDirectional _padding(Size size, bool oneLine) => _isTall(size)
      ? const EdgeInsetsDirectional.fromSTEB(18, 14, 8, 17)
      : oneLine
      ? const EdgeInsetsDirectional.fromSTEB(20, 12, 14, 14)
      : const EdgeInsetsDirectional.fromSTEB(20, 9, 14, 10);

  double _width(Size size) => size.width - _padding(size, true).horizontal;

  bool _fitsOneLine(_Typesetter type, Size size) =>
      type.widthOfSpan(type.running(name, unit, _tightNameSize * type.scale)) <=
      _width(size);

  _Caption _caption(_Typesetter type, Size size, bool oneLine) {
    if (!_isTall(size) && oneLine) {
      return type.fixed(
        type.running(name, unit, _tightNameSize * type.scale),
        width: _width(size),
        lines: 1,
      );
    }
    return type.caption(
      name,
      unit,
      width: _width(size),
      height:
          size.height -
          _padding(size, oneLine).vertical -
          _gap -
          _minNumberHeight,
    );
  }

  double _numberSizeIn(_Typesetter type, Size size, bool oneLine) => math.min(
    _isTall(size) ? _tallNumberSize : _numberSize,
    (size.height -
            _padding(size, oneLine).vertical -
            _gap -
            _caption(type, size, oneLine).height) /
        _Typesetter.numberHeight,
  );

  _Number _number(_Typesetter type, Size size, BentoStatLook look) =>
      type.number(
        value,
        width: _width(size),
        maxSize: _isTall(size)
            ? _numberSizeIn(type, size, look.captionOnOneLine)
            : look.numberSize,
        opticalSize: look.opticalSize,
      );

  @override
  double _opticalSizeIn(_Typesetter type, Size size, BentoStatLook look) =>
      _number(type, size, look).opticalSize;

  @override
  Widget _build(_Typesetter type, Size size, BentoStatLook look) => Padding(
    padding: _padding(size, look.captionOnOneLine),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        type.captionText(_caption(type, size, look.captionOnOneLine)),
        type.numberText(value, _number(type, size, look)),
      ],
    ),
  );
}

/// The number between its name and its unit, with [progress] as the outline
/// of the card.
class BentoStatOutlined extends BentoStat {
  /// Constructor.
  const BentoStatOutlined({
    required super.name,
    required super.unit,
    required super.color,
    required this.value,
    required this.progress,
    super.key,
  });

  /// The number.
  final String value;

  /// Share of the outline that is drawn, from 0 to 1.
  @override
  final double progress;

  static const double _maxNumberSize = 44;
  static const double _maxGap = 7;

  /// Largest text scale the outline leaves room for.
  static const double _maxScale = 1.15;

  /// Space beside a text at half the height, beside one near the round
  /// corners, and beside one of two lines, which reaches into them.
  static const double _side = 34;
  static const double _cornerSide = 38;
  static const double _tightCornerSide = 46;

  @override
  String get _spoken => '$name: $value $unit';

  @override
  Widget _build(_Typesetter type, Size size, BentoStatLook look) {
    final _Typesetter capped = type.withMaxScale(_maxScale);
    final bool oneLine =
        !name.contains(' ') ||
        capped.widthOf(name, capped.nameStyle(_oneLineSize)) <=
            size.width - _side;
    final double nameWidth = size.width - (oneLine ? _side : _tightCornerSide);
    final _Caption caption = capped.caption(
      name,
      '',
      width: nameWidth,
      height: size.height / 2,
      size: oneLine ? _tightNameSize : _oneLineSize,
    );
    final double unitWidth = size.width - _cornerSide;
    final _Caption period = capped.fixed(
      TextSpan(
        text: unit,
        style: capped.unitStyle(capped.unitSizeIn(unit, unitWidth)),
      ),
      width: unitWidth,
      lines: 1,
    );
    final double height =
        size.height -
        2 * (caption.height > capped.nameSize * 1.5 ? 16 : 14) -
        caption.height -
        period.height;
    final double gap = math.min(_maxGap, height * 0.14);
    return _AnimatedProgress(
      progress: progress,
      builder: (double progress) => CustomPaint(
        painter: _OutlinePainter(
          progress: progress,
          color: type.progressColor,
          trackColor: type.trackColor,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: (size.width - nameWidth) / 2,
              ),
              child: capped.captionText(caption, align: TextAlign.center),
            ),
            SizedBox(height: gap),
            Center(
              child: type.numberText(
                value,
                type.number(
                  value,
                  width: size.width - _side,
                  maxSize: math.min(
                    _maxNumberSize,
                    (height - 2 * gap) / _Typesetter.numberHeight,
                  ),
                  opticalSize: _opticalSizes.first,
                ),
              ),
            ),
            SizedBox(height: gap),
            capped.captionText(period, align: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// The name and the unit beside several values, each above its label.
class BentoStatValues extends BentoStat {
  /// Constructor.
  const BentoStatValues({
    required super.name,
    required super.unit,
    required super.color,
    required this.values,
    super.key,
  });

  /// The values, from left to right.
  final List<QPStatValue> values;

  static const double _maxSize = 24;
  static const double _minSize = 20;
  static const double _maxLabelSize = 14;
  static const double _maxGap = 16;
  static const double _minGap = 8;
  static const double _minCaptionWidth = 40;

  @override
  String get _spoken => <String>[
    '$name: ',
    for (final QPStatValue value in values)
      '${value.label} ${value.value} $unit',
  ].join('\n');

  @override
  Widget _build(_Typesetter type, Size size, BentoStatLook look) {
    final double inner = size.width - BentoStatInline._padding.horizontal;
    _Number number = (size: _maxSize, opticalSize: _opticalSizes.first);
    double gap = _maxGap;
    double labelSize = math.min(type.unitSize, _maxLabelSize);
    double columns() => <double>[
      for (final QPStatValue value in values)
        gap +
            math.max(
              type.widthOf(value.value, type.numberStyle(number)),
              type.widthOf(value.label, type.unitStyle(labelSize)),
            ),
    ].reduce((double a, double b) => a + b);

    final double word = math.max(
      _minCaptionWidth,
      type.longestWord(name, unit),
    );
    final double whole = math.max(
      word,
      type.widthOf(name, type.nameStyle(type.nameSize)),
    );
    while (gap > _minGap && inner - columns() < whole) {
      gap -= 1;
    }
    while (number.size > _minSize && inner - columns() < word) {
      number = (size: number.size - 1, opticalSize: number.opticalSize);
    }
    while (labelSize > _minTextSize && inner - columns() < word) {
      labelSize -= 0.5;
    }
    return Padding(
      padding: BentoStatInline._padding,
      child: Row(
        children: <Widget>[
          Expanded(
            child: type.captionText(
              type.caption(
                name,
                unit,
                width: inner - columns(),
                height: size.height - QPLayout.smallPadding,
              ),
            ),
          ),
          for (final QPStatValue value in values) ...<Widget>[
            SizedBox(width: gap),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                type.numberText(value.value, number),
                const SizedBox(height: QPLayout.space * 2),
                type.captionText(
                  type.fixed(
                    TextSpan(
                      text: value.label,
                      style: type.unitStyle(labelSize),
                    ),
                    width: double.infinity,
                    lines: 1,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Runs up to [progress] when it appears, and on to a new one.
class _AnimatedProgress extends StatelessWidget {
  const _AnimatedProgress({required this.progress, required this.builder});

  final double progress;
  final Widget Function(double progress) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: progress),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : QPLayout.transitionSlow * 2,
    curve: Curves.easeInOutCubicEmphasized,
    builder: (BuildContext context, double progress, _) => builder(progress),
  );
}

/// Draws progress along the edge of a bento card, clockwise from the top.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  static const double _stroke = 5;
  static const double _inset = 4;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    const double inset = _inset + _stroke / 2;
    const Radius radius = Radius.circular(QPLayout.bentoBorderRadius - inset);
    final Rect rect = (Offset.zero & size).deflate(inset);
    final Path path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - radius.x, rect.top)
      ..arcToPoint(rect.topRight + Offset(0, radius.y), radius: radius)
      ..lineTo(rect.right, rect.bottom - radius.y)
      ..arcToPoint(rect.bottomRight - Offset(radius.x, 0), radius: radius)
      ..lineTo(rect.left + radius.x, rect.bottom)
      ..arcToPoint(rect.bottomLeft - Offset(0, radius.y), radius: radius)
      ..lineTo(rect.left, rect.top + radius.y)
      ..arcToPoint(rect.topLeft + Offset(radius.x, 0), radius: radius)
      ..close();
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    if (progress >= 1) {
      canvas.drawPath(path, paint..color = color);
      return;
    }
    final ui.PathMetric metric = path.computeMetrics().first;
    // The round caps reach half a stroke past both ends of an arc.
    const double space = _gap + _stroke;
    final double free = metric.length - 2 * space;
    final double done = free * progress;
    canvas.drawPath(
      metric.extractPath(1.5 * space + done, metric.length - space / 2),
      paint..color = trackColor,
    );
    if (done > 0) {
      canvas.drawPath(
        metric.extractPath(space / 2, space / 2 + done),
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      color != oldDelegate.color ||
      trackColor != oldDelegate.trackColor;
}

/// Measures the texts of the stat cards and picks their sizes.
class _Typesetter {
  _Typesetter(BuildContext context, Color? color)
    : _texts = Theme.of(context).textTheme,
      _direction = Directionality.of(context),
      _bold = MediaQuery.boldTextOf(context),
      scale = MediaQuery.textScalerOf(context).scale(100) / 100,
      _nameColor = color ?? Theme.of(context).colorScheme.onSurface,
      _unitColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      progressColor = color ?? Theme.of(context).colorScheme.primary;

  const _Typesetter._(
    this._texts,
    this._direction,
    this._bold,
    this.scale,
    this._nameColor,
    this._unitColor,
    this.progressColor,
  );

  final TextTheme _texts;
  final TextDirection _direction;
  final bool _bold;
  final Color _nameColor;
  final Color _unitColor;

  /// Scale of the names and units; the numbers fill the card as it is.
  final double scale;

  /// Color of the progress made.
  final Color progressColor;

  /// Color of the progress to go.
  Color get trackColor => _nameColor.withValues(alpha: 0.2);

  /// Height of a number over its font size: that of its digits.
  static const double numberHeight = 0.74;

  /// Font size of the digits down to which a number narrows first.
  static const double _keptNumberSize = 40;

  /// Font size of a name with room.
  double get nameSize => _texts.emphasized.labelLarge!.fontSize! * scale;

  /// Font size of a unit with room.
  double get unitSize => _texts.bodySmall!.fontSize! * scale;

  /// This typesetter with the text scale capped at [maxScale].
  _Typesetter withMaxScale(double maxScale) =>
      _withScale(math.min(scale, maxScale));

  /// This typesetter with texts [factor] times as large.
  _Typesetter scaledBy(double factor) => _withScale(scale * factor);

  _Typesetter _withScale(double scale) => _Typesetter._(
    _texts,
    _direction,
    _bold,
    scale,
    _nameColor,
    _unitColor,
    progressColor,
  );

  /// Style of a name in [size].
  TextStyle nameStyle(double size) => _texts.emphasized.labelLarge!.copyWith(
    color: _nameColor,
    fontSize: size,
    height: 1.15,
    letterSpacing: 0,
  );

  /// Style of a unit in [size].
  TextStyle unitStyle(double size) => _texts.bodySmall!.copyWith(
    color: _unitColor,
    fontSize: size,
    height: 1.2,
    letterSpacing: 0.1,
    fontWeight: _bold ? FontWeight.bold : null,
  );

  /// Style of [number], whose lines are as high as its digits.
  TextStyle numberStyle(_Number number) {
    final TextStyle style = _texts.sporty.displayLarge!;
    return style.copyWith(
      color: _nameColor,
      fontSize: number.size,
      height: numberHeight,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: 0,
      fontVariations: <ui.FontVariation>[
        ...style.fontVariations!,
        ui.FontVariation('opsz', number.opticalSize),
      ],
    );
  }

  T _measure<T>(
    TextSpan text,
    T Function(TextPainter painter) read, {
    double width = double.infinity,
    int? lines,
  }) {
    final TextPainter painter = TextPainter(
      text: text,
      textDirection: _direction,
      maxLines: lines,
    )..layout(maxWidth: math.max(0, width));
    final T result = read(painter);
    painter.dispose();
    return result;
  }

  /// Width of [text] on one line.
  double widthOfSpan(TextSpan text) =>
      _measure(text, (TextPainter painter) => painter.width).ceilToDouble();

  /// Width of [text] in [style] on one line.
  double widthOf(String text, TextStyle style) =>
      widthOfSpan(TextSpan(text: text, style: style));

  /// Width of [name] in [size] over [unit], on a line each.
  double captionWidth(String name, String unit, double size) => math.max(
    widthOf(name, nameStyle(size)),
    widthOf(unit, unitStyle(math.min(size, unitSize))),
  );

  /// Width of the longest word of [text].
  double _wordWidth(TextSpan text) =>
      _measure(text, (TextPainter painter) => painter.minIntrinsicWidth);

  /// Width that keeps the longest word of [name] and the [unit] whole.
  double longestWord(String name, String unit) => math.max(
    _wordWidth(
      TextSpan(text: name, style: nameStyle(_oneLineSize * scale)),
    ).ceilToDouble(),
    widthOf(unit, unitStyle(unitSize)),
  );

  /// Font size in which [unit] fits [width].
  double unitSizeIn(String unit, double width) {
    final double whole = widthOf(unit, unitStyle(unitSize));
    return whole <= width
        ? unitSize
        : math.max(_minTextSize, unitSize * width / whole);
  }

  /// [name] in [size] and the [unit] after it, on the same line.
  TextSpan running(String name, String unit, double size) => TextSpan(
    children: <InlineSpan>[
      TextSpan(text: name, style: nameStyle(size)),
      if (unit.isNotEmpty)
        TextSpan(
          // The unit moves to the next line as a whole.
          text: ' ${unit.replaceAll(' ', '\u00A0')}',
          style: unitStyle(math.min(unitSize, size)),
        ),
    ],
  );

  /// [text] as it is, on at most [lines] lines of [width].
  _Caption fixed(TextSpan text, {required double width, required int lines}) =>
      (
        text: text,
        lines: lines,
        height: _measure(
          text,
          (TextPainter painter) => painter.height,
          width: width,
          lines: lines,
        ),
      );

  /// [name] and [unit], in the first of these that fits with whole words:
  /// on a line each, with the name on two lines, running on over two lines.
  _Caption caption(
    String name,
    String unit, {
    required double width,
    required double height,
    double? size,
  }) {
    final double largest = size == null ? nameSize : size * scale;
    final double tight = math.min(largest, _tightNameSize * scale);
    final int unitLines = unit.isEmpty ? 0 : 1;
    final TextStyle ofUnit = unitStyle(unitSizeIn(unit, width));

    TextSpan stacked(double size) => TextSpan(
      children: <InlineSpan>[
        TextSpan(text: name, style: nameStyle(size)),
        if (unit.isNotEmpty) TextSpan(text: '\n$unit', style: ofUnit),
      ],
    );

    _Caption? firstFit(
      TextSpan Function(double size) text,
      int lines, {
      required double from,
      required double to,
    }) {
      for (double size = from; size >= to; size -= 0.5) {
        // Laid out in [width], a broken word would count as two.
        if (_wordWidth(text(size)) > width) {
          continue;
        }
        final double? fit = _measure(
          text(size),
          (TextPainter painter) =>
              painter.didExceedMaxLines || painter.height > height
              ? null
              : painter.height,
          width: width,
          lines: lines,
        );
        if (fit != null) {
          return (text: text(size), lines: lines, height: fit);
        }
      }
      return null;
    }

    _Caption? wrapped({required double from, required double to}) =>
        firstFit(stacked, 2 + unitLines, from: from, to: to) ??
        firstFit(
          (double size) => running(name, unit, size),
          2,
          from: from,
          to: to,
        );

    return firstFit(
          stacked,
          1 + unitLines,
          from: largest,
          to: math.min(largest, _oneLineSize),
        ) ??
        wrapped(from: tight, to: _minTextSize) ??
        wrapped(from: _minTextSize, to: _leastTextSize) ??
        fixed(running(name, unit, _minTextSize), width: width, lines: 2);
  }

  /// The size in which [value] fits [width]: narrowed from [opticalSize] on,
  /// then smaller than [maxSize].
  _Number number(
    String value, {
    required double width,
    required double maxSize,
    required double opticalSize,
  }) {
    late _Number number;
    for (final double optical in _opticalSizes) {
      if (optical < opticalSize) {
        continue;
      }
      final double whole = widthOf(
        value,
        numberStyle((size: maxSize, opticalSize: optical)),
      );
      number = (
        size: whole <= width ? maxSize : maxSize * width / whole,
        opticalSize: optical,
      );
      if (number.size >= math.min(maxSize, _keptNumberSize)) {
        break;
      }
    }
    return number;
  }

  /// Text of [caption].
  Widget captionText(_Caption caption, {TextAlign? align}) => Text.rich(
    caption.text,
    maxLines: caption.lines,
    overflow: TextOverflow.ellipsis,
    textAlign: align,
    textScaler: TextScaler.noScaling,
  );

  /// Text of [value] in the size of [number].
  Widget numberText(String value, _Number number) => Text(
    value,
    style: numberStyle(number),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.visible,
    textScaler: TextScaler.noScaling,
  );
}

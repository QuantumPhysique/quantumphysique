/// TextTheme extensions used across QP apps.
library;

import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

/// Returns a copy of this [TextTheme] with the RobotoMono font family.
extension MonospaceExtension on TextTheme {
  /// A monospace variant of this text theme.
  TextTheme get monospace =>
      apply(fontFamily: 'packages/quantumphysique/RobotoMono');
}

/// Looks of a [TextTheme] beside its baseline styles.
enum QPFontVariant {
  /// The emphasized styles of Material 3 Expressive, such as
  /// [TextTheme.titleMediumEmphasized]: bold text at body, label and title
  /// sizes.
  emphasized,

  /// Bold, slanted and condensed, with a tall lowercase: headings and values
  /// that should stand out.
  sporty,

  /// Light and condensed, with a small lowercase and tall capitals and
  /// digits: large values that should not weigh on the page; too thin for
  /// body and label sizes.
  slender,
}

const List<ui.FontVariation> _sportyAxes = <ui.FontVariation>[
  ui.FontVariation('slnt', -5),
  ui.FontVariation('GRAD', 50),
  ui.FontVariation('wdth', 50),
  ui.FontVariation('XOPQ', 100),
  ui.FontVariation('YOPQ', 25),
  ui.FontVariation('YTLC', 570),
  ui.FontVariation('YTUC', 700),
  ui.FontVariation('YTAS', 740),
  ui.FontVariation('YTDE', -180),
  ui.FontVariation('YTFI', 700),
];

const List<ui.FontVariation> _slenderAxes = <ui.FontVariation>[
  ui.FontVariation('wdth', 25),
  ui.FontVariation('XTRA', 323),
  ui.FontVariation('YTLC', 416),
  ui.FontVariation('YTUC', 760),
  ui.FontVariation('YTAS', 854),
  ui.FontVariation('YTDE', -305),
  ui.FontVariation('YTFI', 788),
];

extension _TextThemeMap on TextTheme {
  /// The weight is set as [FontWeight] rather than as the `wght` axis, so
  /// that the platform's bold text setting still turns the text bold.
  TextTheme _variable(FontWeight weight, List<ui.FontVariation> axes) {
    TextStyle? ap(TextStyle? s) =>
        s?.copyWith(fontWeight: weight, fontVariations: axes);
    return TextTheme(
      displayLarge: ap(displayLarge),
      displayMedium: ap(displayMedium),
      displaySmall: ap(displaySmall),
      headlineLarge: ap(headlineLarge),
      headlineMedium: ap(headlineMedium),
      headlineSmall: ap(headlineSmall),
      titleLarge: ap(titleLarge),
      titleMedium: ap(titleMedium),
      titleSmall: ap(titleSmall),
      bodyLarge: ap(bodyLarge),
      bodyMedium: ap(bodyMedium),
      bodySmall: ap(bodySmall),
      labelLarge: ap(labelLarge),
      labelMedium: ap(labelMedium),
      labelSmall: ap(labelSmall),
    );
  }
}

/// Color-applying extensions on [TextStyle].
extension ColorTextThemeExtension on TextStyle {
  /// Returns a copy with [ColorScheme.onSecondaryContainer] color.
  TextStyle onSecondaryContainer(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.onSecondaryContainer);

  /// Returns a copy with [ColorScheme.onSurface] color.
  TextStyle onSurface(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.onSurface);

  /// Returns a copy with [ColorScheme.onSurfaceVariant] color.
  TextStyle onSurfaceVariant(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
}

/// The [QPFontVariant]s of a [TextTheme].
extension QPFontVariantExtension on TextTheme {
  /// This text theme in [variant]; [QPFontVariant.emphasized] is null where
  /// the typography has no emphasized styles.
  TextTheme variant(QPFontVariant variant) => switch (variant) {
    QPFontVariant.emphasized => TextTheme(
      displayLarge: displayLargeEmphasized,
      displayMedium: displayMediumEmphasized,
      displaySmall: displaySmallEmphasized,
      headlineLarge: headlineLargeEmphasized,
      headlineMedium: headlineMediumEmphasized,
      headlineSmall: headlineSmallEmphasized,
      titleLarge: titleLargeEmphasized,
      titleMedium: titleMediumEmphasized,
      titleSmall: titleSmallEmphasized,
      bodyLarge: bodyLargeEmphasized,
      bodyMedium: bodyMediumEmphasized,
      bodySmall: bodySmallEmphasized,
      labelLarge: labelLargeEmphasized,
      labelMedium: labelMediumEmphasized,
      labelSmall: labelSmallEmphasized,
    ),
    QPFontVariant.sporty => _variable(FontWeight.w700, _sportyAxes),
    QPFontVariant.slender => _variable(FontWeight.w300, _slenderAxes),
  };

  /// This text theme in [QPFontVariant.emphasized].
  TextTheme get emphasized => variant(QPFontVariant.emphasized);

  /// This text theme in [QPFontVariant.sporty].
  TextTheme get sporty => variant(QPFontVariant.sporty);

  /// This text theme in [QPFontVariant.slender].
  TextTheme get slender => variant(QPFontVariant.slender);
}

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/src/notifier/qp_notifier.dart';
import 'package:quantumphysique/src/notifier/qp_theme_builder.dart';
import 'package:quantumphysique/src/theme/qp_expressive.dart';
import 'package:quantumphysique/src/theme/qp_system_colors.dart';
import 'package:quantumphysique/src/types/contrast.dart';
import 'package:quantumphysique/src/types/scheme_variant.dart';
import 'package:quantumphysique/src/types/strings.dart';
import 'package:quantumphysique/src/utils/qp_color_utils.dart';

/// Holds the resolved colour + brightness parameters for one side of the
/// theme (light / dark / amoled) and exposes the corresponding [ThemeData]
/// together with shared layout constants.
class QPTheme {
  /// Default constructor.
  QPTheme({
    required this.seedColor,
    required this.brightness,
    required this.schemeVariant,
    this.isAmoled = false,
    this.contrast = 0.0,
    this.systemColors,
    this.expressive = false,
  });

  /// Returns a copy with the given fields replaced.
  QPTheme copyWith({
    Brightness? brightness,
    Color? seedColor,
    bool? isAmoled,
    double? contrast,
    DynamicSchemeVariant? schemeVariant,
    QPSystemColors? systemColors,
    bool? expressive,
  }) {
    return QPTheme(
      brightness: brightness ?? this.brightness,
      seedColor: seedColor ?? this.seedColor,
      isAmoled: isAmoled ?? this.isAmoled,
      contrast: contrast ?? this.contrast,
      schemeVariant: schemeVariant ?? this.schemeVariant,
      systemColors: systemColors ?? this.systemColors,
      expressive: expressive ?? this.expressive,
    );
  }

  /// Returns the [QPTheme] matching the current [Theme.of(context)] brightness,
  /// driven by the nearest [QPNotifier] in the widget tree.
  ///
  /// Returns `null` when no [QPNotifier] is registered.
  static QPTheme? of(BuildContext context) {
    final QPNotifier? notifier = Provider.of<QPNotifier?>(
      context,
      listen: false,
    );
    if (notifier == null) {
      return null;
    }
    final ThemeData theme = Theme.of(context);
    final bool isLight = theme.brightness == Brightness.light;
    final QPSystemColors? systemColors = notifier.activeSystemColors;
    final bool expressive = theme.extension<QPExpressiveExtension>() != null;
    if (isLight) {
      return QPTheme(
        seedColor: notifier.seedColor,
        brightness: Brightness.light,
        schemeVariant: notifier.schemeVariant.toDynamicSchemeVariant,
        contrast: notifier.contrastLevel.contrast,
        systemColors: systemColors,
        expressive: expressive,
      );
    }
    if (notifier.isAmoled) {
      return QPTheme(
        seedColor: notifier.seedColor,
        brightness: Brightness.dark,
        schemeVariant: notifier.schemeVariant.toDynamicSchemeVariant,
        contrast: notifier.contrastLevel.contrast,
        isAmoled: true,
        systemColors: systemColors,
        expressive: expressive,
      );
    }
    return QPTheme(
      seedColor: notifier.seedColor,
      brightness: Brightness.dark,
      schemeVariant: notifier.schemeVariant.toDynamicSchemeVariant,
      contrast: notifier.contrastLevel.contrast,
      systemColors: systemColors,
      expressive: expressive,
    );
  }

  /// Seed colour used for [ColorScheme] generation.
  late Color seedColor;

  /// Light or dark.
  late Brightness brightness;

  /// Material 3 dynamic colour scheme variant.
  late DynamicSchemeVariant schemeVariant;

  /// Whether AMOLED pure-black dark mode is active.
  late bool isAmoled;

  /// Contrast level in the range `[-1.0, 1.0]`.
  late double contrast;

  /// The colours reported by the operating system.
  ///
  /// Non-null only for [QPCustomTheme.system]; when set, [themeData] resolves
  /// every role from the system's palettes instead of seeding from
  /// [seedColor].
  QPSystemColors? systemColors;

  /// Whether the app opted into Material 3 Expressive, see
  /// `QPApp.expressive`.
  late bool expressive;

  // ── Layout constants ────────────────────────────────────────────────────────

  /// Standard card / dialog border radius in logical pixels.
  double get borderRadius => 16;

  /// Inner (chip / badge) border radius in logical pixels.
  double get innerBorderRadius => 4;

  /// Bento card border radius in logical pixels.
  double get bentoBorderRadius => 32;

  /// [ShapeBorder] matching [borderRadius].
  final RoundedRectangleBorder borderShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );

  /// [ShapeBorder] matching [innerBorderRadius].
  final RoundedRectangleBorder innerBorderShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(4),
  );

  /// [ShapeBorder] matching [bentoBorderRadius].
  final RoundedRectangleBorder bentoBorderShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(32),
  );

  /// Standard content padding in logical pixels.
  final double padding = 16;

  /// Padding inside a bento grid cell.
  final double bentoPadding = 8;

  /// Spacing between two adjacent elements.
  final double space = 2;

  /// Durations used for page / widget transitions.
  final QPTransitionDuration transitionDuration = const QPTransitionDuration(
    100,
    200,
    500,
  );

  /// How long a [SnackBar] stays visible.
  final Duration snackbarDuration = const Duration(seconds: 5);

  // ── Colour helpers ──────────────────────────────────────────────────────────

  /// Whether [brightness] is [Brightness.dark].
  bool get isDark => brightness == Brightness.dark;

  /// Threshold used to decide whether [seedColor] is achromatic.
  final double colorThreshold = 25 / 255;

  /// `true` when [seedColor] is a shade of grey (triggers monochrome scheme).
  bool get isGrey =>
      (seedColor.r - seedColor.g).abs() < colorThreshold &&
      (seedColor.g - seedColor.b).abs() < colorThreshold &&
      (seedColor.r - seedColor.b).abs() < colorThreshold;

  /// Fully configured [ThemeData] for this [QPTheme].
  ThemeData get themeData {
    final ThemeData theme = buildQPThemeData(
      seedColor: seedColor,
      brightness: brightness,
      schemeVariant: schemeVariant,
      contrast: contrast,
      isAmoled: isAmoled,
      isGrey: isGrey,
      systemColors: systemColors,
    );
    return expressive ? qpExpressiveTheme(theme) : theme;
  }

  /// Returns an AMOLED copy of this theme (pure-black background).
  QPTheme get amoled => copyWith(isAmoled: true);
}

// ── QPCustomTheme ─────────────────────────────────────────────────────────────

/// Built-in colour palettes available to all quantumphysique-based apps.
enum QPCustomTheme {
  /// Dynamically matches the Android 12+ system accent colour.
  system,

  /// Blue — the default palette.
  water,

  /// Deep pink / berry.
  berry,

  /// Warm sand / amber-brown.
  sand,

  /// Vivid red / fire.
  fire,

  /// Citrus yellow.
  lemon,

  /// Forest green.
  forest,

  /// Plum purple.
  plum,

  /// Teal.
  teal,

  /// Coffee brown.
  coffee,

  /// Bright amber.
  amber,
}

/// Behaviour for [QPCustomTheme].
extension QPCustomThemeExtension on QPCustomTheme {
  /// Static seed colour — does not require a [BuildContext].
  ///
  /// For [QPCustomTheme.system] this returns [Colors.black]; the actual
  /// dynamic colour is resolved at runtime via [QPNotifier.systemSeedColor].
  Color get seed => <QPCustomTheme, Color>{
    QPCustomTheme.system: Colors.black,
    QPCustomTheme.fire: const Color(0xFFb52528),
    QPCustomTheme.lemon: const Color(0xFF626200),
    QPCustomTheme.sand: const Color(0xFF7e5700),
    QPCustomTheme.water: const Color(0xFF0161a3),
    QPCustomTheme.forest: const Color(0xFF006e11),
    QPCustomTheme.berry: const Color(0xff8b4463),
    QPCustomTheme.plum: const Color(0xff8e4585),
    QPCustomTheme.teal: const Color(0xff008080),
    QPCustomTheme.coffee: const Color(0xff6F4E37),
    QPCustomTheme.amber: const Color(0xffFFBF00),
  }[this]!;

  /// Resolves the seed colour at runtime, honouring the system palette for
  /// [QPCustomTheme.system].
  Color seedColor(BuildContext context) {
    if (this == QPCustomTheme.system) {
      final QPNotifier notifier = Provider.of<QPNotifier>(
        context,
        listen: false,
      );
      return notifier.systemColorsAvailable
          ? notifier.systemSeedColor
          : Colors.black;
    }
    return seed;
  }

  /// Reads the current contrast level from the nearest [QPNotifier].
  double contrast(BuildContext context) =>
      Provider.of<QPNotifier>(context, listen: false).contrastLevel.contrast;

  /// Reads the current [DynamicSchemeVariant] from the nearest [QPNotifier].
  DynamicSchemeVariant schemeVariant(BuildContext context) =>
      Provider.of<QPNotifier>(
        context,
        listen: false,
      ).schemeVariant.toDynamicSchemeVariant;

  /// The system colours, for [QPCustomTheme.system] only.
  ///
  /// Keeps the other ten preview tiles on the seeded path.
  QPSystemColors? systemColors(BuildContext context) =>
      this == QPCustomTheme.system
      ? Provider.of<QPNotifier>(context, listen: false).systemColors
      : null;

  /// Builds the light-mode [QPTheme] for this palette.
  QPTheme light(BuildContext context) => QPTheme(
    seedColor: seedColor(context),
    brightness: Brightness.light,
    schemeVariant: schemeVariant(context),
    contrast: contrast(context),
    systemColors: systemColors(context),
  );

  /// Builds the dark-mode [QPTheme] for this palette.
  QPTheme dark(BuildContext context) => QPTheme(
    seedColor: seedColor(context),
    brightness: Brightness.dark,
    schemeVariant: schemeVariant(context),
    contrast: contrast(context),
    systemColors: systemColors(context),
  );

  /// Builds the AMOLED dark-mode [QPTheme] for this palette.
  QPTheme amoled(BuildContext context) => dark(context).amoled;

  /// The enum-value name without the class prefix.
  String get name => toString().split('.').last;
}

/// Parses a stored string back to a [QPCustomTheme].
extension QPCustomThemeParsing on String {
  /// Returns the matching [QPCustomTheme], or `null` if unrecognised.
  QPCustomTheme? toQPCustomTheme() {
    for (final QPCustomTheme theme in QPCustomTheme.values) {
      if (this == theme.name) {
        return theme;
      }
    }
    return null;
  }
}

// ── ThemeMode utilities ───────────────────────────────────────────────────────

/// The canonical ordered list of [ThemeMode] values used in QP apps.
const List<ThemeMode> orderedThemeModes = <ThemeMode>[
  ThemeMode.light,
  ThemeMode.system,
  ThemeMode.dark,
];

/// Parses the storage string representation back to a [ThemeMode].
extension QPThemeModeParsing on String {
  /// Converts the stored string (`'on'` / `'off'` / `'auto'`) to [ThemeMode].
  ThemeMode toThemeMode() => <String, ThemeMode>{
    'on': ThemeMode.dark,
    'off': ThemeMode.light,
    'auto': ThemeMode.system,
  }[this]!;
}

/// Encodes a [ThemeMode] to/from storage strings and provides display helpers.
extension QPThemeModeEncoding on ThemeMode {
  /// Converts this [ThemeMode] to its storage string.
  String toStorageString() => <ThemeMode, String>{
    ThemeMode.dark: 'on',
    ThemeMode.light: 'off',
    ThemeMode.system: 'auto',
  }[this]!;

  /// Returns the localised display name using [QPStrings].
  String nameLong(QPStrings strings) => <ThemeMode, String>{
    ThemeMode.dark: strings.darkModeDark,
    ThemeMode.light: strings.darkModeLight,
    ThemeMode.system: strings.darkModeAuto,
  }[this]!;

  /// Duotone icon for this [ThemeMode].
  IconData get icon => <ThemeMode, IconData>{
    ThemeMode.light: PhosphorIconsDuotone.sun,
    ThemeMode.dark: PhosphorIconsDuotone.moon,
    ThemeMode.system: PhosphorIconsDuotone.cloudSun,
  }[this]!;

  /// Filled icon for this [ThemeMode] (selected state).
  IconData get activeIcon => <ThemeMode, IconData>{
    ThemeMode.light: PhosphorIconsFill.sun,
    ThemeMode.dark: PhosphorIconsFill.moon,
    ThemeMode.system: PhosphorIconsFill.cloudSun,
  }[this]!;
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/src/notifier/qp_notifier.dart';
import 'package:quantumphysique/src/notifier/qp_theme_builder.dart';
import 'package:quantumphysique/src/theme/qp_theme.dart';
import 'package:quantumphysique/src/types/contrast.dart';
import 'package:quantumphysique/src/types/font.dart';
import 'package:quantumphysique/src/types/scheme_variant.dart';
import 'package:quantumphysique/src/types/strings.dart';
import 'package:quantumphysique/src/widgets/burger_theme.dart';
import 'package:quantumphysique/src/widgets/qp_button_group.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';
import 'package:quantumphysique/src/widgets/selection_carousel.dart';
import 'package:quantumphysique/src/widgets/sliver_app_bar_snap.dart';
import 'package:quantumphysique/src/widgets/tile_group/tile_group.dart';

/// Settings page for theme appearance.
///
/// Provides:
/// - [QPCustomTheme] palette selection carousel with [QPBurgerTheme] previews,
///   or a fully custom [paletteSection] widget when provided.
/// - Scheme-variant selection carousel with [QPBurgerTheme] previews, or a
///   custom [schemeVariantSection].
/// - Dark mode selector (light / system / dark).
/// - AMOLED pure-black toggle.
/// - Contrast slider.
class QPThemeSettingsPage extends StatelessWidget {
  /// Creates a [QPThemeSettingsPage].
  const QPThemeSettingsPage({
    required this.strings,
    this.paletteSection,
    this.schemeVariantSection,
    super.key,
  });

  /// Localised strings.
  final QPStrings strings;

  /// Optional widget that completely replaces the default palette-carousel
  /// section (the [QPWidgetGroup] titled [QPStrings.themePalette]).
  ///
  /// When omitted, shows a [QPCustomTheme] carousel with [QPBurgerTheme]
  /// colour previews.
  final Widget? paletteSection;

  /// Optional widget that completely replaces the default scheme-variant
  /// carousel section.
  final Widget? schemeVariantSection;

  @override
  Widget build(BuildContext context) {
    final QPNotifier notifier = Provider.of<QPNotifier>(context);
    final bool isDark =
        notifier.themeMode == ThemeMode.dark ||
        (notifier.themeMode == ThemeMode.system &&
            Theme.of(context).brightness == Brightness.dark);

    final List<Widget> sliverList = <Widget>[
      paletteSection ??
          QPWidgetGroup(
            title: strings.themePalette,
            children: <Widget>[
              SizedBox(
                width: MediaQuery.of(context).size.width,
                child: _PaletteCarousel(notifier: notifier, isDark: isDark),
              ),
            ],
          ),
      // With the palettes fixed by the system, four of the seven variants
      // resolve to the same colours, so the carousel would show identical
      // previews. Hide it while the system palette is selected; the stored
      // choice is untouched and returns with any other palette.
      if (notifier.theme != QPCustomTheme.system)
        schemeVariantSection ??
            QPWidgetGroup(
              title: strings.schemeVariant,
              children: <Widget>[
                SizedBox(
                  width: MediaQuery.of(context).size.width,
                  child: _SchemeVariantCarousel(
                    notifier: notifier,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
      QPWidgetGroup(
        title: strings.theme,
        children: <Widget>[
          _DarkModeListTile(strings: strings),
          _AmoledListTile(strings: strings),
          _ContrastLevelSetting(strings: strings),
        ],
      ),
    ];

    return Scaffold(
      body: QPSliverAppBarSnap(title: strings.theme, sliverlist: sliverList),
    );
  }
}

// ---------------------------------------------------------------------------
// Ordered theme modes
// ---------------------------------------------------------------------------

const List<ThemeMode> _orderedThemeModes = <ThemeMode>[
  ThemeMode.light,
  ThemeMode.system,
  ThemeMode.dark,
];

IconData _themeModeIcon(ThemeMode mode, {bool active = false}) {
  return switch (mode) {
    ThemeMode.light => active ? Icons.wb_sunny : Icons.wb_sunny_outlined,
    ThemeMode.dark => active ? Icons.dark_mode : Icons.dark_mode_outlined,
    ThemeMode.system =>
      active ? Icons.brightness_auto : Icons.brightness_auto_outlined,
  };
}

// ---------------------------------------------------------------------------
// Dark mode tile
// ---------------------------------------------------------------------------

class _DarkModeListTile extends StatelessWidget {
  const _DarkModeListTile({required this.strings});

  final QPStrings strings;

  String _modeName(ThemeMode mode) => switch (mode) {
    ThemeMode.light => strings.darkModeLight,
    ThemeMode.dark => strings.darkModeDark,
    ThemeMode.system => strings.darkModeAuto,
  };

  @override
  Widget build(BuildContext context) {
    return QPGroupedWidget(
      color: Theme.of(context).colorScheme.surfaceBright,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: QPLayout.padding,
          vertical: QPLayout.smallPadding,
        ),
        // The buttons go below the title where both do not fit in one row.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: QPLayout.padding,
          children: <Widget>[
            Text(
              strings.darkMode,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            QPButtonGroup<ThemeMode>(
              expanded: false,
              items: _orderedThemeModes,
              color: Theme.of(context).colorScheme.surfaceContainer,
              selected: Provider.of<QPNotifier>(context).themeMode,
              tooltipBuilder: _modeName,
              labelBuilder:
                  (BuildContext context, ThemeMode mode, bool selected) =>
                      Icon(_themeModeIcon(mode, active: selected)),
              onSelected: (ThemeMode mode) {
                Provider.of<QPNotifier>(context, listen: false).themeMode =
                    mode;
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AMOLED tile
// ---------------------------------------------------------------------------

class _AmoledListTile extends StatelessWidget {
  const _AmoledListTile({required this.strings});

  final QPStrings strings;

  @override
  Widget build(BuildContext context) {
    return QPGroupedWidget(
      color: Theme.of(context).colorScheme.surfaceBright,
      child: SwitchListTile(
        dense: true,
        title: Text(
          strings.amoled,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: QPLayout.padding,
        ),
        subtitle: Text(
          strings.amoledSubtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        value: Provider.of<QPNotifier>(context).isAmoled,
        onChanged: (bool value) {
          Provider.of<QPNotifier>(context, listen: false).isAmoled = value;
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Contrast slider
// ---------------------------------------------------------------------------

class _ContrastLevelSetting extends StatelessWidget {
  const _ContrastLevelSetting({required this.strings});

  final QPStrings strings;

  @override
  Widget build(BuildContext context) {
    const double halfPad = QPLayout.smallPadding;
    final QPNotifier notifier = Provider.of<QPNotifier>(context);
    return QPGroupedWidget(
      color: Theme.of(context).colorScheme.surfaceBright,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QPLayout.padding,
          halfPad,
          QPLayout.padding,
          halfPad,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Shrinks beside the slider rather than breaking inside a word.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  strings.highContrast,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
            Slider(
              value: notifier.contrastLevel.idx.toDouble(),
              divisions: QPContrast.values.length - 1,
              min: 0.0,
              max: (QPContrast.values.length - 1).toDouble(),
              label: notifier.contrastLevel.nameLong,
              onChanged: (double value) {
                Provider.of<QPNotifier>(context, listen: false).contrastLevel =
                    QPContrast.values[value.toInt()];
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Palette carousel
// ---------------------------------------------------------------------------

class _PaletteCarousel extends StatelessWidget {
  const _PaletteCarousel({required this.notifier, required this.isDark});

  final QPNotifier notifier;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final List<QPCustomTheme> themes = QPCustomTheme.values.toList();
    if (!notifier.systemColorsAvailable) {
      themes.remove(QPCustomTheme.system);
    }
    return QPSelectionCarousel<QPCustomTheme>(
      items: themes,
      isSelected: (QPCustomTheme t) => t == notifier.theme,
      onSelected: (QPCustomTheme t) => notifier.theme = t,
      previewBuilder: (BuildContext ctx, QPCustomTheme ctheme) {
        final QPTheme qpTheme = isDark ? ctheme.dark(ctx) : ctheme.light(ctx);
        final bool isSelected = ctheme == notifier.theme;
        return Padding(
          padding: const EdgeInsets.all(0.5 * QPLayout.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ctheme.name,
                  style: Theme.of(ctx).textTheme.emphasized.labelMedium?.apply(
                    color: isSelected
                        ? qpTheme.themeData.colorScheme.onPrimaryContainer
                        : qpTheme.themeData.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 0.5 * QPLayout.padding),
              QPBurgerTheme(
                colorScheme: qpTheme.themeData.colorScheme,
                isSelected: isSelected,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Scheme variant carousel
// ---------------------------------------------------------------------------

class _SchemeVariantCarousel extends StatelessWidget {
  const _SchemeVariantCarousel({required this.notifier, required this.isDark});

  final QPNotifier notifier;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return QPSelectionCarousel<QPSchemeVariant>(
      items: QPSchemeVariant.values,
      isSelected: (QPSchemeVariant v) => v == notifier.schemeVariant,
      onSelected: (QPSchemeVariant v) => notifier.schemeVariant = v,
      previewBuilder: (BuildContext ctx, QPSchemeVariant variant) {
        final bool isSelected = variant == notifier.schemeVariant;
        final ThemeData td = buildQPThemeData(
          seedColor: notifier.seedColor,
          brightness: isDark ? Brightness.dark : Brightness.light,
          schemeVariant: variant.toDynamicSchemeVariant,
          contrast: notifier.contrastLevel.contrast,
        );
        return Padding(
          padding: const EdgeInsets.all(0.5 * QPLayout.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  variant.name,
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: isSelected
                        ? td.colorScheme.onPrimaryContainer
                        : td.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 0.5 * QPLayout.padding),
              QPBurgerTheme(
                colorScheme: td.colorScheme,
                isSelected: isSelected,
              ),
            ],
          ),
        );
      },
    );
  }
}

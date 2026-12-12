import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/src/theme/qp_adaptive.dart';
import 'package:quantumphysique/src/types/icons.dart';
import 'package:quantumphysique/src/types/string_extension.dart';
import 'package:quantumphysique/src/types/strings.dart';
import 'package:quantumphysique/src/types/window_size.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';
import 'package:quantumphysique/src/widgets/sliver_app_bar_snap.dart';
import 'package:quantumphysique/src/widgets/tile_group/tile_group.dart';

/// A single entry in a [QPSettingsGroup].
class QPSettingsTile {
  /// Creates a [QPSettingsTile] that runs [onTap] or opens [pageBuilder].
  const QPSettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.pageBuilder,
  }) : assert(
         onTap == null || pageBuilder == null,
         'A tile either runs onTap or opens a page.',
       );

  /// Leading icon.
  final IconData icon;

  /// Tile title.
  final String title;

  /// Tile subtitle.
  final String subtitle;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  /// Builds the page the tile opens.
  final WidgetBuilder? pageBuilder;
}

/// A titled group of [QPSettingsTile]s displayed in the overview page.
class QPSettingsGroup {
  /// Creates a [QPSettingsGroup].
  const QPSettingsGroup({required this.title, required this.tiles});

  /// Section title.
  final String title;

  /// Tiles in this group.
  final List<QPSettingsTile> tiles;
}

/// Settings overview page composed of [QPSettingsGroup] sections.
///
/// Apps build the [groups] list, optionally prepend a [headerWidget]
/// (e.g. a donation banner), and optionally append a [footerWidget].
///
/// A tile's [QPSettingsTile.pageBuilder] page is pushed in compact and medium
/// windows. In expanded and wider ones it shows beside the list, as
/// Material's list-detail layout recommends for settings, with the first such
/// tile selected at first. There, the page is the first route of a navigator
/// of its own, so it closes dialogs and leaves the settings through the root
/// navigator: `Navigator.of(context, rootNavigator: true)`.
class QPSettingsOverviewPage extends StatefulWidget {
  /// Creates a [QPSettingsOverviewPage].
  const QPSettingsOverviewPage({
    required this.strings,
    required this.groups,
    this.headerWidget,
    this.footerWidget,
    super.key,
  });

  /// Localised strings.
  final QPStrings strings;

  /// Setting groups to display.
  final List<QPSettingsGroup> groups;

  /// Optional widget shown before the first group (e.g. [SettingsBanner]).
  final Widget? headerWidget;

  /// Optional widget shown after the last group (e.g. version text).
  final Widget? footerWidget;

  @override
  State<QPSettingsOverviewPage> createState() => _QPSettingsOverviewPageState();
}

class _QPSettingsOverviewPageState extends State<QPSettingsOverviewPage> {
  /// Tile whose page was opened last, by group and tile index.
  ({int group, int tile})? _selected;

  // A fresh navigator per selected page, so that back first leaves the pages
  // pushed inside the detail pane.
  GlobalKey<NavigatorState> _detailKey = GlobalKey<NavigatorState>();

  /// The page pushed over the list while the window is too narrow for both.
  Route<void>? _detailRoute;

  /// Whether the last build showed two panes; null before the first.
  bool? _wasTwoPane;

  ({int group, int tile})? get _firstPage {
    for (int g = 0; g < widget.groups.length; g++) {
      for (int t = 0; t < widget.groups[g].tiles.length; t++) {
        if (widget.groups[g].tiles[t].pageBuilder != null) {
          return (group: g, tile: t);
        }
      }
    }
    return null;
  }

  /// The page [index] opens, or null if it names no tile with a page.
  WidgetBuilder? _pageOf(({int group, int tile})? index) {
    if (index == null ||
        index.group >= widget.groups.length ||
        index.tile >= widget.groups[index.group].tiles.length) {
      return null;
    }
    return widget.groups[index.group].tiles[index.tile].pageBuilder;
  }

  /// The tile whose page shows, by group and tile index.
  ({int group, int tile})? get _shown =>
      _pageOf(_selected) != null ? _selected : _firstPage;

  void _open(({int group, int tile}) index, {required bool twoPane}) {
    final QPSettingsTile tile = widget.groups[index.group].tiles[index.tile];
    if (tile.pageBuilder == null) {
      tile.onTap?.call();
      return;
    }
    if (index != _shown) {
      setState(() {
        _selected = index;
        _detailKey = GlobalKey<NavigatorState>();
      });
    } else {
      // Already shown, maybe as the default: keep the pane and what it holds.
      _selected = index;
    }
    if (!twoPane) {
      _pushDetail(tile.pageBuilder!);
    }
  }

  void _pushDetail(WidgetBuilder page) {
    final Route<void> route = MaterialPageRoute<void>(builder: page);
    _detailRoute = route;
    Navigator.of(context).push<void>(route).whenComplete(() {
      if (_detailRoute == route) {
        _detailRoute = null;
      }
    });
  }

  /// Keeps the page the user opened in view when the window changes between
  /// one and two panes, as Material's list-detail layout asks.
  void _onPanesChanged({required bool twoPane}) {
    if (twoPane) {
      // Not under a dialog or a page it opened, which would lose their state.
      if (_detailRoute?.isCurrent ?? false) {
        Navigator.of(context).pop();
      }
      return;
    }
    final WidgetBuilder? page = _pageOf(_selected);
    if (page != null && _detailRoute == null) {
      _pushDetail(page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final QPWindowSize size = QPWindowSize.of(context);
    final ({int group, int tile})? selected = _shown;
    final bool twoPane =
        size.isAtLeast(QPWindowSize.expanded) && selected != null;
    if (_wasTwoPane != null && _wasTwoPane != twoPane) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _onPanesChanged(twoPane: twoPane);
        }
      });
    }
    _wasTwoPane = twoPane;

    final List<Widget> sliverList = <Widget>[
      if (widget.headerWidget != null) widget.headerWidget!,
      for (int g = 0; g < widget.groups.length; g++)
        QPWidgetGroup(
          title: widget.groups[g].title,
          children: <Widget>[
            for (int t = 0; t < widget.groups[g].tiles.length; t++)
              _SettingsTile(
                tile: widget.groups[g].tiles[t],
                selected: twoPane && selected == (group: g, tile: t),
                onTap: () => _open((group: g, tile: t), twoPane: twoPane),
              ),
          ],
        ),
      if (widget.footerWidget != null) widget.footerWidget!,
    ];
    final Widget list = QPSliverAppBarSnap(
      title: widget.strings.settings,
      sliverlist: sliverList,
    );
    if (!twoPane) {
      return Scaffold(body: list);
    }

    final WidgetBuilder page = _pageOf(selected)!;
    return Scaffold(
      body: Row(
        children: <Widget>[
          SizedBox(width: qpFixedPaneWidth(size), child: list),
          const SizedBox(width: qpPaneSpacing),
          Expanded(
            child: NavigatorPopHandler(
              onPopWithResult: (_) => _detailKey.currentState?.maybePop(),
              child: Navigator(
                key: _detailKey,
                onGenerateRoute: (RouteSettings settings) =>
                    MaterialPageRoute<void>(builder: page, settings: settings),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.tile,
    required this.selected,
    required this.onTap,
  });

  final QPSettingsTile tile;

  /// Whether the detail pane shows the page of [tile].
  final bool selected;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return QPGroupedListTile(
      selected: selected,
      color: selected
          ? colorScheme.secondaryContainer
          : colorScheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      leading: PPIcon(tile.icon, context),
      title: Text(
        tile.title.inCaps,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
      ),
      subtitle: Text(
        tile.subtitle.inCaps,
        style: Theme.of(context).textTheme.bodyMedium,
        maxLines: 1,
      ),
      onTap: tile.onTap == null && tile.pageBuilder == null ? null : onTap,
    );
  }
}

import 'dart:math';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/src/theme/qp_adaptive.dart';
import 'package:quantumphysique/src/types/icons.dart';
import 'package:quantumphysique/src/types/window_size.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';
import 'package:quantumphysique/src/widgets/qp_m3e_fab.dart';

/// Describes a single tab in a [QPHomePage].
class QPHomeTab {
  /// Creates a [QPHomeTab].
  const QPHomeTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.buildContent,
  });

  /// Icon shown when the tab is not selected.
  final Widget icon;

  /// Icon shown when the tab is selected.
  final Widget selectedIcon;

  /// Label displayed below the tab icon.
  final String label;

  /// Builds the page content for this tab.
  ///
  /// Receives the shared [TabController] so content widgets can synchronise
  /// their scroll / swipe with the navigation bar.
  final Widget Function(TabController tabController) buildContent;
}

/// Generic home scaffold for quantumphysique-based apps, adapting its
/// navigation to the window as Material 3 recommends.
///
/// Provides:
/// - Navigation between [tabs]: a [NavigationBar] at the bottom of compact
///   windows and of short ones, a [NavigationRail] with the FAB on top of
///   medium and wider windows.
/// - On expanded and wider windows, [supportingTabs] beside their main tab
///   instead of in the navigation, shown and hidden with a toggle in the app
///   bar; hidden at first.
/// - The FAB in the navigation rail, on every tab, as it covers no content
///   there.
/// - A [NestedScrollView] with a pinned [SliverAppBar] containing a settings
///   gear icon (leading) and an optional user icon (trailing action).
/// - An optional Material 3 medium FAB that animates in/out.
/// - A one-shot [onPostInit] hook fired after the first frame (useful for
///   showing a changelog on first launch).
///
/// ```dart
/// QPHomePage(
///   tabs: [
///     QPHomeTab(
///       icon: PPIcon(PhosphorIconsDuotone.house, context),
///       selectedIcon: PPIcon(PhosphorIconsFill.house, context),
///       label: 'Home',
///       buildContent: (_) => const MyHomeTab(),
///     ),
///   ],
///   settingsPageBuilder: (_) => const MySettingsPage(),
///   onFABPressed: _handleAdd,
///   fabOnFirstTabOnly: true,
///   fabTooltip: 'Add',
/// )
/// ```
class QPHomePage extends StatefulWidget {
  /// Creates a [QPHomePage].
  const QPHomePage({
    required this.tabs,
    required this.settingsPageBuilder,
    this.onUserPressed,
    this.onFABPressed,
    this.fabTooltip,
    this.fabOnFirstTabOnly = false,
    this.onPostInit,
    this.resizeToAvoidBottomInset = true,
    this.supportingTabs = const <int, int>{},
    super.key,
  });

  /// The tabs to navigate between.
  final List<QPHomeTab> tabs;

  /// Tabs, by index in [tabs], shown as a supporting pane beside their key.
  final Map<int, int> supportingTabs;

  /// Whether the body shrinks when the software keyboard appears.
  ///
  /// Set this to `false` when the tabs contain no text input of their own.
  /// A keyboard opened by a dialog on top of the home page would otherwise
  /// squeeze tab content that is sized to the viewport, and dialogs float
  /// above the keyboard regardless of this setting.
  final bool resizeToAvoidBottomInset;

  /// Builds the settings page navigated to when the gear icon is tapped.
  final WidgetBuilder settingsPageBuilder;

  /// Called when the user icon (top-right) is tapped.
  ///
  /// When `null` the user icon is not shown.
  final VoidCallback? onUserPressed;

  /// Called when the FAB is tapped.
  ///
  /// When `null` no FAB is rendered.
  final Future<void> Function()? onFABPressed;

  /// Tooltip shown on the FAB.
  final String? fabTooltip;

  /// When `true` the FAB above the content is only visible on tab index 0.
  final bool fabOnFirstTabOnly;

  /// Called once after the first frame with the current [BuildContext].
  ///
  /// Use this to show a one-shot changelog, onboarding prompt, etc.
  final void Function(BuildContext context)? onPostInit;

  @override
  State<QPHomePage> createState() => _QPHomePageState();
}

class _QPHomePageState extends State<QPHomePage> with TickerProviderStateMixin {
  int _selectedIndex = 0;

  /// Whether the supporting tab shows beside its main tab.
  bool _showSupportingTab = false;
  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  late final List<Widget> _activeTabs;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      vsync: this,
      length: widget.tabs.length,
      initialIndex: _selectedIndex,
    );
    _tabController.addListener(_onSlideTab);
    assert(
      widget.supportingTabs.entries.every(
        (MapEntry<int, int> entry) =>
            entry.key != entry.value &&
            !widget.supportingTabs.containsKey(entry.value) &&
            entry.value >= 0 &&
            entry.value < widget.tabs.length,
      ),
      'A supporting tab is a tab of its own and supports no other tab.',
    );
    assert(
      widget.supportingTabs.values.toSet().length ==
          widget.supportingTabs.length,
      'Each tab supports at most one other tab.',
    );
    // Keyed, so that a tab on screen keeps its state while the layout changes
    // between bar, rail and panes.
    _activeTabs = <Widget>[
      for (final QPHomeTab tab in widget.tabs)
        KeyedSubtree(key: GlobalKey(), child: tab.buildContent(_tabController)),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onPostInit?.call(context);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    _selectedIndex = index;
    _tabController.index = index;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutExpo,
    );
    setState(() {});
  }

  void _onSlideTab() {
    final int index = _tabController.index;
    if (index != _selectedIndex) {
      _onItemTapped(index);
    }
  }

  bool get _showFAB {
    if (widget.onFABPressed == null) {
      return false;
    }
    if (widget.fabOnFirstTabOnly) {
      return _selectedIndex == 0;
    }
    return true;
  }

  /// The tab whose pane a supporting [tab] is shown in, or [tab] itself.
  int _mainTabOf(int tab) {
    for (final MapEntry<int, int> entry in widget.supportingTabs.entries) {
      if (entry.value == tab) {
        return entry.key;
      }
    }
    return tab;
  }

  @override
  Widget build(BuildContext context) {
    final Size window = MediaQuery.sizeOf(context);
    final QPWindowSize size = QPWindowSize.fromWidth(window.width);
    if (!size.isAtLeast(QPWindowSize.medium) ||
        window.height < qpMinRailHeight) {
      return _buildWithBar(context);
    }
    final bool panes =
        size.isAtLeast(QPWindowSize.expanded) &&
        widget.supportingTabs.isNotEmpty;
    final List<int> destinations = <int>[
      for (int tab = 0; tab < widget.tabs.length; tab++)
        if (!panes || !widget.supportingTabs.containsValue(tab)) tab,
    ];
    final int mainTab = panes ? _mainTabOf(_selectedIndex) : _selectedIndex;
    if (mainTab != _selectedIndex) {
      // The selected tab is now a pane beside its main tab, which takes over
      // the selection once this frame is built.
      _showSupportingTab = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mainTabOf(_selectedIndex) != _selectedIndex) {
          _onItemTapped(_mainTabOf(_selectedIndex));
        }
      });
    }
    final int selected = destinations.indexOf(mainTab);
    final int? supportingTab = panes ? widget.supportingTabs[mainTab] : null;

    return Scaffold(
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      body: Row(
        children: <Widget>[
          NavigationRail(
            minWidth: qpRailWidth,
            groupAlignment: 0,
            labelType: NavigationRailLabelType.all,
            leading: widget.onFABPressed == null
                ? null
                : FloatingActionButton(
                    // A FAB in a navigation rail rests flat, per Material 3.
                    elevation: 0,
                    focusElevation: 0,
                    hoverElevation: 0,
                    highlightElevation: 0,
                    tooltip: widget.fabTooltip,
                    onPressed: () => widget.onFABPressed!(),
                    child: const Icon(PhosphorIconsRegular.plus),
                  ),
            selectedIndex: selected,
            onDestinationSelected: (int index) =>
                _onItemTapped(destinations[index]),
            destinations: <NavigationRailDestination>[
              for (final int tab in destinations)
                NavigationRailDestination(
                  icon: widget.tabs[tab].icon,
                  selectedIcon: widget.tabs[tab].selectedIcon,
                  label: Text(widget.tabs[tab].label),
                ),
            ],
          ),
          Expanded(
            child: _scrollView(
              context,
              panes
                  ? _buildPanes(destinations, selected)
                  : TabBarView(
                      controller: _tabController,
                      children: _activeTabs,
                    ),
              toggle: supportingTab == null
                  ? null
                  : IconButton(
                      isSelected: _showSupportingTab,
                      icon: widget.tabs[supportingTab].icon,
                      selectedIcon: widget.tabs[supportingTab].selectedIcon,
                      tooltip: widget.tabs[supportingTab].label,
                      onPressed: () => setState(
                        () => _showSupportingTab = !_showSupportingTab,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// The [destinations], one shown at a time, each tab beside its supporting
  /// tab.
  Widget _buildPanes(List<int> destinations, int selected) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ({double spacing, double width}) supporting = _supportingPane(
          context,
          constraints.maxWidth,
        );
        return IndexedStack(
          index: selected,
          sizing: StackFit.expand,
          children: <Widget>[
            for (int index = 0; index < destinations.length; index++)
              TickerMode(
                enabled: index == selected,
                // Only the shown destination scrolls with the app bar; hidden
                // ones would move along with it.
                child: index == selected
                    ? PrimaryScrollController(
                        controller: PrimaryScrollController.of(context),
                        child: _destination(destinations[index], supporting),
                      )
                    : PrimaryScrollController.none(
                        child: _destination(destinations[index], supporting),
                      ),
              ),
          ],
        );
      },
    );
  }

  /// The [tab] of a destination, beside its supporting tab if it has one.
  Widget _destination(int tab, ({double spacing, double width}) supporting) {
    return switch (widget.supportingTabs[tab]) {
      final int supportingTab => Row(
        children: <Widget>[
          Expanded(child: _activeTabs[tab]),
          // Slides in and out, laid out at its full width all along so that it
          // keeps its state while hidden.
          AnimatedContainer(
            duration: QPLayout.transitionSlow,
            curve: Curves.easeInOutCubicEmphasized,
            width: _showSupportingTab
                ? supporting.spacing + supporting.width
                : 0,
            child: ClipRect(
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                minWidth: supporting.spacing + supporting.width,
                maxWidth: supporting.spacing + supporting.width,
                child: TickerMode(
                  enabled: _showSupportingTab,
                  child: ExcludeFocus(
                    excluding: !_showSupportingTab,
                    child: ExcludeSemantics(
                      excluding: !_showSupportingTab,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: supporting.spacing,
                        ),
                        // Scrolls on its own, not along with the main pane.
                        child: PrimaryScrollController.none(
                          child: _activeTabs[supportingTab],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      null => _activeTabs[tab],
    };
  }

  /// Width of the supporting pane in a body [width] wide and its spacing to
  /// the main pane: Material's fixed supporting pane, or the part beyond a
  /// separating fold, which no pane may straddle.
  ({double spacing, double width}) _supportingPane(
    BuildContext context,
    double width,
  ) {
    final Size window = MediaQuery.sizeOf(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    // The body reaches the window edge opposite the rail.
    final double bodyStart = rtl ? 0 : window.width - width;
    for (final DisplayFeature feature in MediaQuery.displayFeaturesOf(
      context,
    )) {
      final bool separating =
          feature.type == DisplayFeatureType.hinge ||
          feature.state == DisplayFeatureState.postureHalfOpened;
      final double center = feature.bounds.center.dx - bodyStart;
      if (separating &&
          feature.bounds.height > feature.bounds.width &&
          center > 0 &&
          center < width) {
        final double spacing = max(qpPaneSpacing, feature.bounds.width);
        return (
          spacing: spacing,
          width: (rtl ? center : width - center) - spacing / 2,
        );
      }
    }
    return (
      spacing: qpPaneSpacing,
      width: qpFixedPaneWidth(QPWindowSize.fromWidth(window.width)),
    );
  }

  Widget _buildWithBar(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: <NavigationDestination>[
          for (final QPHomeTab tab in widget.tabs)
            NavigationDestination(
              icon: tab.icon,
              selectedIcon: tab.selectedIcon,
              label: tab.label,
            ),
        ],
      ),
      body: _scrollView(
        context,
        TabBarView(controller: _tabController, children: _activeTabs),
      ),
      floatingActionButton: widget.onFABPressed != null
          ? AnimatedContainer(
              alignment: Alignment.center,
              height: _showFAB ? 80.0 : 0.0,
              width: 80.0,
              duration: const Duration(milliseconds: 200),
              child: M3EFloatingActionButton.medium(
                onPressed: () => widget.onFABPressed!(),
                tooltip: widget.fabTooltip,
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  /// [body] below the pinned app bar with the settings and user icons, and
  /// the [toggle] of a supporting pane.
  Widget _scrollView(BuildContext context, Widget body, {Widget? toggle}) {
    return NestedScrollView(
      controller: _scrollController,
      headerSliverBuilder: (BuildContext context, bool _) {
        return <Widget>[
          SliverOverlapAbsorber(
            sliver: SliverSafeArea(
              top: false,
              sliver: SliverAppBar(
                pinned: true,
                leading: IconButton(
                  icon: PPIcon(PhosphorIconsDuotone.gear, context),
                  onPressed: () => Navigator.of(context).push<dynamic>(
                    MaterialPageRoute<Widget>(
                      builder: widget.settingsPageBuilder,
                    ),
                  ),
                ),
                actions: <Widget>[
                  ?toggle,
                  if (widget.onUserPressed != null)
                    IconButton(
                      icon: PPIcon(PhosphorIconsDuotone.userCircle, context),
                      onPressed: widget.onUserPressed,
                    ),
                ],
                elevation: Theme.of(context).bottomAppBarTheme.elevation,
              ),
            ),
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
        ];
      },
      body: body,
    );
  }
}

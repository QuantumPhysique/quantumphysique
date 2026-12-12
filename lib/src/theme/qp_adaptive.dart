import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/src/types/window_size.dart';

/// Width of the collapsed navigation rail of Material 3 Expressive, in dp.
const double qpRailWidth = 96;

/// Shortest window, in dp, that gets a navigation rail when wide enough;
/// shorter ones, such as phones in landscape, keep the navigation bar.
const double qpMinRailHeight = 480;

/// Space between two panes, in dp.
const double qpPaneSpacing = 24;

/// Width of the fixed pane of a two-pane layout in a window of [size], in dp:
/// a settings list or a supporting pane.
double qpFixedPaneWidth(QPWindowSize size) =>
    size.isAtLeast(QPWindowSize.large) ? 412 : 360;

/// Widest a list of settings gets, in dp, so that it does not stretch across
/// wide windows.
const double qpMaxListWidth = 640;

/// Narrowest width of one section of a bento grid, in dp: the content width
/// of the smallest phones, which the cards are designed for.
const double qpMinBentoSectionWidth = 320;

/// Widths of a dialog: Material 3's minimum, and its maximum, which keeps
/// dialogs from stretching across wide windows.
const BoxConstraints qpDialogConstraints = BoxConstraints(
  minWidth: 280,
  maxWidth: 560,
);

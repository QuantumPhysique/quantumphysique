import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/src/theme/qp_adaptive.dart';
import 'package:quantumphysique/src/widgets/bento_card.dart';
import 'package:quantumphysique/src/widgets/bento_stat.dart';
import 'package:quantumphysique/src/widgets/qp_layout.dart';

/// Computed position and size for a single [QPBentoCard] within the grid.
class _BentoPlacement {
  _BentoPlacement({
    required this.card,
    required this.column,
    required this.row,
  });

  final QPBentoCard card;
  final int column;
  final int row;
}

/// A bento-style grid layout that auto-arranges [QPBentoCard] children.
///
/// Wide enough for more than one section of [columns] columns, the grid
/// lays out its rows in sections side by side, in reading direction, so that
/// the cards keep their size.
class QPBentoGrid extends StatelessWidget {
  /// Constructor.
  const QPBentoGrid({required this.children, this.columns = 12, super.key});

  /// Cards to lay out.
  final List<QPBentoCard> children;

  /// Total number of columns in the grid.
  final int columns;

  /// Pack cards using a 2D first-fit algorithm.
  List<_BentoPlacement> _computePlacements(double gap) {
    final int initialRows = children.length * 2;
    final List<List<bool>> grid = List<List<bool>>.generate(
      initialRows,
      (_) => List<bool>.filled(columns, false),
    );

    final List<_BentoPlacement> placements = <_BentoPlacement>[];

    for (final QPBentoCard card in children) {
      final int colSpan = card.columnSpan.clamp(1, columns);
      final int rowSpan = card.rowSpan.clamp(1, 100);

      bool placed = false;
      for (int row = 0; !placed; row++) {
        while (row + rowSpan > grid.length) {
          grid.add(List<bool>.filled(columns, false));
        }
        for (int col = 0; col <= columns - colSpan; col++) {
          if (_fits(grid, row, col, rowSpan, colSpan)) {
            placements.add(_BentoPlacement(card: card, column: col, row: row));
            _occupy(grid, row, col, rowSpan, colSpan);
            placed = true;
            break;
          }
        }
      }
    }

    return placements;
  }

  static bool _fits(
    List<List<bool>> grid,
    int row,
    int col,
    int rowSpan,
    int colSpan,
  ) {
    for (int r = row; r < row + rowSpan; r++) {
      for (int c = col; c < col + colSpan; c++) {
        if (grid[r][c]) {
          return false;
        }
      }
    }
    return true;
  }

  static void _occupy(
    List<List<bool>> grid,
    int row,
    int col,
    int rowSpan,
    int colSpan,
  ) {
    for (int r = row; r < row + rowSpan; r++) {
      for (int c = col; c < col + colSpan; c++) {
        grid[r][c] = true;
      }
    }
  }

  /// The rows of [placements] in [rowCount] rows as bands that no card
  /// crosses, by first row and row count, top to bottom.
  static List<({int start, int rows})> _bands(
    List<_BentoPlacement> placements,
    int rowCount,
  ) {
    final List<({int start, int rows})> bands = <({int start, int rows})>[];
    int start = 0;
    for (int row = 1; row <= rowCount; row++) {
      final bool crossed = placements.any(
        (_BentoPlacement p) =>
            p.row < row && row < p.row + p.card.rowSpan.clamp(1, 100),
      );
      if (!crossed) {
        bands.add((start: start, rows: row - start));
        start = row;
      }
    }
    return bands;
  }

  /// The index of the first band of each of [sections] in [bands], splitting
  /// them in reading order so that the tallest section is as short as can be.
  static List<int> _sectionStarts(
    List<({int start, int rows})> bands,
    int sections,
  ) {
    // tallest[k][i]: the least height of the tallest section when the first
    // i bands fill k + 1 sections; from[k][i]: where that last section starts.
    final int n = bands.length;
    final List<int> sums = <int>[0];
    for (final ({int start, int rows}) band in bands) {
      sums.add(sums.last + band.rows);
    }
    final List<List<int>> tallest = List<List<int>>.generate(
      sections,
      (int k) => List<int>.filled(n + 1, k == 0 ? 0 : 1 << 30),
    );
    final List<List<int>> from = List<List<int>>.generate(
      sections,
      (_) => List<int>.filled(n + 1, 0),
    );
    for (int i = 0; i <= n; i++) {
      tallest[0][i] = sums[i];
    }
    for (int k = 1; k < sections; k++) {
      for (int i = 0; i <= n; i++) {
        for (int j = 0; j <= i; j++) {
          final int height = max(tallest[k - 1][j], sums[i] - sums[j]);
          // On a tie the later split wins, which leaves empty sections last.
          if (height <= tallest[k][i]) {
            tallest[k][i] = height;
            from[k][i] = j;
          }
        }
      }
    }
    final List<int> starts = List<int>.filled(sections, 0);
    int end = n;
    for (int k = sections - 1; k > 0; k--) {
      starts[k] = from[k][end];
      end = starts[k];
    }
    return starts;
  }

  @override
  Widget build(BuildContext context) {
    const double gap = QPLayout.bentoPadding;
    const double outerPadding = QPLayout.padding;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: outerPadding),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Unbounded, as in a horizontal scroll view, the grid spans the
          // window.
          final double width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width - 2 * outerPadding;
          final int sections = max(
            1,
            ((width + gap) / (qpMinBentoSectionWidth + gap)).floor(),
          );
          final double sectionWidth = (width - (sections - 1) * gap) / sections;
          final double cellSize =
              (sectionWidth - (columns - 1) * gap) / columns;

          final List<_BentoPlacement> placements = _computePlacements(gap);
          int rowCount = 0;
          for (final _BentoPlacement p in placements) {
            rowCount = max(rowCount, p.row + p.card.rowSpan.clamp(1, 100));
          }
          final List<({int start, int rows})> bands = _bands(
            placements,
            rowCount,
          );
          final List<int> starts = _sectionStarts(bands, sections);

          // Where each grid row lands: its section and its row there.
          final List<({int section, int row})> rowPosition =
              <({int section, int row})>[];
          int sectionRows = 0;
          for (int section = 0; section < sections; section++) {
            final int end = section + 1 < sections
                ? starts[section + 1]
                : bands.length;
            int row = 0;
            for (int b = starts[section]; b < end; b++) {
              for (int r = 0; r < bands[b].rows; r++) {
                rowPosition.add((section: section, row: row++));
              }
            }
            sectionRows = max(sectionRows, row);
          }

          final double totalHeight = sectionRows > 0
              ? sectionRows * cellSize + (sectionRows - 1) * gap
              : 0;

          Size sizeOf(QPBentoCard card) {
            final int rows = card.rowSpan.clamp(1, 100);
            return Size(
              card.columnSpan * cellSize + (card.columnSpan - 1) * gap,
              rows * cellSize + (rows - 1) * gap,
            );
          }

          return SizedBox(
            height: totalHeight,
            child: BentoStatScope(
              look: bentoStatLook(context, <(BentoStat, Size)>[
                for (final QPBentoCard card in children)
                  if (card.child case final BentoStat stat)
                    (stat, sizeOf(card)),
              ]),
              child: Stack(
                children: <Widget>[
                  for (final _BentoPlacement p in placements)
                    PositionedDirectional(
                      start:
                          rowPosition[p.row].section * (sectionWidth + gap) +
                          p.column * (cellSize + gap),
                      top: rowPosition[p.row].row * (cellSize + gap),
                      width: sizeOf(p.card).width,
                      height: sizeOf(p.card).height,
                      child: p.card,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

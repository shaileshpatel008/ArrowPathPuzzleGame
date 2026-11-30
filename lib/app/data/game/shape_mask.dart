import 'dart:typed_data';

/// Which cells of a rectangular grid belong to a shaped board.
class ShapeMask {
  ShapeMask(this.rows, this.cols, Uint8List bits)
    : assert(bits.length == rows * cols, 'mask size mismatch'),
      _bits = bits,
      count = bits.where((b) => b != 0).length;

  /// Builds a mask by asking [inside] about every cell.
  factory ShapeMask.build(
    int rows,
    int cols,
    bool Function(int row, int col) inside,
  ) {
    final bits = Uint8List(rows * cols);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (inside(r, c)) bits[r * cols + c] = 1;
      }
    }
    return ShapeMask(rows, cols, bits);
  }

  /// Parses rows of `#` (inside) and `.` (outside).
  factory ShapeMask.fromArt(List<String> art) {
    final rows = art.length;
    final cols = art.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    return ShapeMask.build(rows, cols, (r, c) {
      final line = art[r];
      return c < line.length && line[c] == '#';
    });
  }

  final int rows;
  final int cols;
  final Uint8List _bits;

  /// Number of cells inside the shape.
  final int count;

  bool contains(int row, int col) =>
      row >= 0 &&
      row < rows &&
      col >= 0 &&
      col < cols &&
      _bits[row * cols + col] != 0;

  bool containsIndex(int index) => _bits[index] != 0;

  /// Nearest-neighbour rescale (used to grow pixel-art shapes).
  ShapeMask scaled(int newRows, int newCols) => ShapeMask.build(
    newRows,
    newCols,
    (r, c) => contains((r * rows) ~/ newRows, (c * cols) ~/ newCols),
  );

  /// Trims empty border rows/columns, then pads to a square with a ring of
  /// [margin] empty cells.
  ShapeMask normalized({int margin = 0}) {
    var top = rows, bottom = -1, left = cols, right = -1;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (!contains(r, c)) continue;
        if (r < top) top = r;
        if (r > bottom) bottom = r;
        if (c < left) left = c;
        if (c > right) right = c;
      }
    }
    if (bottom < 0) return this;
    final h = bottom - top + 1;
    final w = right - left + 1;
    final side = (h > w ? h : w) + margin * 2;
    final offR = top - margin - (side - margin * 2 - h) ~/ 2;
    final offC = left - margin - (side - margin * 2 - w) ~/ 2;
    return ShapeMask.build(side, side, (r, c) => contains(r + offR, c + offC));
  }

  /// Compact `0/1` string, handy in tests and debugging.
  String encode() => _bits.map((b) => b == 0 ? '0' : '1').join();
}

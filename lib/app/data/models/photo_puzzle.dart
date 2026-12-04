import 'dart:typed_data';
import 'dart:ui' as ui;

import '../game/shape_mask.dart';
import 'level_result.dart';

/// A player's own photo turned into a board. Only a tiny grid of colours is
/// kept (on the device); the photo itself is never stored or sent anywhere.
class PhotoPuzzle {
  const PhotoPuzzle({
    required this.number,
    required this.cols,
    required this.rows,
    required this.colors,
  });

  /// 1 for the player's first photo, 2 for the next…
  final int number;
  final int cols;
  final int rows;

  /// One ARGB colour per cell, row by row.
  final List<int> colors;

  static const gridCols = 16;
  static const minRows = 12;
  static const maxRows = 22;

  GameArgs get args => GameArgs.photo(number, cols, rows);

  ShapeMask get mask => ShapeMask.build(rows, cols, (_, _) => true);

  String encode() =>
      '$number;$cols;$rows;'
      '${colors.map((c) => (c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')).join()}';

  static PhotoPuzzle? decode(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(';');
    if (parts.length != 4) return null;
    final number = int.tryParse(parts[0]);
    final cols = int.tryParse(parts[1]);
    final rows = int.tryParse(parts[2]);
    final hex = parts[3];
    if (number == null || cols == null || rows == null) return null;
    if (cols <= 0 || rows <= 0 || hex.length != cols * rows * 6) return null;
    final colors = <int>[];
    for (var i = 0; i < hex.length; i += 6) {
      final v = int.tryParse(hex.substring(i, i + 6), radix: 16);
      if (v == null) return null;
      colors.add(0xFF000000 | v);
    }
    return PhotoPuzzle(number: number, cols: cols, rows: rows, colors: colors);
  }

  /// Rows for a photo of [width]×[height]: keeps the photo's shape, within
  /// what fits on a phone.
  static int rowsFor(int width, int height) =>
      (gridCols * height / width).round().clamp(minRows, maxRows);

  /// Shrinks an encoded image (PNG/JPEG) to the board grid: crops the middle
  /// to the board's shape, averages each cell and brightens the colours a
  /// little so the pixel art pops.
  static Future<PhotoPuzzle> fromImage(Uint8List bytes, int number) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    final w = image.width, h = image.height;
    const cols = gridCols;
    final rows = rowsFor(w, h);
    // Crop the centre to the grid's aspect ratio.
    final want = cols / rows;
    var src = ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    if (w / h > want) {
      final cw = h * want;
      src = ui.Rect.fromLTWH((w - cw) / 2, 0, cw, h.toDouble());
    } else {
      final ch = w / want;
      src = ui.Rect.fromLTWH(0, (h - ch) / 2, w.toDouble(), ch);
    }
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(
      image,
      src,
      ui.Rect.fromLTWH(0, 0, cols.toDouble(), rows.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final small = await rec.endRecording().toImage(cols, rows);
    final data = (await small.toByteData())!;
    image.dispose();
    small.dispose();
    final colors = <int>[];
    for (var i = 0; i < cols * rows; i++) {
      colors.add(
        _pop(
          data.getUint8(i * 4),
          data.getUint8(i * 4 + 1),
          data.getUint8(i * 4 + 2),
        ),
      );
    }
    return PhotoPuzzle(number: number, cols: cols, rows: rows, colors: colors);
  }

  /// A touch more saturation and contrast, like pixel art.
  static int _pop(int r, int g, int b) {
    final grey = (r + g + b) / 3;
    int f(int v) =>
        ((grey + (v - grey) * 1.2 - 128) * 1.06 + 128).round().clamp(0, 255);
    return 0xFF000000 | (f(r) << 16) | (f(g) << 8) | f(b);
  }
}

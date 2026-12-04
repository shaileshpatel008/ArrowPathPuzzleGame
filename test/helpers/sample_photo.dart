import 'package:arrowpathpuzzle/app/data/models/photo_puzzle.dart';
import 'package:flutter/material.dart';

/// A sunset: sky gradient, a sun and green hills.
PhotoPuzzle samplePhoto({int number = 1, int rows = 20}) {
  const cols = PhotoPuzzle.gridCols;
  final colors = <int>[];
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final sun = (c - 10) * (c - 10) + (r - 7) * (r - 7) <= 9;
      final hill = r > 13 + 2 * ((c - 5) / 6) * ((c - 5) / 6);
      final k = r / rows;
      colors.add(
        hill
            ? 0xFF2F9E44 - (r - 13) * 0x000800
            : sun
            ? 0xFFFFD43B
            : Color.lerp(
                const Color(0xFF5B5BD6),
                const Color(0xFFFF8787),
                k * 1.4,
              )!.toARGB32(),
      );
    }
  }
  return PhotoPuzzle(number: number, cols: cols, rows: rows, colors: colors);
}

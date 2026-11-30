import 'dart:math' as math;

import 'shape_mask.dart';

/// `inside(u, v)` with u (x) and v (y, pointing down) both in -1..1.
typedef ShapeFn = bool Function(double u, double v);

/// A picture players collect in the Shape Album.
class ShapeDef {
  const ShapeDef({
    required this.id,
    required this.pack,
    required this.shades,
    required this.fn,
  });

  final String id;

  /// `classic` or a seasonal event id.
  final String pack;

  /// Colours used when the finished picture is revealed, light to dark.
  final List<int> shades;
  final ShapeFn fn;

  /// Translation key of the display name.
  String get nameKey => 'shape_$id';

  int get mainColor => shades[shades.length ~/ 2];

  /// The shape rasterised on an [n]×[n] grid.
  ShapeMask mask(int n) => ShapeLibrary.maskFor(this, n);
}

/// Every shape in the game. Ids are stored in player progress: never rename.
abstract final class ShapeLibrary {
  // ----- Building blocks -----------------------------------------------------

  static ShapeFn circle(double cx, double cy, double r) =>
      (u, v) => (u - cx) * (u - cx) + (v - cy) * (v - cy) <= r * r;

  static ShapeFn ellipse(double cx, double cy, double rx, double ry) => (u, v) {
    final x = (u - cx) / rx, y = (v - cy) / ry;
    return x * x + y * y <= 1;
  };

  static ShapeFn rect(double l, double t, double r, double b) =>
      (u, v) => u >= l && u <= r && v >= t && v <= b;

  static ShapeFn poly(List<double> xy) => (u, v) {
    var inside = false;
    final n = xy.length ~/ 2;
    for (var i = 0, j = n - 1; i < n; j = i++) {
      final xi = xy[i * 2], yi = xy[i * 2 + 1];
      final xj = xy[j * 2], yj = xy[j * 2 + 1];
      if ((yi > v) != (yj > v) && u < (xj - xi) * (v - yi) / (yj - yi) + xi) {
        inside = !inside;
      }
    }
    return inside;
  };

  /// Radius limit as a function of the angle (0 = right, clockwise).
  static ShapeFn polar(
    double Function(double angle) radius, {
    double cx = 0,
    double cy = 0,
  }) => (u, v) {
    final x = u - cx, y = v - cy;
    return math.sqrt(x * x + y * y) <= radius(math.atan2(y, x));
  };

  static ShapeFn rotated(
    ShapeFn f,
    double degrees, {
    double cx = 0,
    double cy = 0,
  }) {
    final a = -degrees * math.pi / 180;
    final cs = math.cos(a), sn = math.sin(a);
    return (u, v) {
      final x = u - cx, y = v - cy;
      return f(cx + x * cs - y * sn, cy + x * sn + y * cs);
    };
  }

  static ShapeFn any(List<ShapeFn> parts) =>
      (u, v) => parts.any((f) => f(u, v));

  static ShapeFn minus(ShapeFn a, ShapeFn b) =>
      (u, v) => a(u, v) && !b(u, v);

  static ShapeFn both(ShapeFn a, ShapeFn b) =>
      (u, v) => a(u, v) && b(u, v);

  static ShapeFn starPoly(
    int points,
    double outer,
    double inner, {
    double cx = 0,
    double cy = 0,
  }) {
    final xy = <double>[];
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outer : inner;
      final a = math.pi * i / points;
      xy
        ..add(cx + r * math.sin(a))
        ..add(cy - r * math.cos(a));
    }
    return poly(xy);
  }

  static bool _heart(double u, double v) {
    final x = u / .84, y = -v / .84 + .15;
    final a = x * x + y * y - 1;
    return a * a * a - x * x * y * y * y <= 0;
  }

  static ShapeFn _flame(double cx, double top, double bottom, double w) => any([
    circle(cx, bottom - w, w),
    poly([cx, top, cx + w, bottom - w, cx - w, bottom - w]),
  ]);

  // ----- Palettes ------------------------------------------------------------

  static const _red = [0xFFFF8FA3, 0xFFF2506B, 0xFFE5484D, 0xFFC2255C];
  static const _gold = [0xFFFFE08A, 0xFFF5B700, 0xFFE0A100, 0xFFB98200];
  static const _blue = [0xFF8B9AFF, 0xFF5A6FFF, 0xFF2E4BFF, 0xFF1F33C7];
  static const _teal = [0xFF7EE0D2, 0xFF2BBFAA, 0xFF0E9F8E, 0xFF0B6B5F];
  static const _orange = [0xFFFFC08A, 0xFFFF9A4D, 0xFFE8590C, 0xFFC2410C];
  static const _purple = [0xFFD3B8FF, 0xFFA97BFF, 0xFF7C3AED, 0xFF5B21B6];
  static const _green = [0xFFB5E8A0, 0xFF6CCB5F, 0xFF2F9E44, 0xFF1F7A33];
  static const _pink = [0xFFFFC2E0, 0xFFFF8AC4, 0xFFE64980, 0xFFC2255C];
  static const _sky = [0xFFBDE7FF, 0xFF74C0FC, 0xFF339AF0, 0xFF1C7ED6];
  static const _slate = [0xFFD0D5E2, 0xFF9AA1B1, 0xFF586072, 0xFF2C3242];
  static const _brown = [0xFFE8C9A8, 0xFFC9925E, 0xFF9C6B3F, 0xFF6F4A2A];
  static const _fire = [0xFFFDE68A, 0xFFFBBF24, 0xFFFB923C, 0xFFF97316];

  // ----- Classic pack (campaign order) ---------------------------------------

  static final classic = <ShapeDef>[
    const ShapeDef(id: 'heart', pack: 'classic', shades: _red, fn: _heart),
    ShapeDef(
      id: 'diamond',
      pack: 'classic',
      shades: _sky,
      fn: (u, v) => u.abs() + v.abs() <= .98,
    ),
    ShapeDef(
      id: 'circle',
      pack: 'classic',
      shades: _orange,
      fn: circle(0, 0, .98),
    ),
    ShapeDef(
      id: 'star',
      pack: 'classic',
      shades: _gold,
      fn: starPoly(5, 1.04, .47, cy: .1),
    ),
    ShapeDef(
      id: 'moon',
      pack: 'classic',
      shades: _blue,
      fn: minus(circle(0, 0, .97), circle(.52, -.16, .72)),
    ),
    ShapeDef(
      id: 'square',
      pack: 'classic',
      shades: _teal,
      fn: (u, v) => math.pow(u.abs(), 4) + math.pow(v.abs(), 4) <= .86,
    ),
    ShapeDef(
      id: 'triangle',
      pack: 'classic',
      shades: _purple,
      fn: poly([0, -.98, .98, .88, -.98, .88]),
    ),
    ShapeDef(
      id: 'ring',
      pack: 'classic',
      shades: _pink,
      fn: minus(circle(0, 0, .98), circle(0, 0, .42)),
    ),
    ShapeDef(
      id: 'drop',
      pack: 'classic',
      shades: _sky,
      fn: any([
        circle(0, .34, .62),
        poly([0, -.98, .58, .14, -.58, .14]),
      ]),
    ),
    ShapeDef(
      id: 'hexagon',
      pack: 'classic',
      shades: _gold,
      fn: poly([
        for (var i = 0; i < 6; i++) ...[
          .99 * math.cos(math.pi / 3 * i),
          .99 * math.sin(math.pi / 3 * i),
        ],
      ]),
    ),
    ShapeDef(
      id: 'cross',
      pack: 'classic',
      shades: _red,
      fn: (u, v) =>
          u.abs() <= .96 &&
          v.abs() <= .96 &&
          (u.abs() <= .36 || v.abs() <= .36),
    ),
    ShapeDef(
      id: 'leaf',
      pack: 'classic',
      shades: _green,
      fn: rotated((u, v) {
        if (v.abs() > 1.25) return false;
        final t = v / 1.25;
        return u.abs() <= .55 * (1 - t * t);
      }, 45),
    ),
    ShapeDef(
      id: 'bolt',
      pack: 'classic',
      shades: _gold,
      fn: poly([.46, -1, -.9, .26, -.02, .26, -.44, 1, .92, -.34, .1, -.34]),
    ),
    ShapeDef(
      id: 'arrow',
      pack: 'classic',
      shades: _blue,
      fn: poly([
        0, -1, .88, -.08, .36, -.08, .36, .96, //
        -.36, .96, -.36, -.08, -.88, -.08,
      ]),
    ),
    ShapeDef(
      id: 'house',
      pack: 'classic',
      shades: _orange,
      fn: poly([
        0, -.98, .98, -.04, .72, -.04, .72, .94, //
        -.72, .94, -.72, -.04, -.98, -.04,
      ]),
    ),
    ShapeDef(
      id: 'fish',
      pack: 'classic',
      shades: _teal,
      fn: any([
        ellipse(-.2, 0, .68, .52),
        poly([.36, 0, .98, -.6, .98, .6]),
      ]),
    ),
    ShapeDef(
      id: 'crown',
      pack: 'classic',
      shades: _gold,
      fn: poly([
        -.98, -.62, -.5, -.02, 0, -.86, .5, -.02, //
        .98, -.62, .82, .72, -.82, .72,
      ]),
    ),
    ShapeDef(
      id: 'apple',
      pack: 'classic',
      shades: _red,
      fn: any([
        circle(-.3, .14, .66),
        circle(.3, .14, .66),
        circle(0, .38, .58),
        rect(-.08, -.98, .1, -.4),
        rotated(ellipse(.32, -.72, .26, .12), -30, cx: .32, cy: -.72),
      ]),
    ),
    ShapeDef(
      id: 'cloud',
      pack: 'classic',
      shades: _sky,
      fn: any([
        circle(-.52, .2, .42),
        circle(-.04, -.1, .54),
        circle(.5, .14, .44),
        rect(-.88, .16, .88, .58),
      ]),
    ),
    ShapeDef(
      id: 'flower',
      pack: 'classic',
      shades: _pink,
      fn: polar((a) => .5 + .48 * math.cos(2.5 * a + 1.25 * math.pi).abs()),
    ),
    ShapeDef(
      id: 'clover',
      pack: 'classic',
      shades: _green,
      fn: any([
        circle(-.44, 0, .5),
        circle(.44, 0, .5),
        circle(0, -.44, .5),
        circle(0, .44, .5),
      ]),
    ),
    ShapeDef(
      id: 'kite',
      pack: 'classic',
      shades: _purple,
      fn: poly([0, -1, .7, -.22, 0, 1, -.7, -.22]),
    ),
    ShapeDef(
      id: 'spade',
      pack: 'classic',
      shades: _slate,
      fn: any([
        (u, v) => _heart(u * 1.05, -(v + .08) * 1.05),
        poly([0, .3, .34, .98, -.34, .98]),
      ]),
    ),
    ShapeDef(
      id: 'tree',
      pack: 'classic',
      shades: _green,
      fn: any([
        poly([0, -1, .56, -.36, -.56, -.36]),
        poly([0, -.66, .76, .1, -.76, .1]),
        poly([0, -.3, .96, .58, -.96, .58]),
        rect(-.18, .5, .18, .98),
      ]),
    ),
    ShapeDef(
      id: 'mushroom',
      pack: 'classic',
      shades: _red,
      fn: any([
        both(ellipse(0, .06, .98, .9), (u, v) => v <= .1),
        rect(-.3, 0, .3, .94),
      ]),
    ),
    ShapeDef(
      id: 'ghost',
      pack: 'classic',
      shades: _slate,
      fn: any([
        circle(0, -.2, .76),
        (u, v) =>
            u.abs() <= .76 &&
            v >= -.2 &&
            v <= .78 + .18 * math.cos(u * math.pi * 2.6),
      ]),
    ),
    ShapeDef(
      id: 'cat',
      pack: 'classic',
      shades: _orange,
      fn: any([
        ellipse(0, .2, .82, .74),
        poly([-.8, -.12, -.66, -.98, -.12, -.46]),
        poly([.8, -.12, .66, -.98, .12, -.46]),
      ]),
    ),
    ShapeDef(
      id: 'umbrella',
      pack: 'classic',
      shades: _purple,
      fn: any([
        both(circle(0, .06, .96), (u, v) => v <= .06),
        rect(-.08, 0, .08, .82),
        minus(
          both(circle(-.24, .78, .26), (u, v) => v >= .78),
          circle(-.24, .78, .1),
        ),
      ]),
    ),
    ShapeDef(
      id: 'rocket',
      pack: 'classic',
      shades: _sky,
      fn: any([
        ellipse(0, -.1, .48, .9),
        poly([-.3, .2, -.72, .82, -.3, .62]),
        poly([.3, .2, .72, .82, .3, .62]),
        poly([-.16, .7, .16, .7, 0, .99]),
      ]),
    ),
    ShapeDef(
      id: 'bell',
      pack: 'classic',
      shades: _gold,
      fn: any([
        circle(0, -.3, .52),
        poly([-.52, -.3, .52, -.3, .9, .66, -.9, .66]),
        circle(0, .82, .18),
        rect(-.1, -.98, .1, -.76),
      ]),
    ),
    ShapeDef(
      id: 'cup',
      pack: 'classic',
      shades: _brown,
      fn: any([
        poly([-.82, -.62, .48, -.62, .36, .82, -.7, .82]),
        minus(circle(.52, -.02, .44), circle(.52, -.02, .2)),
      ]),
    ),
    ShapeDef(
      id: 'butterfly',
      pack: 'classic',
      shades: _purple,
      fn: any([
        rotated(ellipse(-.48, -.3, .5, .4), 20, cx: -.48, cy: -.3),
        rotated(ellipse(.48, -.3, .5, .4), -20, cx: .48, cy: -.3),
        rotated(ellipse(-.38, .42, .36, .3), -20, cx: -.38, cy: .42),
        rotated(ellipse(.38, .42, .36, .3), 20, cx: .38, cy: .42),
        rect(-.08, -.6, .08, .74),
      ]),
    ),
    ShapeDef(
      id: 'hourglass',
      pack: 'classic',
      shades: _brown,
      fn: (u, v) => v.abs() <= .96 && u.abs() <= .14 + .82 * v.abs(),
    ),
    ShapeDef(
      id: 'shield',
      pack: 'classic',
      shades: _blue,
      fn: (u, v) {
        if (v < -.92 || u.abs() > .86) return false;
        if (v <= .1) return true;
        final t = (v - .1) / .88;
        return t <= 1 && u.abs() <= .86 * math.sqrt(1 - t * t);
      },
    ),
    ShapeDef(
      id: 'sun',
      pack: 'classic',
      shades: _fire,
      fn: any([
        circle(0, 0, .56),
        polar((a) => .6 + .4 * math.pow(math.max(0, math.cos(8 * a)), 3)),
      ]),
    ),
    ShapeDef(
      id: 'gem',
      pack: 'classic',
      shades: _teal,
      fn: poly([-.96, -.34, -.52, -.86, .52, -.86, .96, -.34, 0, .96]),
    ),
    ShapeDef(
      id: 'sparkle',
      pack: 'classic',
      shades: _gold,
      fn: (u, v) => math.pow(u.abs(), .8) + math.pow(v.abs(), .8) <= 1.08,
    ),
  ];

  // ----- Seasonal packs ------------------------------------------------------

  static final diwali = <ShapeDef>[
    ShapeDef(
      id: 'diya',
      pack: 'diwali',
      shades: _fire,
      fn: any([
        both(ellipse(0, .18, .98, .66), (u, v) => v >= .18),
        rect(-.98, .08, .98, .24),
        _flame(0, -.98, -.04, .24),
      ]),
    ),
    ShapeDef(
      id: 'rangoli',
      pack: 'diwali',
      shades: _pink,
      fn: minus(
        polar((a) => .58 + .4 * math.cos(4 * a).abs()),
        circle(0, 0, .2),
      ),
    ),
    ShapeDef(
      id: 'lantern',
      pack: 'diwali',
      shades: _orange,
      fn: any([
        (u, v) => u.abs() / .78 + (v - .02).abs() / .72 <= 1,
        rect(-.22, -.98, .22, -.6),
        rect(-.06, .66, .06, .98),
        rect(-.36, .66, -.26, .9),
        rect(.26, .66, .36, .9),
      ]),
    ),
    ShapeDef(
      id: 'firework',
      pack: 'diwali',
      shades: _gold,
      fn: any([
        circle(0, 0, .42),
        polar((a) => .4 + .58 * math.pow(math.max(0, math.cos(6 * a)), 2)),
      ]),
    ),
    ShapeDef(
      id: 'lotus',
      pack: 'diwali',
      shades: _pink,
      fn: any([
        ellipse(0, -.16, .28, .74),
        rotated(ellipse(-.36, .04, .24, .62), -32, cx: -.36, cy: .04),
        rotated(ellipse(.36, .04, .24, .62), 32, cx: .36, cy: .04),
        rotated(ellipse(-.6, .34, .2, .5), -64, cx: -.6, cy: .34),
        rotated(ellipse(.6, .34, .2, .5), 64, cx: .6, cy: .34),
        ellipse(0, .68, .86, .24),
      ]),
    ),
    ShapeDef(
      id: 'kalash',
      pack: 'diwali',
      shades: _gold,
      fn: any([
        circle(0, .3, .64),
        rect(-.3, -.44, .3, -.16),
        rect(-.48, -.56, .48, -.42),
        circle(0, -.76, .24),
      ]),
    ),
    ShapeDef(
      id: 'candle',
      pack: 'diwali',
      shades: _red,
      fn: any([rect(-.5, -.22, .5, .96), _flame(0, -1, -.3, .26)]),
    ),
    ShapeDef(
      id: 'fourstar',
      pack: 'diwali',
      shades: _fire,
      fn: starPoly(4, 1.0, .5),
    ),
  ];

  static final winter = <ShapeDef>[
    ShapeDef(
      id: 'snowflake',
      pack: 'winter',
      shades: _sky,
      fn: any([
        polar((a) => .38 + .6 * math.pow(math.cos(3 * a).abs(), 6)),
        circle(0, 0, .42),
      ]),
    ),
    ShapeDef(
      id: 'gift',
      pack: 'winter',
      shades: _red,
      fn: any([
        rect(-.86, -.36, .86, .96),
        circle(-.3, -.6, .26),
        circle(.3, -.6, .26),
      ]),
    ),
    ShapeDef(
      id: 'snowman',
      pack: 'winter',
      shades: _slate,
      fn: any([
        circle(0, .46, .52),
        circle(0, -.36, .38),
        rect(-.4, -.98, .4, -.7),
      ]),
    ),
    ShapeDef(
      id: 'mitten',
      pack: 'winter',
      shades: _teal,
      fn: any([
        ellipse(.08, -.18, .52, .74),
        rotated(ellipse(-.48, .02, .2, .36), -35, cx: -.48, cy: .02),
        rect(-.42, .44, .6, .96),
      ]),
    ),
    ShapeDef(
      id: 'ornament',
      pack: 'winter',
      shades: _purple,
      fn: any([
        circle(0, .2, .76),
        rect(-.22, -.78, .22, -.5),
        circle(0, -.9, .1),
      ]),
    ),
    ShapeDef(
      id: 'pine',
      pack: 'winter',
      shades: _green,
      fn: any([
        starPoly(5, .3, .13, cy: -.7),
        poly([0, -.5, .7, .3, -.7, .3]),
        poly([0, -.2, .94, .74, -.94, .74]),
        rect(-.16, .7, .16, .98),
      ]),
    ),
  ];

  static final all = <ShapeDef>[...classic, ...diwali, ...winter];

  static final _byId = {for (final s in all) s.id: s};

  static ShapeDef byId(String id) => _byId[id] ?? classic.first;

  static List<ShapeDef> pack(String packId) =>
      all.where((s) => s.pack == packId).toList();

  // ----- Rasterising ---------------------------------------------------------

  static final _maskCache = <String, ShapeMask>{};

  static ShapeMask maskFor(ShapeDef s, int n) =>
      _maskCache.putIfAbsent('${s.id}@$n', () {
        // Sample a few points per cell so thin parts survive small grids.
        bool inside(int r, int c) {
          var hits = 0;
          for (final dy in const [.3, .7]) {
            for (final dx in const [.3, .7]) {
              final u = (c + dx) / n * 2 - 1;
              final v = (r + dy) / n * 2 - 1;
              if (s.fn(u, v)) hits++;
            }
          }
          return hits >= 2;
        }

        return ShapeMask.build(n, n, inside);
      });
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/game/direction.dart';
import '../../../data/game/puzzle.dart';
import '../controllers/game_controller.dart';
import '../models/board_fx.dart';

/// Colours used in "colour by direction" mode.
Color directionColor(Direction d, AppPalette p) => switch (d) {
  Direction.up => const Color(0xFF2E4BFF),
  Direction.right => const Color(0xFFE8590C),
  Direction.down => const Color(0xFF0E9F8E),
  Direction.left => p.ink,
};

/// Line width (share of a cell): thinner on harder boards, or the
/// player's choice in Settings (1 thin, 2 normal, 3 bold).
double strokeFor(Difficulty d, int setting) => switch (setting) {
  1 => .13,
  2 => .2,
  3 => .27,
  _ => switch (d) {
    Difficulty.easy => .27,
    Difficulty.normal => .22,
    Difficulty.hard => .17,
    Difficulty.expert => .13,
  },
};

/// Empty-cell dots fade out on harder boards (always shown with bold).
double dotAlphaFor(Difficulty d, int setting) => setting == 3
    ? 1
    : switch (d) {
        Difficulty.easy => 1,
        Difficulty.normal => .7,
        Difficulty.hard => .3,
        Difficulty.expert => 0,
      };

enum _Kind { exit, bump, back, pop }

class _Anim {
  _Anim(this.kind, this.start, this.ms, this.distance);

  final _Kind kind;
  final Duration start;
  final int ms;
  final double distance;

  double progress(Duration now) =>
      ((now - start).inMicroseconds / (ms * 1000)).clamp(0.0, 1.0);
}

/// Everything the painter needs for one frame.
class BoardFrame {
  BoardFrame({
    required this.puzzle,
    required this.alive,
    required this.offsets,
    required this.windows,
    required this.opacity,
    required this.bumping,
    required this.colourMode,
    required this.hintId,
    required this.aimedId,
    required this.aimRay,
    required this.aimBlocked,
    required this.flash,
    required this.pulse,
    required this.stroke,
    required this.dotAlpha,
    this.ice = const {},
    this.cracked = const {},
    this.locked = const {},
    this.keys = const {},
  });

  /// Ice arrows still frozen, and those with cracked ice.
  final Set<int> ice;
  final Set<int> cracked;

  /// Arrows locked right now, and keys whose lock is still on the board,
  /// each mapped to its pair number (pairs get different colours).
  final Map<int, int> locked;
  final Map<int, int> keys;

  /// Line width as a share of one cell.
  final double stroke;

  /// Visibility of the empty-cell dots (0 hides them).
  final double dotAlpha;

  final Puzzle puzzle;

  /// Arrows still on the board (exiting ones are drawn from [offsets]).
  final Set<int> alive;

  /// Distance travelled along the path, per arrow, in cells.
  final Map<int, double> offsets;

  /// Visible part of an arrow while it draws itself in (0..1 from the head).
  final Map<int, double> windows;
  final Map<int, double> opacity;
  final Set<int> bumping;
  final bool colourMode;
  final int? hintId;
  final int? aimedId;
  final List<Cell> aimRay;
  final bool aimBlocked;
  final Set<int> flash;

  /// 0..1 loop used for the hint glow.
  final double pulse;
}

/// The shaped board. Taps anywhere near an arrow count (forgiving hit
/// test); press and hold previews its way out; pinch or the Zoom button
/// zooms in, with a mini-map while zoomed.
class BoardView extends StatefulWidget {
  const BoardView({super.key, required this.controller});

  final GameController controller;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  GameController get c => widget.controller;

  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  final _anims = <int, _Anim>{};
  final _tc = TransformationController();
  Duration _now = Duration.zero;
  Duration? _introStart;
  StreamSubscription<BoardFx>? _sub;
  Worker? _zoomWorker;
  final _workers = <Worker>[];
  bool _reduceMotion = false;
  Size _childSize = Size.zero;
  Matrix4? _zoomFrom;
  Matrix4? _zoomTo;
  Duration? _zoomStart;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    // The controller announced the intro before this widget existed.
    _introStart = Duration.zero;
    _sub = c.fx.listen(_onFx);
    _zoomWorker = ever<int>(c.zoomRequests, (_) => _zoomNext());
    _tc.addListener(_onTransform);
    // Any state change repaints once; animations keep the clock running.
    _workers.addAll([
      ever(c.remaining, (_) => _kick()),
      ever(c.hintId, (_) => _kick()),
      ever(c.aimedId, (_) => _kick()),
      ever(c.aimRay, (_) => _kick()),
      ever(c.flashIds, (_) => _kick()),
      ever(c.cracked, (_) => _kick()),
      ever(c.settings.colourByDirection, (_) => _kick()),
      ever(c.settings.lineThickness, (_) => _kick()),
    ]);
    _kick();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.reduceMotion;
    if (_reduceMotion) _introStart = null;
  }

  @override
  void dispose() {
    _ticker.dispose();
    unawaited(_sub?.cancel());
    _zoomWorker?.dispose();
    for (final w in _workers) {
      w.dispose();
    }
    _tc
      ..removeListener(_onTransform)
      ..dispose();
    _frame.dispose();
    super.dispose();
  }

  // ----- Animation clock -----------------------------------------------------

  /// True while something on the board is moving.
  bool get _busy =>
      _anims.isNotEmpty ||
      _introStart != null ||
      _zoomStart != null ||
      c.hintId.value != null;

  /// Starts the frame clock (it stops by itself when idle).
  void _kick() {
    if (!mounted) return;
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
    _frame.value++;
  }

  /// Animation time: advances with frames only, so it never jumps after the
  /// clock was idle (and follows the test clock in widget tests).
  Duration _lastTick = Duration.zero;

  void _onTick(Duration elapsed) {
    _now += elapsed - _lastTick;
    _lastTick = elapsed;
    _anims.removeWhere((_, a) => a.progress(_now) >= 1);
    if (_introStart != null && (_now - _introStart!).inMilliseconds > 1400) {
      _introStart = null;
    }
    if (_zoomStart != null) {
      final t = Curves.easeOutCubic.transform(
        ((_now - _zoomStart!).inMilliseconds / 320).clamp(0.0, 1.0),
      );
      final m = Matrix4.zero();
      for (var i = 0; i < 16; i++) {
        m.storage[i] = ui.lerpDouble(
          _zoomFrom!.storage[i],
          _zoomTo!.storage[i],
          t,
        )!;
      }
      _tc.value = m;
      if (t >= 1) _zoomStart = null;
    }
    _frame.value++;
    if (!_busy) _ticker.stop();
  }

  void _onFx(BoardFx fx) {
    if (_reduceMotion) {
      _anims.remove(fx.id);
      if (fx is IntroFx) _introStart = null;
      _kick();
      return;
    }
    final len = c.byId[fx.id]?.length.toDouble() ?? 0;
    switch (fx) {
      case ExitFx(:final distance):
        final d = distance + len;
        _anims[fx.id] = _Anim(
          _Kind.exit,
          _now,
          (240 + d * 26).clamp(320, 900).round(),
          d,
        );
      case BumpFx(:final distance):
        _anims[fx.id] = _Anim(_Kind.bump, _now, 360, distance + .32);
      case PopFx():
        _anims[fx.id] = _Anim(_Kind.pop, _now, 380, 0);
      case ReturnFx(:final distance):
        final d = distance == 0 ? 0.0 : distance + len;
        _anims[fx.id] = _Anim(
          _Kind.back,
          _now,
          (220 + d * 20).clamp(300, 700).round(),
          d,
        );
      case IntroFx():
        _anims.clear();
        _introStart = _now;
    }
    _kick();
  }

  // ----- Zoom ----------------------------------------------------------------

  double get _scale => _tc.value.getMaxScaleOnAxis();

  void _onTransform() {
    final z = _scale > 1.05;
    if (c.zoomed.value != z) c.zoomed.value = z;
  }

  void _zoomNext() {
    final s = _scale;
    final target = s < 1.3 ? 1.6 : (s < 1.9 ? 2.2 : 1.0);
    final size = _childSize;
    if (size.isEmpty) return;
    // Keep the middle of what the player is looking at in the middle.
    final centre = _tc.toScene(size.center(Offset.zero));
    var tx = size.width / 2 - centre.dx * target;
    var ty = size.height / 2 - centre.dy * target;
    tx = tx.clamp(size.width - size.width * target, 0.0);
    ty = ty.clamp(size.height - size.height * target, 0.0);
    final to = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(target, target, 1, 1);
    if (_reduceMotion) {
      _tc.value = to;
      return;
    }
    _zoomFrom = _tc.value.clone();
    _zoomTo = to;
    _zoomStart = _now;
    _kick();
  }

  // ----- Frame ---------------------------------------------------------------

  BoardFrame _buildFrame() {
    final p = c.puzzle;
    final offsets = <int, double>{};
    final windows = <int, double>{};
    final opacity = <int, double>{};
    final bumping = <int>{};
    for (final e in _anims.entries) {
      final a = e.value;
      final t = a.progress(_now);
      switch (a.kind) {
        case _Kind.exit:
          offsets[e.key] = Curves.easeInCubic.transform(t) * a.distance;
          opacity[e.key] = t < .7 ? 1 : 1 - (t - .7) / .3;
        case _Kind.bump:
          offsets[e.key] = math.sin(math.pi * t) * a.distance;
          bumping.add(e.key);
        case _Kind.back:
          offsets[e.key] = (1 - Curves.easeOutCubic.transform(t)) * a.distance;
          opacity[e.key] = t < .3 ? t / .3 : 1;
        case _Kind.pop:
          offsets[e.key] = 0;
          opacity[e.key] = 1 - Curves.easeIn.transform(t);
      }
    }
    if (_introStart != null) {
      final ms = (_now - _introStart!).inMilliseconds;
      final n = p.snakes.length;
      for (var i = 0; i < n; i++) {
        // Stagger the arrows over ~700 ms; each draws in over 450 ms.
        final local = ((ms - i * (700 / math.max(1, n))) / 450).clamp(0.0, 1.0);
        final v = Curves.easeOutCubic.transform(local);
        windows[p.snakes[i].id] = v;
        opacity[p.snakes[i].id] = local == 0 ? 0 : math.min(1, local * 2.5);
      }
    }
    return BoardFrame(
      puzzle: p,
      alive: c.remaining.toSet(),
      offsets: offsets,
      windows: windows,
      opacity: opacity,
      bumping: bumping,
      colourMode: c.settings.colourByDirection.value,
      hintId: c.hintId.value,
      aimedId: c.aimedId.value,
      aimRay: c.aimRay.toList(),
      aimBlocked: c.aimBlocked.value,
      flash: c.flashIds.toSet(),
      pulse: (_now.inMilliseconds % 1400) / 1400,
      stroke: strokeFor(p.difficulty, c.settings.lineThickness.value),
      dotAlpha: dotAlphaFor(p.difficulty, c.settings.lineThickness.value),
      ice: {
        for (final id in p.frozen)
          if (!c.cracked.contains(id)) id,
      },
      cracked: c.cracked.toSet(),
      locked: {
        for (final (i, id) in (p.locks.keys.toList()..sort()).indexed)
          if (p.isLocked(id, c.remaining)) id: i,
      },
      keys: {
        for (final (i, id) in (p.locks.keys.toList()..sort()).indexed)
          if (c.remaining.contains(id)) p.locks[id]!: i,
      },
    );
  }

  Offset _toGrid(Offset local) {
    final cell = _childSize.width / c.puzzle.cols;
    return Offset(local.dx / cell, local.dy / cell);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final puzzle = c.puzzle;
    return LayoutBuilder(
      builder: (context, box) {
        // Fit the board (square or portrait rectangle) into the space.
        final shortest = math.min(box.maxWidth, box.maxHeight);
        final pad = (shortest * .035).clamp(8.0, 24.0);
        final radius = (shortest * .085).clamp(20.0, 40.0);
        final cell = math.min(
          (box.maxWidth - pad * 2) / puzzle.cols,
          (box.maxHeight - pad * 2) / puzzle.rows,
        );
        final inner = Size(cell * puzzle.cols, cell * puzzle.rows);
        _childSize = inner;
        final maxScale = (puzzle.size / 7).clamp(2.2, 4.0);
        return Center(
          child: Container(
            width: inner.width + pad * 2,
            height: inner.height + pad * 2,
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: p.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius - pad * .6),
              child: Stack(
                children: [
                  InteractiveViewer(
                    transformationController: _tc,
                    maxScale: maxScale,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) {
                        final g = _toGrid(d.localPosition);
                        c.tapAt(g.dx, g.dy);
                      },
                      onLongPressStart: (d) {
                        final g = _toGrid(d.localPosition);
                        c.previewAt(g.dx, g.dy);
                      },
                      onLongPressEnd: (_) => c.endPreview(),
                      child: Semantics(
                        label: 'board_semantics'.trParams({
                          'shape': c.shape.nameKey.tr,
                          'n': '${c.remaining.length}',
                        }),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: inner,
                            painter: _BoardPainter(
                              frame: _buildFrame,
                              repaint: _frame,
                              pal: p,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Obx(
                      () => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: c.zoomed.value
                            ? _MiniMap(
                                key: const ValueKey('map'),
                                puzzle: puzzle,
                                tc: _tc,
                                viewport: _childSize,
                                alive: {...c.remaining},
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ----- Painting ----------------------------------------------------------------

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.frame,
    required Listenable repaint,
    required this.pal,
  }) : super(repaint: repaint);

  final BoardFrame Function() frame;
  final AppPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame();
    final p = f.puzzle;
    final s = size.width / p.cols;

    // Occupied cells (arrows still on the board, not mid-exit).
    final occupied = <int>{};
    for (final snake in p.snakes) {
      if (!f.alive.contains(snake.id)) continue;
      for (final c in snake.cells) {
        occupied.add(c.row * p.cols + c.col);
      }
    }

    // Empty cells of the shape show as soft dots.
    final dot = Paint()
      ..color = Color.lerp(
        pal.line,
        pal.muted,
        .25,
      )!.withValues(alpha: f.dotAlpha);
    for (var r = 0; r < p.rows && f.dotAlpha > 0; r++) {
      for (var c = 0; c < p.cols; c++) {
        if (!p.mask.contains(r, c) || occupied.contains(r * p.cols + c)) {
          continue;
        }
        canvas.drawCircle(Offset((c + .5) * s, (r + .5) * s), s * .09, dot);
      }
    }

    // Aim preview: the way out, green when clear and red when blocked.
    if (f.aimedId != null) {
      final snake = p.snakes[f.aimedId!];
      final col = f.aimBlocked ? pal.danger : pal.primary;
      final ray = Paint()
        ..color = col.withValues(alpha: .35)
        ..strokeWidth = s * .16
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final head = _centre(snake.head, s);
      final end = f.aimRay.isEmpty
          ? head
          : _centre(f.aimRay.last, s) +
                Offset(
                  snake.direction.dCol * s * .5,
                  snake.direction.dRow * s * .5,
                );
      _dashed(canvas, head, end, ray, s * .35, s * .25);
    }

    for (final snake in p.snakes) {
      final alive = f.alive.contains(snake.id);
      final offset = f.offsets[snake.id];
      if (!alive && offset == null) continue;
      var colour = f.colourMode
          ? directionColor(snake.direction, pal)
          : pal.ink;
      if (snake.id == f.aimedId) {
        colour = f.aimBlocked ? pal.danger : pal.primary;
      }
      if (f.flash.contains(snake.id) || f.bumping.contains(snake.id)) {
        colour = pal.danger;
      } else if (!alive) {
        // The arrow the player just sent out lights up as it leaves.
        colour = pal.primary;
      }
      final opacity = (f.opacity[snake.id] ?? 1).clamp(0.0, 1.0);
      if (opacity <= 0) continue;
      final window = f.windows[snake.id] ?? 1;
      final glow = snake.id == f.hintId;
      if (alive &&
          offset == null &&
          (f.ice.contains(snake.id) || f.cracked.contains(snake.id))) {
        _paintIce(
          canvas,
          snake,
          s,
          f.stroke,
          opacity * window,
          cracked: f.cracked.contains(snake.id),
        );
      }
      paintSnake(
        canvas,
        snake,
        s,
        offset ?? 0,
        window,
        colour.withValues(alpha: colour.a * opacity),
        glow ? .35 + .3 * math.sin(f.pulse * math.pi * 2).abs() : null,
        f.stroke,
      );
    }

    // Lock, key and bomb badges on arrows still on the board.
    for (final snake in p.snakes) {
      if (!f.alive.contains(snake.id) || f.offsets[snake.id] != null) continue;
      final opacity =
          (f.opacity[snake.id] ?? 1).clamp(0.0, 1.0) *
          (f.windows[snake.id] ?? 1);
      if (opacity <= .05) continue;
      final tail = _centre(snake.cells.last, s);
      final lockPair = f.locked[snake.id];
      final keyPair = f.keys[snake.id];
      if (lockPair != null) {
        final (bg, fg) = _pairColours[lockPair % _pairColours.length];
        final at = _centre(snake.cells[math.min(1, snake.length - 1)], s);
        paintBadge(
          canvas,
          at,
          s * .36,
          bg,
          Icons.lock_rounded,
          fg,
          opacity: opacity,
        );
      } else if (keyPair != null) {
        final (bg, fg) = _pairColours[keyPair % _pairColours.length];
        paintBadge(
          canvas,
          tail,
          s * .36,
          bg,
          Icons.key_rounded,
          fg,
          opacity: opacity,
        );
      } else if (p.bombs.contains(snake.id)) {
        paintBadge(
          canvas,
          tail,
          s * .38,
          const Color(0xFFE8590C),
          Icons.local_fire_department_rounded,
          Colors.white,
          opacity: opacity,
        );
      }
    }
  }

  static const _iceColour = Color(0xFF7FD3F7);

  /// Lock-and-key pair colours (badge, icon).
  static const _pairColours = [
    (Color(0xFFF5B700), Color(0xFF10131C)),
    (Color(0xFF8B5CF6), Colors.white),
    (Color(0xFF0E9F8E), Colors.white),
  ];

  /// A frosty halo along the arrow; a cracked one is fainter and broken.
  void _paintIce(
    Canvas canvas,
    Snake snake,
    double s,
    double stroke,
    double opacity, {
    required bool cracked,
  }) {
    final path = Path();
    for (final (i, c) in snake.cells.indexed) {
      final o = _centre(c, s);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    if (snake.cells.length == 1) {
      final o = _centre(snake.head, s);
      path.lineTo(o.dx + .01, o.dy);
    }
    final paint = Paint()
      ..color = _iceColour.withValues(alpha: (cracked ? .35 : .75) * opacity)
      ..strokeWidth = s * (stroke + (cracked ? .22 : .36)).clamp(.3, .8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, paint);
    if (cracked) return;
    // A little snowflake on the tail.
    paintBadge(
      canvas,
      _centre(snake.cells.last, s),
      s * .3,
      Colors.white,
      Icons.ac_unit_rounded,
      const Color(0xFF2B8FC4),
    );
  }

  static Offset _centre(Cell c, double s) =>
      Offset((c.col + .5) * s, (c.row + .5) * s);

  static void _dashed(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint,
    double dash,
    double gap,
  ) {
    final total = (b - a).distance;
    if (total == 0) return;
    final u = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final e = math.min(total, d + dash);
      canvas.drawLine(a + u * d, a + u * e, paint);
      d = e + gap;
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.pal != pal;
}

final _glyphs = <(int, int, int), TextPainter>{};

/// A round badge with an icon (locks, keys, bombs, ice).
void paintBadge(
  Canvas canvas,
  Offset centre,
  double radius,
  Color background,
  IconData icon,
  Color foreground, {
  double opacity = 1,
}) {
  // Readable on big boards with small cells, but never wider than a cell.
  radius = radius.clamp(6.5, 11.0);
  canvas.drawCircle(
    centre,
    radius * 1.12,
    Paint()..color = Colors.white.withValues(alpha: opacity),
  );
  canvas.drawCircle(
    centre,
    radius,
    Paint()..color = background.withValues(alpha: opacity),
  );
  final size = (radius * 1.35).roundToDouble();
  final key = (icon.codePoint, foreground.toARGB32(), size.toInt());
  final tp = _glyphs[key] ??= TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: size,
        color: foreground,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  if (_glyphs.length > 64) _glyphs.remove(_glyphs.keys.first);
  if (opacity < 1) {
    canvas.saveLayer(
      Rect.fromCircle(center: centre, radius: radius),
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
  }
  tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  if (opacity < 1) canvas.restore();
}

/// Draws [snake] moved [offset] cells along its own path. [window] is the
/// visible share of its length, measured from the head. [s] is the cell
/// size and [stroke] the line width as a share of it.
void paintSnake(
  Canvas canvas,
  Snake snake,
  double s,
  double offset,
  double window,
  Color colour,
  double? glow,
  double stroke,
) {
  // Arrowheads shrink a little with thinner lines.
  final headScale = .6 + stroke * 1.5;
  // Track: tail → head, then straight on past the edge.
  final body = snake.cells.reversed
      .map((c) => Offset((c.col + .5) * s, (c.row + .5) * s))
      .toList();
  final dir = Offset(
    snake.direction.dCol.toDouble(),
    snake.direction.dRow.toDouble(),
  );
  final extra = offset.ceil() + 2;
  final track = [
    ...body,
    for (var k = 1; k <= extra; k++) body.last + dir * (s * k),
  ];
  final len = (body.length - 1).toDouble();
  final end = offset + len;
  final start = offset + len * (1 - window.clamp(0.0, 1.0));

  Offset at(double d) {
    final i = d.floor().clamp(0, track.length - 2);
    final t = d - i;
    return Offset.lerp(track[i], track[i + 1], t)!;
  }

  final path = Path();
  final first = at(start);
  path.moveTo(first.dx, first.dy);
  for (var i = start.floor() + 1; i < end; i++) {
    if (i <= start) continue;
    path.lineTo(track[i].dx, track[i].dy);
  }
  final head = at(end);
  path.lineTo(head.dx, head.dy);

  // Direction the head is moving in.
  final seg = end.floor().clamp(0, track.length - 2);
  var u = track[seg + 1] - track[seg];
  if (u.distance == 0) u = dir;
  u = u / u.distance;
  final perp = Offset(-u.dy, u.dx);

  if (glow != null) {
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFF5B700).withValues(alpha: glow)
        ..strokeWidth = s * (stroke * 3.5).clamp(.6, .95)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .12),
    );
  }
  canvas.drawPath(
    path,
    Paint()
      ..color = colour
      ..strokeWidth = s * stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke,
  );
  final tip = head + u * (s * .46 * headScale);
  final back = head - u * (s * .06 * headScale);
  canvas.drawPath(
    Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        back.dx + perp.dx * s * .33 * headScale,
        back.dy + perp.dy * s * .33 * headScale,
      )
      ..lineTo(
        back.dx - perp.dx * s * .33 * headScale,
        back.dy - perp.dy * s * .33 * headScale,
      )
      ..close(),
    Paint()..color = colour,
  );
}

// ----- Mini-map --------------------------------------------------------------

class _MiniMap extends StatelessWidget {
  const _MiniMap({
    super.key,
    required this.puzzle,
    required this.tc,
    required this.viewport,
    required this.alive,
  });

  final Puzzle puzzle;
  final TransformationController tc;
  final Size viewport;
  final Set<int> alive;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return IgnorePointer(
      child: Container(
        width: 76,
        height: 76,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: CustomPaint(
          painter: _MiniMapPainter(
            puzzle: puzzle,
            tc: tc,
            viewport: viewport,
            alive: alive.toSet(),
            ink: p.ink,
            soft: p.line,
            frame: p.primary,
          ),
        ),
      ),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  _MiniMapPainter({
    required this.puzzle,
    required this.tc,
    required this.viewport,
    required this.alive,
    required this.ink,
    required this.soft,
    required this.frame,
  }) : super(repaint: tc);

  final Puzzle puzzle;
  final TransformationController tc;
  final Size viewport;
  final Set<int> alive;
  final Color ink;
  final Color soft;
  final Color frame;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / puzzle.cols, size.height / puzzle.rows);
    final occupied = <int>{
      for (final sn in puzzle.snakes)
        if (alive.contains(sn.id))
          for (final c in sn.cells) c.row * puzzle.cols + c.col,
    };
    final on = Paint()..color = ink.withValues(alpha: .75);
    final off = Paint()..color = soft;
    for (var r = 0; r < puzzle.rows; r++) {
      for (var c = 0; c < puzzle.cols; c++) {
        if (!puzzle.mask.contains(r, c)) continue;
        final filled = occupied.contains(r * puzzle.cols + c);
        canvas.drawRect(
          Rect.fromLTWH(c * s, r * s, s * .9, s * .9),
          filled ? on : off,
        );
      }
    }
    if (viewport.isEmpty) return;
    final tl = tc.toScene(Offset.zero);
    final br = tc.toScene(viewport.bottomRight(Offset.zero));
    final k = size.width / viewport.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(tl * k, br * k),
        const Radius.circular(3),
      ),
      Paint()
        ..color = frame
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_MiniMapPainter old) =>
      old.alive.length != alive.length || old.ink != ink;
}

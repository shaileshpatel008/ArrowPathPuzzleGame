import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/level_result.dart';
import '../controllers/game_controller.dart';
import '../models/board_fx.dart';
import 'board_view.dart';

class GameView extends GetView<GameController> {
  const GameView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 840 && box.maxWidth > box.maxHeight;
            return wide
                ? _WideLayout(c: controller)
                : _PhoneLayout(c: controller);
          },
        ),
      ),
    );
  }
}

/// Phone (and portrait tablet): everything in one column.
class _PhoneLayout extends StatelessWidget {
  const _PhoneLayout({required this.c});

  final GameController c;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            children: [
              _TopBar(c: c),
              const SizedBox(height: 18),
              Row(
                children: [
                  _StatusLeft(c: c),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 170),
                        child: _ClearedBar(c: c),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(child: BoardView(controller: c)),
              const SizedBox(height: 14),
              Obx(() => _MessagePill(message: c.message.value)),
              const SizedBox(height: 12),
              _ColourToggle(c: c),
              const SizedBox(height: 12),
              _Tools(c: c, height: 72, columns: 5),
            ],
          ),
        ),
      ),
    );
  }
}

/// Landscape tablet: big board on the left, controls on the right.
class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.c});

  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: c.puzzle.cols / c.puzzle.rows,
            child: BoardView(controller: c),
          ),
          const SizedBox(width: 32),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(c: c, alignStart: true),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: p.line),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _StatusLeft(c: c, big: true),
                              const Spacer(),
                              _Clock(c: c, big: true),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _ClearedBar(c: c, big: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Obx(() => _MessagePill(message: c.message.value)),
                    const SizedBox(height: 18),
                    _Tools(c: c, height: 84, columns: 2),
                    const Spacer(),
                    _ColourToggle(c: c),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.c, this.alignStart = false});

  final GameController c;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final titles = Column(
      crossAxisAlignment: alignStart
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            c.title,
            style: displayStyle(alignStart ? 28 : 20, color: p.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          c.subtitle,
          style: context.text.bodySmall?.copyWith(
            fontSize: alignStart ? 14 : 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.chevron_left_rounded,
          onTap: c.exitToLevels,
          semanticLabel: 'back'.tr,
        ),
        SizedBox(width: alignStart ? 12 : 8),
        Expanded(child: titles),
        const SizedBox(width: 8),
        CircleIconButton(
          icon: Icons.pause_rounded,
          onTap: c.pause,
          semanticLabel: 'pause'.tr,
        ),
      ],
    );
  }
}

/// Hearts, or the Zen badge; plus the clock on phones.
class _StatusLeft extends StatelessWidget {
  const _StatusLeft({required this.c, this.big = false});

  final GameController c;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (!c.hasHearts) {
      return Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.successSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              c.warmUp ? Icons.favorite_rounded : Icons.spa_rounded,
              size: 16,
              color: p.successText,
            ),
            const SizedBox(width: 6),
            Text(
              c.warmUp ? 'warmup_no_hearts'.tr : 'zen_no_hearts'.tr,
              style: TextStyle(
                color: p.successText,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Obx(() => _Hearts(left: c.hearts.value, size: big ? 30 : 26)),
        if (!big && c.showsClock) ...[const SizedBox(width: 10), _Clock(c: c)],
      ],
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock({required this.c, this.big = false});

  final GameController c;
  final bool big;

  static String fmt(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Obx(() {
      final timed = c.args.mode == GameMode.timed && !c.args.isChallenge;
      final secs = timed ? c.secondsLeft : c.elapsed.value.inSeconds;
      final target = c.args.challengeSeconds;
      final urgent = timed ? secs <= 10 : target != null && secs >= target;
      final text = Text(
        target == null ? fmt(secs) : '${fmt(secs)} / ${fmt(target)}',
        style: displayStyle(big ? 22 : 16, color: urgent ? p.danger : p.ink),
      );
      if (big) return text;
      return Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: urgent ? p.dangerSoft : p.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: urgent ? p.dangerSoft : p.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 15,
              color: urgent ? p.danger : p.muted,
            ),
            const SizedBox(width: 4),
            text,
          ],
        ),
      );
    });
  }
}

class _ClearedBar extends StatelessWidget {
  const _ClearedBar({required this.c, this.big = false});

  final GameController c;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final style = context.text.labelMedium?.copyWith(fontSize: big ? 14 : 12);
    final p = context.pal;
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'cleared'.tr,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text('${c.cleared} / ${c.total}', style: style),
            ],
          ),
          SizedBox(height: big ? 8 : 6),
          AppProgressBar(
            value: c.total == 0 ? 0 : c.cleared / c.total,
            height: big ? 10 : 8,
          ),
          if (c.ghost != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.directions_run_rounded, size: 13, color: p.muted),
                const SizedBox(width: 4),
                Text(
                  'ghost_best'.tr,
                  style: style?.copyWith(fontSize: 11, color: p.muted),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: AppProgressBar(
                    value: c.total == 0 ? 0 : c.ghostCleared.value / c.total,
                    height: 4,
                    color: p.muted.withValues(alpha: .55),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ColourToggle extends StatelessWidget {
  const _ColourToggle({required this.c});

  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget option(String label, bool value) => Expanded(
      child: Obx(() {
        final on = c.settings.colourByDirection.value == value;
        return Pressable(
          onTap: () => c.setColourMode(value),
          semanticLabel: label,
          selected: on,
          pressedScale: .97,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? p.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        );
      }),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color.lerp(p.background, p.line, .45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          option('classic_ink'.tr, false),
          const SizedBox(width: 4),
          option('colour_by_direction'.tr, true),
        ],
      ),
    );
  }
}

class _Tools extends StatelessWidget {
  const _Tools({required this.c, required this.height, required this.columns});

  final GameController c;
  final double height;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final hints = c.wallet.hints.value;
      final adHint = c.adHintReady;
      final tools = [
        _ToolButton(
          icon: Icons.undo_rounded,
          label: 'undo'.tr,
          onTap: c.undo,
          height: height,
          horizontal: columns == 2,
        ),
        _ToolButton(
          icon: Icons.lightbulb_outline_rounded,
          label: columns == 2 && (hints > 0 || adHint)
              ? '${'hint'.tr} · ${hints > 0 ? hints : 'ad_badge'.tr}'
              : 'hint'.tr,
          onTap: c.useHint,
          badge: columns == 2
              ? null
              : (hints > 0 ? '$hints' : (adHint ? 'ad_badge'.tr : '+')),
          badgeWarm: hints <= 0 && adHint,
          semanticsHint: adHint ? 'watch_ad_for_hint'.tr : null,
          active: columns == 2,
          height: height,
          horizontal: columns == 2,
        ),
        _ToolButton(
          icon: Icons.straighten_rounded,
          label: 'aim_tool'.tr,
          onTap: c.toggleAim,
          active: c.aim.value,
          height: height,
          horizontal: columns == 2,
        ),
        _ToolButton(
          icon: c.zoomed.value
              ? Icons.zoom_out_map_rounded
              : Icons.zoom_in_rounded,
          label: c.zoomed.value ? 'zoom_fit'.tr : 'zoom'.tr,
          onTap: c.cycleZoom,
          height: height,
          horizontal: columns == 2,
        ),
        _ToolButton(
          icon: Icons.restart_alt_rounded,
          label: 'restart'.tr,
          onTap: c.restart,
          height: height,
          horizontal: columns == 2,
        ),
      ];
      final rows = <Widget>[];
      for (var i = 0; i < tools.length; i += columns) {
        if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
        rows.add(
          Row(
            children: [
              for (var j = i; j < i + columns && j < tools.length; j++) ...[
                if (j > i) const SizedBox(width: 10),
                Expanded(child: tools[j]),
              ],
            ],
          ),
        );
      }
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    });
  }
}

class _Hearts extends StatelessWidget {
  const _Hearts({required this.left, this.size = 26});

  final int left;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: 'hearts_left'.trParams({'n': '$left'}),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, a) => ScaleTransition(
                  scale: Tween<double>(begin: 1.6, end: 1).animate(
                    CurvedAnimation(parent: a, curve: Curves.elasticOut),
                  ),
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: Icon(
                  i < left
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  key: ValueKey(i < left),
                  size: size,
                  color: i < left ? p.danger : p.line,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MessagePill extends StatelessWidget {
  const _MessagePill({required this.message});

  final GameMessage message;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (Color bg, Color fg) = switch (message.tone) {
      MsgTone.info => (p.primarySoft, p.primaryText),
      MsgTone.good => (p.successSoft, p.successText),
      MsgTone.bad => (p.dangerSoft, p.dangerText),
      MsgTone.warn => (p.warnSoft, p.warnText),
    };
    final pill = AnimatedContainer(
      key: ValueKey(message.text),
      duration: const Duration(milliseconds: 250),
      constraints: const BoxConstraints(minHeight: 46),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message.text,
        textAlign: TextAlign.center,
        style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
    return Semantics(
      liveRegion: true,
      child: context.reduceMotion
          ? pill
          : pill
                .animate(key: ValueKey(message.text))
                .fadeIn(duration: 180.ms)
                .slideY(begin: 0.15, end: 0, duration: 220.ms),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.badgeWarm = false,
    this.semanticsHint,
    this.active = false,
    this.height = 74,
    this.horizontal = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  /// Badge drawn in the warm accent (the "AD" badge).
  final bool badgeWarm;
  final String? semanticsHint;
  final bool active;
  final double height;

  /// Icon and label side by side (tablet).
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = active ? p.onContrast : p.ink;
    final labelText = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: horizontal ? 16 : 13,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: [label, ?(semanticsHint ?? badge)].join(', '),
      selected: active,
      pressedScale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        decoration: BoxDecoration(
          color: active ? p.contrastSurface : p.surface,
          borderRadius: BorderRadius.circular(horizontal ? 22 : 20),
          border: Border.all(color: active ? p.contrastSurface : p.line),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: horizontal
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 24, color: fg),
                        const SizedBox(width: 10),
                        labelText,
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 24, color: fg),
                        const SizedBox(height: 5),
                        labelText,
                      ],
                    ),
            ),
            if (badge != null)
              Positioned(
                top: 7,
                right: 9,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: Container(
                    key: ValueKey(badge),
                    constraints: const BoxConstraints(minWidth: 20),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeWarm ? p.warn : p.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        color: badgeWarm
                            ? const Color(0xFF10131C)
                            : p.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/models/achievement.dart';
import '../../result/controllers/result_controller.dart';
import '../controllers/profile_controller.dart';
import 'weekly_report_sheet.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SafeArea(
      bottom: false,
      child: Obx(() {
        c.stats.data.value;
        c.games.signedIn.value;
        c.games.playerName.value;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _Header(c: c),
                const SizedBox(height: 18),
                _Segments(c: c),
                const SizedBox(height: 16),
                if (c.section.value == 0)
                  ..._stats(context, c)
                else
                  ..._cup(context, c),
              ],
            ),
          ),
        );
      }),
    );
  }

  List<Widget> _stats(BuildContext context, ProfileController c) {
    final p = context.pal;
    final (title, body) = c.strongest;
    final skillColors = [p.primary, p.accent, p.success, p.star];
    final skills = c.skills;
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: p.contrastSurface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'strongest_skill'.tr.toUpperCase(),
              style: TextStyle(
                color: p.onContrastMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .7,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: displayStyle(28, color: p.onContrast)),
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(color: p.onContrastMuted, fontSize: 14),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (_, box) {
          final cols = box.maxWidth >= 560 ? 4 : 2;
          final w = (box.maxWidth - 12 * (cols - 1)) / cols;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < skills.length; i++)
                SizedBox(
                  width: w,
                  child: _SkillTile(s: skills[i], color: skillColors[i]),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      AppCard(
        onTap: WeeklyReportSheet.show,
        semanticLabel: 'report_title'.tr,
        padding: const EdgeInsets.all(14),
        radius: 20,
        child: Row(
          children: [
            IconBadge(
              icon: Icons.psychology_rounded,
              color: p.primary,
              background: p.primary.withValues(alpha: .12),
              size: 44,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'report_title'.tr,
                    style: TextStyle(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'report_card_sub'.trParams({
                      'n': '${c.stats.weekNow.boards}',
                    }),
                    style: TextStyle(color: p.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: SectionLabel('achievements'.tr, padding: EdgeInsets.zero),
          ),
          if (c.games.signedIn.value)
            TextButton(
              onPressed: c.showAchievements,
              child: Text('see_all'.tr),
            ),
        ],
      ),
      const SizedBox(height: 4),
      LayoutBuilder(
        builder: (_, box) {
          final cols = box.maxWidth >= 560 ? 8 : 4;
          final w = (box.maxWidth - 10 * (cols - 1)) / cols;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final a in c.achievements)
                SizedBox(
                  width: w,
                  child: _Badge(c: c, a: a),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 20),
      SectionLabel('cloud_backup'.tr, padding: EdgeInsets.zero),
      const SizedBox(height: 8),
      _BackupCard(c: c),
    ];
  }

  List<Widget> _cup(BuildContext context, ProfileController c) {
    final p = context.pal;
    final rows = c.cup.value;
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: p.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Icon(Icons.emoji_events_rounded, size: 40, color: p.star),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'weekly_cup'.tr,
                    style: displayStyle(22, color: p.onPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'cup_sub'.trParams({
                      'n': '${LevelCatalog.weeklyBoards}',
                      'ends': c.cupEndsIn,
                    }),
                    style: TextStyle(
                      color: p.onPrimary.withValues(alpha: .82),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: !c.games.signedIn.value
            ? _CupConnect(c: c)
            : c.loadingCup.value && rows == null
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            : rows == null || rows.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'cup_empty'.tr,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium,
                ),
              )
            : Column(
                children: [
                  for (var i = 0; i < rows.length; i++)
                    _CupRow(
                      rank: rows[i].rank,
                      name: rows[i].isMe ? 'you'.tr : rows[i].name,
                      time: ResultController.fmt(
                        Duration(milliseconds: rows[i].ms),
                      ),
                      me: rows[i].isMe,
                      last: i == rows.length - 1,
                    ),
                ],
              ),
      ),
      const SizedBox(height: 10),
      Text(
        c.cupBestMs > 0
            ? 'cup_your_best'.trParams({
                'time': ResultController.fmt(
                  Duration(milliseconds: c.cupBestMs),
                ),
              })
            : 'cup_progress'.trParams({
                'n': '${c.cupBoard}',
                'total': '${LevelCatalog.weeklyBoards}',
              }),
        textAlign: TextAlign.center,
        style: context.text.bodyMedium,
      ),
      const SizedBox(height: 14),
      Pressable(
        onTap: c.playCup,
        semanticLabel: 'play_cup'.tr,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.contrastSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            c.cupFinished
                ? 'cup_try_again'.tr
                : (c.cupBoard == 0 ? 'play_cup'.tr : 'cup_continue'.tr),
            style: TextStyle(
              color: p.onContrast,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      ),
      if (c.games.signedIn.value) ...[
        const SizedBox(height: 6),
        TextButton(
          onPressed: c.showFullLeaderboard,
          child: Text('full_leaderboard'.tr),
        ),
      ],
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.c});

  final ProfileController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
          child: Text(c.initial, style: displayStyle(22, color: p.onPrimary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: displayStyle(22, color: p.ink),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    c.games.signedIn.value
                        ? Icons.cloud_done_rounded
                        : Icons.sports_esports_outlined,
                    size: 15,
                    color: c.games.signedIn.value ? p.successText : p.muted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      c.accountLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.settings_rounded,
          onTap: c.openSettings,
          semanticLabel: 'tab_settings'.tr,
        ),
      ],
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.c});

  final ProfileController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget seg(int i, String label) {
      final on = c.section.value == i;
      return Expanded(
        child: Pressable(
          onTap: () => c.section.value = i,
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
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color.lerp(p.background, p.line, .45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          seg(0, 'brain_stats'.tr),
          const SizedBox(width: 4),
          seg(1, 'leaderboard'.tr),
        ],
      ),
    );
  }
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.s, required this.color});

  final SkillStat s;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final trendColor = s.trendGood == null
        ? p.muted
        : (s.trendGood! ? p.successText : p.dangerText);
    return AppCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.labelKey.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                s.trend,
                style: TextStyle(
                  color: trendColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(s.value, style: displayStyle(26, color: p.ink)),
          ),
          const SizedBox(height: 8),
          AppProgressBar(value: s.ratio, height: 6, color: color),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.c, required this.a});

  final ProfileController c;
  final AchievementDef a;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final done = c.stats.isUnlocked(a);
    final progress = c.stats.progressOf(a).clamp(0, a.target);
    return Tooltip(
      message: '${a.descKey.tr} ($progress / ${a.target})',
      triggerMode: TooltipTriggerMode.tap,
      child: Semantics(
        label:
            '${a.titleKey.tr}, ${done ? 'unlocked'.tr : '$progress / ${a.target}'}',
        child: Opacity(
          opacity: done ? 1 : .55,
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.line),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: done ? a.tint : Color.lerp(p.background, p.line, .5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(a.icon, size: 22, color: done ? a.ink : p.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  a.titleKey.tr,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: p.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({required this.c});

  final ProfileController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final busy = c.games.busy.value;
    final last = c.games.lastBackup;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.sports_esports_rounded, color: p.primaryText),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  c.games.signedIn.value
                      ? (last == null
                            ? 'backup_never'.tr
                            : 'backup_last'.trParams({
                                'date':
                                    '${last.day}/${last.month}/${last.year}',
                              }))
                      : 'backup_explain'.tr,
                  style: context.text.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!c.games.signedIn.value)
            _SmallButton(
              label: busy ? 'connecting'.tr : 'connect_play_games'.tr,
              onTap: busy ? null : c.connect,
              filled: true,
            )
          else
            Row(
              children: [
                Expanded(
                  child: _SmallButton(
                    label: 'backup_now'.tr,
                    onTap: c.backup,
                    filled: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SmallButton(label: 'restore'.tr, onTap: c.restore),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap ?? () {},
      semanticLabel: label,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? p.contrastSurface : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: filled ? p.contrastSurface : p.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: filled ? p.onContrast : p.ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _CupConnect extends StatelessWidget {
  const _CupConnect({required this.c});

  final ProfileController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'cup_connect_body'.tr,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium,
          ),
          const SizedBox(height: 12),
          _SmallButton(
            label: c.games.busy.value
                ? 'connecting'.tr
                : 'connect_play_games'.tr,
            onTap: c.games.busy.value ? null : c.connect,
            filled: true,
          ),
        ],
      ),
    );
  }
}

class _CupRow extends StatelessWidget {
  const _CupRow({
    required this.rank,
    required this.name,
    required this.time,
    required this.me,
    required this.last,
  });

  final int rank;
  final String name;
  final String time;
  final bool me;
  final bool last;

  static const _avatars = [
    Color(0xFFE8590C),
    Color(0xFF0E9F8E),
    Color(0xFF7C3AED),
    Color(0xFF10131C),
    Color(0xFFC2255C),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: me ? p.primarySoft : null,
        border: last
            ? null
            : Border(bottom: BorderSide(color: p.line.withValues(alpha: .6))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '$rank',
              style: displayStyle(
                16,
                color: rank <= 3 ? p.accentText : p.muted,
              ),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: me ? p.primary : _avatars[rank % _avatars.length],
              shape: BoxShape.circle,
            ),
            child: Text(
              name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: me ? FontWeight.w700 : FontWeight.w500,
                color: p.ink,
              ),
            ),
          ),
          Text(time, style: displayStyle(16, color: p.ink)),
        ],
      ),
    );
  }
}

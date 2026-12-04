import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/weekly_report.dart';
import '../../../data/services/player_stats_service.dart';

/// The weekly brain report: this week next to the week before.
abstract final class WeeklyReportSheet {
  static Future<void> show() {
    final stats = Get.find<PlayerStatsService>();
    return AppSheet.show<void>(
      _Report(r: WeeklyReport(stats.weekNow, stats.weekBefore)),
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.r});

  final WeeklyReport r;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: IconBadge(
            icon: Icons.psychology_rounded,
            color: p.primary,
            background: p.primary.withValues(alpha: .12),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'report_title'.tr,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'report_sub'.tr,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 16),
        for (final line in r.lines) _Line(line: line),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_rounded, color: p.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  r.tipKey.tr,
                  style: context.text.bodyMedium?.copyWith(color: p.ink),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'got_it'.tr, onTap: Get.back<void>),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line});

  final ReportLine line;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ch = line.change;
    Widget? delta;
    if (ch != null && ch != 0) {
      final good = (ch > 0) == line.upIsGood;
      final unit = switch (line.key) {
        'skill_planning' => '%',
        'skill_speed' => ' s',
        'report_time' => ' min',
        _ => '',
      };
      final n = ch == ch.roundToDouble() ? ch.round().toString() : '$ch';
      delta = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: (good ? p.success : p.danger).withValues(alpha: .12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '${ch > 0 ? '+' : ''}$n$unit',
          style: TextStyle(
            color: good ? p.success : p.danger,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              line.key.tr,
              style: TextStyle(color: p.muted, fontSize: 15),
            ),
          ),
          ?delta,
          const SizedBox(width: 10),
          Text(
            line.value,
            style: TextStyle(
              color: p.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// A badge on the profile. [id] is stored in progress: never rename.
class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.icon,
    required this.tint,
    required this.ink,
    required this.target,
  });

  final String id;
  final IconData icon;
  final Color tint;
  final Color ink;

  /// Goal shown as "x / target" while locked.
  final int target;

  String get titleKey => 'ach_${id}_title';
  String get descKey => 'ach_${id}_desc';
}

abstract final class Achievements {
  static const all = <AchievementDef>[
    AchievementDef(
      id: 'first_picture',
      icon: Icons.image_rounded,
      tint: Color(0xFFE8ECFF),
      ink: Color(0xFF2E4BFF),
      target: 1,
    ),
    AchievementDef(
      id: 'flawless_10',
      icon: Icons.workspace_premium_rounded,
      tint: Color(0xFFFFF6DB),
      ink: Color(0xFFE0A100),
      target: 10,
    ),
    AchievementDef(
      id: 'week_streak',
      icon: Icons.local_fire_department_rounded,
      tint: Color(0xFFFFEDE2),
      ink: Color(0xFFE8590C),
      target: 7,
    ),
    AchievementDef(
      id: 'zen_master',
      icon: Icons.spa_rounded,
      tint: Color(0xFFE3F6F3),
      ink: Color(0xFF0E9F8E),
      target: 20,
    ),
    AchievementDef(
      id: 'speedster',
      icon: Icons.bolt_rounded,
      tint: Color(0xFFFDECEC),
      ink: Color(0xFFE5484D),
      target: 10,
    ),
    AchievementDef(
      id: 'collector',
      icon: Icons.collections_rounded,
      tint: Color(0xFFF1E8FF),
      ink: Color(0xFF7C3AED),
      target: 25,
    ),
    AchievementDef(
      id: 'century',
      icon: Icons.emoji_events_rounded,
      tint: Color(0xFFFFF6DB),
      ink: Color(0xFFB98200),
      target: 100,
    ),
    AchievementDef(
      id: 'big_board',
      icon: Icons.grid_on_rounded,
      tint: Color(0xFFE6F4FF),
      ink: Color(0xFF1C7ED6),
      target: 1,
    ),
  ];
}

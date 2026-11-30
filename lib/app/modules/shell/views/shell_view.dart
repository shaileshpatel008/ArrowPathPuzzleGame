import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/painters.dart';
import '../../album/views/album_view.dart';
import '../../home/views/home_view.dart';
import '../../levels/views/levels_view.dart';
import '../../profile/views/profile_view.dart';
import '../controllers/shell_controller.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tab = controller.tab.value;
      return PopScope(
        canPop: tab == ShellTab.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.handleBack();
        },
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 840;
            final page = AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.012),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(tab),
                child: switch (tab) {
                  ShellTab.home => const HomeView(),
                  ShellTab.levels => const LevelsView(),
                  ShellTab.album => const AlbumView(),
                  ShellTab.profile => const ProfileView(),
                },
              ),
            );
            if (wide) {
              return Scaffold(
                body: Row(
                  children: [
                    _Rail(current: tab, onSelect: controller.select),
                    Expanded(child: page),
                  ],
                ),
              );
            }
            return Scaffold(
              body: page,
              bottomNavigationBar: _NavBar(
                current: tab,
                onSelect: controller.select,
              ),
            );
          },
        ),
      );
    });
  }
}

const _tabs = [
  (ShellTab.home, Icons.home_rounded, 'tab_home'),
  (ShellTab.levels, Icons.grid_view_rounded, 'tab_levels'),
  (ShellTab.album, Icons.photo_library_rounded, 'tab_album'),
  (ShellTab.profile, Icons.person_rounded, 'tab_profile'),
];

/// Tablet navigation.
class _Rail extends StatelessWidget {
  const _Rail({required this.current, required this.onSelect});

  final ShellTab current;
  final ValueChanged<ShellTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: 104,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(right: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 20),
            const LogoMark(size: 40),
            const SizedBox(height: 28),
            for (final (tab, icon, label) in _tabs)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Pressable(
                  onTap: () {
                    if (tab != current) {
                      HapticFeedback.selectionClick();
                      onSelect(tab);
                    }
                  },
                  feedback: false,
                  semanticLabel: label.tr,
                  selected: tab == current,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        width: 60,
                        height: 34,
                        decoration: BoxDecoration(
                          color: tab == current
                              ? p.primarySoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: Icon(
                          icon,
                          color: tab == current ? p.primaryText : p.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label.tr,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: tab == current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: tab == current ? p.primaryText : p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.current, required this.onSelect});

  final ShellTab current;
  final ValueChanged<ShellTab> onSelect;

  static const _items = _tabs;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (final (tab, icon, label) in _items)
                Expanded(
                  child: Pressable(
                    onTap: () {
                      if (tab != current) {
                        HapticFeedback.selectionClick();
                        onSelect(tab);
                      }
                    },
                    feedback: false,
                    semanticLabel: label.tr,
                    selected: tab == current,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          width: tab == current ? 58 : 40,
                          height: 30,
                          decoration: BoxDecoration(
                            color: tab == current
                                ? p.primarySoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            icon,
                            size: 22,
                            color: tab == current ? p.primaryText : p.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label.tr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: tab == current
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: tab == current ? p.primaryText : p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

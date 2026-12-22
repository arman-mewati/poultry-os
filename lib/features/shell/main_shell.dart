import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/widgets/animated_pill_nav.dart';

class MainShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);

    final items = [
      PillNavItem(icon: LucideIcons.house, label: strings.tabHome),
      PillNavItem(icon: LucideIcons.bird, label: strings.tabFlocks),
      PillNavItem(icon: LucideIcons.heartPulse, label: strings.tabCare),
      PillNavItem(icon: LucideIcons.boxes, label: strings.tabInventory),
      PillNavItem(icon: LucideIcons.chartColumn, label: strings.tabReports),
    ];

    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(navigationShell.currentIndex),
          child: navigationShell,
        ),
      ),
      bottomNavigationBar: PremiumAnimatedPillNavBar(
        currentIndex: navigationShell.currentIndex,
        items: items,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

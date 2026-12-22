import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(farmStreamProvider).value;
    final notifs = ref.watch(notificationsStreamProvider).value ?? [];
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(strings.notifications),
        actions: [
          if (farm != null && notifs.any((n) => !n.isRead))
            TextButton(
              onPressed: () =>
                  ref.read(farmRepoProvider).markAllNotificationsRead(farm.id),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: notifs.isEmpty
          ? const EmptyStateView(
              icon: LucideIcons.bell,
              title: 'No notifications yet',
              subtitle:
                  'Vaccination, low-stock, expiry, and mortality alerts appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: notifs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final n = notifs[i];
                final isAlert = n.type == 'mortalityAlert' ||
                    n.type == 'lowInventory';
                return SolidCard(
                  color: n.isRead ? AppColors.surface : AppColors.secondary,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isAlert
                            ? LucideIcons.triangleAlert
                            : LucideIcons.bellRing,
                        color: isAlert ? AppColors.danger : AppColors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14)),
                            const SizedBox(height: 2),
                            Text(n.body,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('dd MMM, hh:mm a').format(n.createdAt),
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/notification_provider.dart';
import '../../config/theme.dart';
import '../../l10n/app_strings.dart';
import '../home/widgets/notification_card.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifProvider = context.watch<NotificationProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  Text(
                    context.tr('notifications'),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (notifProvider.unreadCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: MassarTheme.primaryColor.withAlpha(50),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${notifProvider.unreadCount}',
                        style: const TextStyle(
                          color: MassarTheme.primaryColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // List
            Expanded(
              child: notifProvider.notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            size: 48,
                            color: context.textTertiary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            context.tr('no_notifications'),
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: notifProvider.notifications.length,
                      itemBuilder: (context, index) {
                        final notification =
                            notifProvider.notifications[index];
                        return NotificationCard(
                          notification: notification,
                          onTap: () {
                            notifProvider.markAsRead(notification.id);
                            context.push('/notification-detail',
                                extra: notification);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

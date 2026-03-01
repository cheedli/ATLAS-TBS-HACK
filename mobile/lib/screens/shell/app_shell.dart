import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/user_provider.dart';
import '../../models/notification_item.dart';
import '../../l10n/app_strings.dart';

class AppShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  NotificationItem? _bannerNotif;
  Timer? _autoDismiss;
  bool _notifStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startNotificationsIfNeeded();
    });
  }

  void _startNotificationsIfNeeded() {
    if (_notifStarted) return;
    final userId = context.read<UserProvider>().userId;
    if (userId != null) {
      context.read<NotificationProvider>().startListening(userId);
      _notifStarted = true;
    }
  }

  void _showBanner(NotificationItem notif) {
    setState(() => _bannerNotif = notif);
    _autoDismiss?.cancel();
    _autoDismiss = Timer(const Duration(seconds: 4), _dismissBanner);
  }

  void _dismissBanner() {
    _autoDismiss?.cancel();
    if (mounted) setState(() => _bannerNotif = null);
  }

  @override
  void dispose() {
    _autoDismiss?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifProvider = context.watch<NotificationProvider>();
    final settings = context.watch<SettingsProvider>();
    final pending = notifProvider.pendingInApp;
    final unreadCount = notifProvider.unreadCount;

    if (pending != null && settings.isTypeEnabled(pending.type)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_bannerNotif?.id != pending.id) {
          _showBanner(pending);
        }
        notifProvider.clearPendingInApp();
      });
    } else if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifProvider.clearPendingInApp();
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          widget.navigationShell,
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            top: _bannerNotif != null ? 0 : -140,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: _bannerNotif != null
                  ? _InAppBanner(
                      notification: _bannerNotif!,
                      onTap: () {
                        final notif = _bannerNotif;
                        _dismissBanner();
                        if (notif != null) {
                          notifProvider.markAsRead(notif.id);
                          context.push('/notification-detail', extra: notif);
                        }
                      },
                      onDismiss: _dismissBanner,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.cardColor,
          border: Border(top: BorderSide(color: context.dividerThin)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: context.tr('home'),
                  isActive: widget.navigationShell.currentIndex == 0,
                  onTap: () => widget.navigationShell.goBranch(0),
                ),
                _NavItem(
                  icon: Icons.explore_rounded,
                  label: context.tr('discover'),
                  isActive: widget.navigationShell.currentIndex == 1,
                  onTap: () => widget.navigationShell.goBranch(1),
                ),
                _NavItem(
                  icon: Icons.description_rounded,
                  label: context.tr('apply'),
                  isActive: widget.navigationShell.currentIndex == 2,
                  onTap: () => widget.navigationShell.goBranch(2),
                ),
                _NavItem(
                  icon: Icons.mic_rounded,
                  label: context.tr('prep'),
                  isActive: widget.navigationShell.currentIndex == 3,
                  onTap: () => widget.navigationShell.goBranch(3),
                ),
                _NavItem(
                  icon: Icons.chat_rounded,
                  label: context.tr('chat'),
                  isActive: widget.navigationShell.currentIndex == 4,
                  onTap: () => widget.navigationShell.goBranch(4),
                ),
                _NavItem(
                  icon: Icons.notifications_rounded,
                  label: context.tr('notifications'),
                  isActive: widget.navigationShell.currentIndex == 5,
                  badge: unreadCount > 0 ? unreadCount : null,
                  onTap: () => widget.navigationShell.goBranch(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InAppBanner extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _InAppBanner({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.up,
      onDismissed: (_) => onDismiss(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: notification.color.withAlpha(70)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(50),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: notification.color.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(notification.icon,
                    color: notification.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      notification.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: context.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.displayMessage,
                      style: TextStyle(
                          fontSize: 12, color: context.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onDismiss,
                child:
                    Icon(Icons.close, size: 18, color: context.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final int? badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? MassarTheme.primaryColor.withAlpha(38)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: isActive
                        ? MassarTheme.primaryColor
                        : context.textTertiary,
                    size: 20,
                  ),
                ),
                if (badge != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF6B6B),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        badge! > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive
                    ? MassarTheme.primaryColor
                    : context.textTertiary,
              ),
            ),
          ],
        ),
    );
  }
}

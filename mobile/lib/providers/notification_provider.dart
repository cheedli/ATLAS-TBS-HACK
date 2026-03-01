import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_item.dart';
import '../services/supabase_service.dart';

class NotificationProvider extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  List<NotificationItem> _notifications = [];
  StreamSubscription? _subscription;
  bool _isLoading = false;
  Set<String> _seenIds = {};
  NotificationItem? _pendingInApp;

  List<NotificationItem> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.read).length;
  NotificationItem? get pendingInApp => _pendingInApp;

  void clearPendingInApp() {
    _pendingInApp = null;
  }

  void startListening(String userId) {
    _isLoading = true;
    notifyListeners();

    _subscription?.cancel();
    _subscription = _supabaseService.notificationsStream(userId).listen(
      (data) {
        final newNotifs =
            data.map((e) => NotificationItem.fromJson(e)).toList();

        // Detect new unread notifications for in-app banner
        if (_notifications.isNotEmpty) {
          for (final n in newNotifs) {
            if (!n.read && !_seenIds.contains(n.id)) {
              _pendingInApp = n;
              break;
            }
          }
        }
        _seenIds = newNotifs.map((n) => n.id).toSet();

        _notifications = newNotifs;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> loadNotifications(String userId) async {
    _isLoading = true;
    notifyListeners();

    _notifications = await _supabaseService.getNotifications(userId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> markAsRead(String notificationId) async {
    await _supabaseService.markRead(notificationId);
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      final old = _notifications[index];
      _notifications[index] = NotificationItem(
        id: old.id,
        userId: old.userId,
        type: old.type,
        title: old.title,
        shortMessage: old.shortMessage,
        message: old.message,
        sentAt: old.sentAt,
        read: true,
        actionData: old.actionData,
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

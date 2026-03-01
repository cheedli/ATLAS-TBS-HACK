// Conditional import: uses stub on web, real Firebase impl on mobile.
import 'notification_service_stub.dart'
    if (dart.library.io) 'notification_service_mobile.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  Future<void> initialize() => notifInitialize();

  Future<void> registerToken(String userId) => notifRegisterToken(userId);
}

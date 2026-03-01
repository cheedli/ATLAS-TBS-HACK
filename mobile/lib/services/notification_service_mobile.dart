import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'supabase_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

Future<void> notifInitialize() async {
  final fcm = FirebaseMessaging.instance;

  await fcm.requestPermission(alert: true, badge: true, sound: true);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  await _localNotifications.initialize(
    const InitializationSettings(android: androidSettings, iOS: iosSettings),
  );

  const androidChannel = AndroidNotificationChannel(
    'massar_channel',
    'MASSAR Notifications',
    description: 'Career agent notifications from MASSAR',
    importance: Importance.high,
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(androidChannel);

  FirebaseMessaging.onMessage.listen(_handleForeground);
  FirebaseMessaging.onMessageOpenedApp.listen((_) {});

  final initial = await fcm.getInitialMessage();
  if (initial != null) _handleForeground(initial);
}

void _handleForeground(RemoteMessage message) {
  final n = message.notification;
  if (n != null) {
    _localNotifications.show(
      n.hashCode,
      n.title,
      n.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'massar_channel',
          'MASSAR Notifications',
          channelDescription: 'Career agent notifications from MASSAR',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}

Future<void> notifRegisterToken(String userId) async {
  final fcm = FirebaseMessaging.instance;
  if (Platform.isIOS) {
    final apns = await fcm.getAPNSToken();
    if (apns == null) return;
  }
  final token = await fcm.getToken();
  if (token != null) {
    final platform = Platform.isIOS ? 'ios' : 'android';
    await SupabaseService().registerFcmToken(userId, token, platform);
  }
}

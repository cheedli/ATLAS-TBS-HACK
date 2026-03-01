import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/notification_item.dart';
import '../models/chat_message.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  // --- Users ---
  Future<Map<String, dynamic>> createUser(UserProfile profile) async {
    final response = await _client
        .from('users')
        .insert(profile.toJson())
        .select()
        .single();
    return response;
  }

  Future<Map<String, dynamic>?> getUser(String userId) async {
    final response = await _client
        .from('users')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return response;
  }

  // --- FCM Tokens ---
  Future<void> registerFcmToken(String userId, String token, String platform) async {
    await _client.from('fcm_tokens').upsert({
      'user_id': userId,
      'token': token,
      'platform': platform,
    }, onConflict: 'user_id,token');
  }

  // --- Notifications ---
  Future<List<NotificationItem>> getNotifications(String userId) async {
    final response = await _client
        .from('notifications_log')
        .select()
        .eq('user_id', userId)
        .order('sent_at', ascending: false)
        .limit(50);
    return (response as List)
        .map((e) => NotificationItem.fromJson(e))
        .toList();
  }

  Stream<List<Map<String, dynamic>>> notificationsStream(String userId) {
    return _client
        .from('notifications_log')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('sent_at', ascending: false)
        .limit(50);
  }

  Future<void> markRead(String notificationId) async {
    await _client
        .from('notifications_log')
        .update({'read': true})
        .eq('id', notificationId);
  }

  // --- Chat ---
  Future<List<ChatMessage>> getChatHistory(String userId) async {
    final response = await _client
        .from('chat_history')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: true);
    return (response as List)
        .map((e) => ChatMessage.fromJson(e))
        .toList();
  }
}

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../models/chat_message.dart';
import '../services/supabase_service.dart';
import '../config/constants.dart';

class ChatProvider extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  final Dio _dio = Dio(BaseOptions(baseUrl: AppConstants.backendUrl));
  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;

  Future<void> loadHistory(String userId) async {
    _isLoading = true;
    notifyListeners();

    _messages = await _supabaseService.getChatHistory(userId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> sendMessage(String userId, String text) async {
    // Add user message immediately for instant UI feedback
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      role: 'user',
      content: text,
      createdAt: DateTime.now(),
    );
    _messages.add(userMsg);
    _isSending = true;
    notifyListeners();

    try {
      final response = await _dio.post('/chat', data: {
        'user_id': userId,
        'message': text,
      });

      final reply = response.data['reply'] as String;
      final assistantMsg = ChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        userId: userId,
        role: 'assistant',
        content: reply,
        createdAt: DateTime.now(),
      );
      _messages.add(assistantMsg);
    } catch (e) {
      final errorMsg = ChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        userId: userId,
        role: 'assistant',
        content: 'Sorry, I couldn\'t connect to the server. Make sure the backend is running! 🔌',
        createdAt: DateTime.now(),
      );
      _messages.add(errorMsg);
    }

    _isSending = false;
    notifyListeners();
  }
}

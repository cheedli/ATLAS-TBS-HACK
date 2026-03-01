import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class UserProvider extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  String? _userId;
  UserProfile? _profile;
  bool _isLoading = false;

  String? get userId => _userId;
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _userId != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id');
    if (_userId != null) {
      await loadProfile();
    }
    notifyListeners();
  }

  Future<void> setUserId(String id) async {
    _userId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', id);
    await loadProfile();
    notifyListeners();
  }

  Future<void> loadProfile() async {
    if (_userId == null) return;
    _isLoading = true;
    notifyListeners();

    final data = await _supabaseService.getUser(_userId!);
    if (data != null) {
      _profile = UserProfile.fromJson(data);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    _userId = null;
    _profile = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    notifyListeners();
  }
}

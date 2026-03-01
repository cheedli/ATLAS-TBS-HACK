import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  String _language = 'en';
  final Set<String> _enabledTypes = {
    'job_match',
    'skill_alert',
    'github_nudge',
    'company_signal',
    'hackathon',
    'network_nudge',
    'linkedin_engagement',
    'agent_checkin',
    'goal_tracker',
    'emerging_opportunity',
  };

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  String get language => _language;
  Set<String> get enabledTypes => Set.unmodifiable(_enabledTypes);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('dark_mode') ?? true;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _language = prefs.getString('language') ?? 'en';
    final types = prefs.getStringList('enabled_types');
    if (types != null) {
      _enabledTypes
        ..clear()
        ..addAll(types);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', mode == ThemeMode.dark);
  }

  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);
  }

  bool isTypeEnabled(String type) => _enabledTypes.contains(type);

  Future<void> toggleNotificationType(String type) async {
    if (_enabledTypes.contains(type)) {
      _enabledTypes.remove(type);
    } else {
      _enabledTypes.add(type);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('enabled_types', _enabledTypes.toList());
  }
}

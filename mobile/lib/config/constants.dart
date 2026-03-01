class AppConstants {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String backendUrl =
      String.fromEnvironment('BACKEND_URL', defaultValue: 'http://127.0.0.1:8000');
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
}

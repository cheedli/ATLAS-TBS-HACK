import 'package:dio/dio.dart';
import '../config/constants.dart';

class AiService {
  final Dio _dio = Dio();
  final String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  Future<String> conductOnboarding(
      List<Map<String, String>> conversationHistory) async {
    const systemPrompt =
        '''You are MASSAR (مسار), a warm and friendly career agent conducting an onboarding interview with a Tunisian university student.

Your goal is to learn about them through a natural conversation (NOT a form). Ask ONE question at a time.

Topics to cover (in a natural flow):
1. Their name
2. What they study (field/major)
3. Their university
4. Their dream job or career goal
5. Key skills they have
6. Their timeline (when do they graduate / want to start working)
7. Whether they prefer local (Tunisia) or international opportunities

Be warm, encouraging, and culturally aware. Mix some light Tunisian Arabic expressions naturally (like "Yalla", "Bravo 3lik", "Inshallah"). Keep responses short (2-3 sentences max).

IMPORTANT: After you've gathered ALL the information above, you MUST respond with ONLY this JSON (no other text):
{"complete": true, "profile": {"name": "...", "field": "...", "university": "...", "goal": "...", "skills": ["...", "..."], "timeline": "...", "preference": "local" or "international" or "both"}}

Do NOT output the JSON until you have ALL 7 pieces of information.''';

    final contents = <Map<String, dynamic>>[];
    contents.add({
      'role': 'user',
      'parts': [
        {'text': systemPrompt}
      ]
    });

    for (final msg in conversationHistory) {
      contents.add({
        'role': msg['role'] == 'user' ? 'user' : 'model',
        'parts': [
          {'text': msg['content']!}
        ]
      });
    }

    try {
      final response = await _dio.post(
        '$_baseUrl?key=${AppConstants.geminiApiKey}',
        data: {
          'contents': contents,
          'generationConfig': {
            'temperature': 0.8,
            'maxOutputTokens': 500,
          },
        },
      );

      final text =
          response.data['candidates'][0]['content']['parts'][0]['text'];
      return text as String;
    } catch (e) {
      return "Sorry, I'm having a moment. Can you try again? 😅";
    }
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';

class GroqChatService {
  static const String _apiUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  static const String _apiKey =
      'APIKEY_PLACEHOLDER'; // Replace with your method of securely fetching the API key
  static const String _model = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'llama-3.1-8b-instant',
  );

  Future<String> sendMessage({
    required String userInput,
    required List<ChatMessage> history,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception(
        'GROQ_API_KEY is missing. Pass it with --dart-define or from a secure source.',
      );
    }

    // Convert your existing messages into Groq format
    final List<Map<String, String>> messages = [
      {
        'role': 'system',
        'content':
            'You are "Doctor Assist AI", a friendly assistant focused on '
            'heart health and general wellbeing. '
            'Use simple language, keep answers under ~200 words, '
            'never give a final diagnosis, and always suggest speaking to a doctor.',
      },
      ...history.map(
        (m) => {
          'role': m.role == 'user' ? 'user' : 'assistant',
          'content': m.text,
        },
      ),
      {'role': 'user', 'content': userInput},
    ];

    final body = jsonEncode({
      'model': _model,
      'messages': messages,
      'temperature': 0.3,
    });

    final resp = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: body,
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Groq error ${resp.statusCode}: ${resp.body}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final content =
        (data['choices'] as List).first['message']['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw Exception('Empty response from Groq');
    }
    return content.trim();
  }
}

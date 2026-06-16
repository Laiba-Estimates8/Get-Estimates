import 'package:flutter/foundation.dart';

class HomeOwnerAiChatConfig {
  HomeOwnerAiChatConfig._();

  static const String _apiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: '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',
  );
  static const String _model = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'llama-3.1-8b-instant',
  );

  static const String endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  static String get apiKey => _apiKey.trim();
  static String get model => _model.trim().isEmpty
      ? 'llama-3.1-8b-instant'
      : _model.trim();

  static bool get isConfigured => apiKey.isNotEmpty;

  static String get missingKeyMessage => kDebugMode
      ? 'Chatbot is ready, but the Groq API key is missing from app config.'
      : 'Chatbot is not configured yet. Please try again later.';
}

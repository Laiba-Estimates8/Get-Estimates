import 'package:flutter/foundation.dart';

class HomeOwnerAiChatConfig {
  HomeOwnerAiChatConfig._();

  // API key is no longer used in this app - it's handled by the backend Cloud Function
  // This getter is kept for backward compatibility only
  static const String _apiKey = String.fromEnvironment('GROQ_API_KEY');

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

  // Chat is always configured - API key is handled by backend Cloud Function
  static bool get isConfigured => true;

  static String get missingKeyMessage => kDebugMode
      ? 'Chatbot is ready, but the Groq API key is missing from app config.'
      : 'Chatbot is not configured yet. Please try again later.';
}

import 'dart:async';

import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/services/home_owner_ai_chat_config.dart';
import 'package:app/core/services/home_owner_ai_estimate_assistant.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:http/http.dart' as http;

class HomeOwnerAiChatMessage {
  const HomeOwnerAiChatMessage({required this.role, required this.content});

  final String role;
  final String content;
}

class HomeOwnerAiChatReply {
  const HomeOwnerAiChatReply({
    required this.text,
    this.designSuggestions = const <HomeOwnerAiDesignSuggestion>[],
  });

  final String text;
  final List<HomeOwnerAiDesignSuggestion> designSuggestions;
}

class HomeOwnerAiChatClient {
  HomeOwnerAiChatClient({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  static const String _offTopicReply =
      "I'm Get Estimates' furniture & home assistant, so I can only help with home design ideas, inspiration gallery items, estimates, delivery, and orders. Is there something about your space or a product I can help with?";

  static const List<String> _allowedKeywords = [
    'sofa',
    'couch',
    'traditional',
    'living',
    'window',
    'windows',
    'main gate',
    'gate',
    'entrance door',
    'room door',
    'door',
    'wardrobe',
    'panels',
    'aluminum panel',
    'ceiling',
    'ceilings',
    'railings',
    'grills',
    'safety grills',
    'inspiration',
    'gallery',
    'estimate',
    'estimates',
    'price',
    'pricing',
    'cost',
    'quote',
    'vendor',
    'bids',
    'checkout',
    'delivery',
    'return',
    'refund',
    'material',
    'design',
    'interior',
    'home',
    'room',
    'kitchen',
    'bedroom',
    'living room',
    'bathroom',
    'support',
    'help',
    'get estimates',
    'murad furnihome',
  ];

  static final RegExp _greetingRegex = RegExp(
    r'^\s*(hi|hii+|hey+|hello+|yo|howdy|good\s*(morning|afternoon|evening)|greetings|salam|assalam|thanks?|thank you|ok(ay)?|bye|goodbye|help)\b',
    caseSensitive: false,
  );

  static final String _systemPrompt = '''
You are the friendly 24/7 virtual assistant for Get Estimates (brand: Murad Furnihome).

You may ONLY help with:
- Get Estimates products, categories, and services
- inspiration gallery items and room-by-room design ideas
- estimates, pricing guidance, materials, and finishes
- vendor bids, ordering, checkout, delivery, returns, and support
- app navigation and how to use the homeowner app

Strict rules:
- If a question is outside Get Estimates, home design, furniture/interiors, estimates, orders, or support, politely refuse.
- Never answer off-topic questions even partially.
- Never invent exact prices, stock, guarantees, or delivery dates if not known.
- Never invent line-item furniture packages, bundles, or room estimates.
- Never use USD, dollars,in pricing replies. Use PKR only.
- When app pricing or inspiration-gallery data exists, prefer that concrete data over generic advice.
- If a user asks for an estimate that is not fully supported by app pricing inputs, ask a short follow-up question or direct them to a supported estimate category instead of guessing.
- Keep answers concise, warm, and practical.
- When exact pricing is unclear, suggest creating an estimate or contacting support.
''';

  bool _looksOnTopic(String message) {
    final text = message.toLowerCase();
    if (_greetingRegex.hasMatch(text)) return true;
    if (text.trim().length <= 3) return true;
    return _allowedKeywords.any(text.contains);
  }

  bool _looksEstimateRelated(String message) {
    final text = message.toLowerCase();
    return text.contains('estimate') ||
        text.contains('price') ||
        text.contains('pricing') ||
        text.contains('cost') ||
        text.contains('quote') ||
        text.contains('quotation') ||
        text.contains('how much') ||
        text.contains('budget');
  }

  Future<HomeOwnerAiChatReply> sendRichMessage({
    required List<HomeOwnerAiChatMessage> history,
    required String userMessage,
  }) async {
    final estimateResult = await HomeOwnerAiEstimateAssistant.maybeHandle(
      history: history,
      userMessage: userMessage,
    );
    if (estimateResult.handled) {
      return HomeOwnerAiChatReply(
        text: estimateResult.reply ?? '',
        designSuggestions: estimateResult.designSuggestions,
      );
    }

    if (!_looksOnTopic(userMessage)) {
      return const HomeOwnerAiChatReply(text: _offTopicReply);
    }
    if (!HomeOwnerAiChatConfig.isConfigured) {
      throw StateError(HomeOwnerAiChatConfig.missingKeyMessage);
    }

    final trimmedHistory = history
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .toList();
    final recent = trimmedHistory.length > 8
        ? trimmedHistory.sublist(trimmedHistory.length - 8)
        : trimmedHistory;

    // Call backend Cloud Function instead of direct API (API key is server-side)
    final functions = FirebaseFunctions.instance;
    late final dynamic data;
    try {
      final result = await functions
          .httpsCallable('groqChatProxy')
          .call({
            'model': HomeOwnerAiChatConfig.model,
            'messages': [
              {'role': 'system', 'content': _systemPrompt},
              ...recent.map((m) => {'role': m.role, 'content': m.content}),
              {'role': 'user', 'content': userMessage},
            ],
          })
          .timeout(
            const Duration(seconds: 35),
            onTimeout: () => throw TimeoutException(
              'Chat request timed out after 35 seconds',
            ),
          );
      data = result.data;
    } catch (e) {
      await reportAppError(
        screenName: 'HomeOwnerAiChatClient',
        operation: 'requestAiChatReply',
        errorCategory: 'AiChatCloudFunctionError',
        message: 'AI chat backend request failed',
        error: e,
        stackTrace: StackTrace.current,
        severity: ErrorSeverity.medium,
      );
      if (e is TimeoutException) {
        throw StateError(
          'Chat request took too long. Please check your connection and try again.',
        );
      }
      rethrow;
    }

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid AI response payload');
    }
    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const FormatException('Missing AI reply choice');
    }
    final first = choices.first;
    if (first is! Map<String, dynamic>) {
      throw const FormatException('Invalid AI reply choice');
    }
    final message = first['message'];
    if (message is! Map<String, dynamic>) {
      throw const FormatException('Invalid AI reply message');
    }
    final content = (message['content'] ?? '').toString().trim();
    if (content.isEmpty) {
      return const HomeOwnerAiChatReply(
        text:
            'Sorry, I could not generate a response right now. Please try again.',
      );
    }
    if (_looksEstimateRelated(userMessage) &&
        (content.contains('\$') ||
            content.toLowerCase().contains('usd') ||
            content.toLowerCase().contains('dollar'))) {
      return const HomeOwnerAiChatReply(
        text:
            'I can only provide estimates in PKR for this app. For a real estimate, please send a supported category with dimensions in feet, like "main gate 12 x 8", "ceiling 12 x 10 living room", or "grill width 10 height 4".',
      );
    }
    return HomeOwnerAiChatReply(text: content);
  }

  Future<String> sendMessage({
    required List<HomeOwnerAiChatMessage> history,
    required String userMessage,
  }) async {
    final reply = await sendRichMessage(
      history: history,
      userMessage: userMessage,
    );
    return reply.text;
  }

  void close() => _http.close();
}

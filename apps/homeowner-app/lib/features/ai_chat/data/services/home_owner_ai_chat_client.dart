import 'dart:async';
import 'dart:convert';

import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/services/home_owner_ai_chat_config.dart';
import 'package:app/features/ai_chat/data/services/home_owner_ai_estimate_assistant.dart';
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

    if (!HomeOwnerAiChatConfig.isConfigured) {
      throw StateError(HomeOwnerAiChatConfig.missingKeyMessage);
    }

    final trimmedHistory = history
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .toList();
    final recent = trimmedHistory.length > 8
        ? trimmedHistory.sublist(trimmedHistory.length - 8)
        : trimmedHistory;

    late final Map<String, dynamic> data;
    try {
      final response = await _http
          .post(
            Uri.parse(HomeOwnerAiChatConfig.endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'history': recent
                  .map((m) => {'role': m.role, 'content': m.content})
                  .toList(),
              'userMessage': userMessage,
            }),
          )
          .timeout(
            const Duration(seconds: 35),
            onTimeout: () => throw TimeoutException(
              'Chat request timed out after 35 seconds',
            ),
          );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('Chat backend returned ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid AI response payload');
      }
      data = decoded;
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

    final content = (data['reply'] ?? '').toString().trim();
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

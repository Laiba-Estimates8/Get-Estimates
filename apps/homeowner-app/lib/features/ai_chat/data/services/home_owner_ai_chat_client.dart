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

class HomeOwnerAiChatUserProfile {
  const HomeOwnerAiChatUserProfile({
    required this.fullName,
    required this.whatsappNumber,
  });

  final String fullName;
  final String whatsappNumber;

  bool get isEmpty => fullName.trim().isEmpty && whatsappNumber.trim().isEmpty;

  Map<String, String> toJson() => <String, String>{
    'fullName': fullName.trim(),
    'whatsappNumber': whatsappNumber.trim(),
  };
}

class HomeOwnerAiChatReply {
  const HomeOwnerAiChatReply({
    required this.text,
    this.designSuggestions = const <HomeOwnerAiDesignSuggestion>[],
    this.responseKind = '',
    this.title = '',
    this.subtitle = '',
    this.items = const <String>[],
    this.actions = const <HomeOwnerAiChatAction>[],
    this.chatId = '',
    this.ticketId = '',
    this.mode = '',
    this.reason = '',
    this.context = const <String, dynamic>{},
  });

  final String text;
  final List<HomeOwnerAiDesignSuggestion> designSuggestions;
  final String responseKind;
  final String title;
  final String subtitle;
  final List<String> items;
  final List<HomeOwnerAiChatAction> actions;
  final String chatId;
  final String ticketId;
  final String mode;
  final String reason;
  final Map<String, dynamic> context;
}

class HomeOwnerAiChatAction {
  const HomeOwnerAiChatAction({
    required this.id,
    required this.label,
    required this.type,
    required this.value,
  });

  final String id;
  final String label;
  final String type;
  final String value;
}

class HomeOwnerAiChatClient {
  HomeOwnerAiChatClient({
    http.Client? httpClient,
    HomeOwnerAiChatUserProfile? userProfile,
    String? sessionId,
    Map<String, dynamic> initialCustomerContext = const <String, dynamic>{},
  }) : _http = httpClient ?? http.Client(),
       _userProfile = userProfile?.isEmpty == true ? null : userProfile,
       _chatId = sessionId?.trim().isNotEmpty == true
           ? sessionId!.trim()
           : 'GE-CHAT-HO-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
       _customerContext = Map<String, dynamic>.from(initialCustomerContext);

  final http.Client _http;
  final HomeOwnerAiChatUserProfile? _userProfile;
  final String _chatId;
  Map<String, dynamic> _customerContext;

  Future<HomeOwnerAiChatReply> sendRichMessage({
    required List<HomeOwnerAiChatMessage> history,
    required String userMessage,
  }) async {
    if (!HomeOwnerAiChatConfig.isConfigured) {
      throw StateError(HomeOwnerAiChatConfig.missingKeyMessage);
    }

    final trimmedHistory = history
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .toList();
    // Keep the mobile request contract aligned with the website. The Worker
    // remains authoritative and may apply a smaller server-side history cap.
    final recent = trimmedHistory.length > 12
        ? trimmedHistory.sublist(trimmedHistory.length - 12)
        : trimmedHistory;
    final profile = _userProfile?.toJson();
    final profileContext = profile == null
        ? ''
        : 'Registered customer: ${profile['fullName']}; WhatsApp: ${profile['whatsappNumber']}.';

    late final Map<String, dynamic> data;
    try {
      final response = await _http
          .post(
            Uri.parse(HomeOwnerAiChatConfig.endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': userMessage,
              'history': recent
                  .map(
                    (m) => {
                      'role': m.role,
                      'content': m.content.length > 300
                          ? m.content.substring(0, 300)
                          : m.content,
                    },
                  )
                  .toList(),
              'userMessage': userMessage,
              'chatId': _chatId,
              'sessionId': _chatId,
              'pageUrl': 'app://homeowner/ai-chat',
              'pageTitle': 'Get Estimates Homeowner App',
              'extraContext': profileContext,
              'userProfile': profile,
              'customerContext': _customerContext,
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
    final ui = data['ui'] is Map
        ? Map<String, dynamic>.from(data['ui'] as Map)
        : const <String, dynamic>{};
    final rawActions = ui['actions'];
    final responseContext = data['context'] is Map
        ? Map<String, dynamic>.from(data['context'] as Map)
        : const <String, dynamic>{};
    final reason = (data['reason'] ?? '').toString();
    _customerContext = <String, dynamic>{
      ..._customerContext,
      ...responseContext,
      'lastCustomerMessage': userMessage,
      if (reason.isNotEmpty) 'lastIntent': reason,
    };
    return HomeOwnerAiChatReply(
      text: content,
      responseKind: (ui['kind'] ?? '').toString(),
      title: (ui['title'] ?? '').toString(),
      subtitle: (ui['subtitle'] ?? '').toString(),
      items:
          (ui['items'] as List?)
              ?.map((item) => item.toString())
              .where((item) => item.trim().isNotEmpty)
              .toList(growable: false) ??
          const <String>[],
      actions: rawActions is List
          ? rawActions
                .whereType<Map>()
                .map((raw) {
                  final action = Map<String, dynamic>.from(raw);
                  return HomeOwnerAiChatAction(
                    id: (action['id'] ?? '').toString(),
                    label: (action['label'] ?? '').toString(),
                    type: (action['type'] ?? '').toString(),
                    value: (action['value'] ?? '').toString(),
                  );
                })
                .where((action) => action.label.isNotEmpty)
                .toList(growable: false)
          : const <HomeOwnerAiChatAction>[],
      chatId: (data['chatId'] ?? _chatId).toString(),
      ticketId: (data['ticketId'] ?? '').toString(),
      mode: (data['mode'] ?? '').toString(),
      reason: reason,
      context: Map<String, dynamic>.unmodifiable(_customerContext),
    );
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

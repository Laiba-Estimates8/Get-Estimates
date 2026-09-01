import 'dart:convert';

import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('matches the website chat request and context contract', () async {
    final requests = <Map<String, dynamic>>[];
    var responseNumber = 0;
    final httpClient = MockClient((request) async {
      requests.add(
        Map<String, dynamic>.from(
          jsonDecode(request.body) as Map<String, dynamic>,
        ),
      );
      responseNumber += 1;
      return http.Response(
        jsonEncode(<String, dynamic>{
          'reply': 'Shared assistant reply $responseNumber',
          'mode': 'AI Assistant',
          'reason': 'reason_$responseNumber',
          'chatId': 'GE-CHAT-HO-TEST',
          'ticketId': null,
          'ui': <String, dynamic>{
            'kind': 'guidance',
            'title': 'AI Assistant',
            'subtitle': 'Shared subtitle',
            'items': <String>['One shared response item'],
            'actions': <Map<String, String>>[
              <String, String>{
                'id': 'materials',
                'label': 'Material suggestions',
                'type': 'quick_reply',
                'value': 'Suggest suitable materials for my project',
              },
            ],
          },
          'context': <String, dynamic>{'serverValue': responseNumber},
        }),
        200,
        headers: const <String, String>{'content-type': 'application/json'},
      );
    });
    final client = HomeOwnerAiChatClient(
      httpClient: httpClient,
      sessionId: 'GE-CHAT-HO-TEST',
      userProfile: const HomeOwnerAiChatUserProfile(
        fullName: 'Home Owner',
        whatsappNumber: '+923001234567',
      ),
    );
    final history = List<HomeOwnerAiChatMessage>.generate(
      14,
      (index) => HomeOwnerAiChatMessage(
        role: index.isEven ? 'user' : 'assistant',
        content: index == 13 ? 'x' * 320 : 'message-$index',
      ),
    );

    final firstReply = await client.sendRichMessage(
      history: history,
      userMessage: 'Which material should I use?',
    );
    await client.sendRichMessage(
      history: history,
      userMessage: 'What about outdoor use?',
    );

    expect(requests, hasLength(2));
    final first = requests.first;
    expect(first['message'], 'Which material should I use?');
    expect(first['userMessage'], 'Which material should I use?');
    expect(first['sessionId'], 'GE-CHAT-HO-TEST');
    expect(first['chatId'], 'GE-CHAT-HO-TEST');
    expect(first['pageUrl'], 'app://homeowner/ai-chat');
    expect(first['pageTitle'], 'Get Estimates Homeowner App');
    expect(
      first['extraContext'],
      'Registered customer: Home Owner; WhatsApp: +923001234567.',
    );
    expect(first['userProfile'], <String, String>{
      'fullName': 'Home Owner',
      'whatsappNumber': '+923001234567',
    });
    expect(first['customerContext'], isEmpty);
    final sentHistory = first['history'] as List<dynamic>;
    expect(sentHistory, hasLength(12));
    expect(
      (sentHistory.last as Map<String, dynamic>)['content'].toString().length,
      300,
    );

    final secondContext = Map<String, dynamic>.from(
      requests.last['customerContext'] as Map,
    );
    expect(secondContext['serverValue'], 1);
    expect(secondContext['lastIntent'], 'reason_1');
    expect(
      secondContext['lastCustomerMessage'],
      'Which material should I use?',
    );
    expect(firstReply.reason, 'reason_1');
    expect(firstReply.subtitle, 'Shared subtitle');
    expect(firstReply.context['lastIntent'], 'reason_1');
    expect(firstReply.actions.single.type, 'quick_reply');

    client.close();
  });

  test('sends the shared Worker contract and parses support actions', () async {
    late Map<String, dynamic> requestBody;
    final client = HomeOwnerAiChatClient(
      httpClient: MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        expect(request.url.path, '/api/chat');
        expect(request.headers['content-type'], 'application/json');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'reply': 'Your request is ready for human support.',
            'mode': 'Support Team',
            'chatId': 'GE-CHAT-HO-TEST',
            'ticketId': 'GE-TKT-HO-TEST',
            'ui': <String, dynamic>{
              'kind': 'support_connection',
              'title': 'Connect with Support Team',
              'subtitle': 'The support agent will review the shared context.',
              'items': <String>['Continue on the same support ticket'],
              'actions': <Map<String, String>>[
                <String, String>{
                  'id': 'continue_whatsapp',
                  'label': 'Continue on WhatsApp',
                  'type': 'connect_support',
                  'value': 'whatsapp',
                },
              ],
            },
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }),
    );

    final reply = await client.sendRichMessage(
      history: const <HomeOwnerAiChatMessage>[
        HomeOwnerAiChatMessage(role: 'assistant', content: 'Welcome'),
      ],
      userMessage: 'I need a human expert.',
    );

    expect(requestBody['userMessage'], 'I need a human expert.');
    expect(requestBody['chatId'], requestBody['sessionId']);
    expect(reply.mode, 'Support Team');
    expect(reply.responseKind, 'support_connection');
    expect(reply.subtitle, 'The support agent will review the shared context.');
    expect(reply.ticketId, 'GE-TKT-HO-TEST');
    expect(reply.actions.single.type, 'connect_support');
    expect(reply.actions.single.label, 'Continue on WhatsApp');
    client.close();
  });
}

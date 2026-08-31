import 'dart:convert';

import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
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
    expect(reply.ticketId, 'GE-TKT-HO-TEST');
    expect(reply.actions.single.type, 'connect_support');
    expect(reply.actions.single.label, 'Continue on WhatsApp');
    client.close();
  });
}

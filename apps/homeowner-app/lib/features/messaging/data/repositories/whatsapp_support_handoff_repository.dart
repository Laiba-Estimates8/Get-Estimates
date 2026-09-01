import 'dart:convert';

import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:app/features/messaging/domain/repositories/support_whatsapp_handoff_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsappSupportHandoffRepository
    implements SupportWhatsAppHandoffRepository {
  WhatsappSupportHandoffRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _supportNumber = '923111780222';
  final FirebaseFirestore _firestore;

  String _ticketIdFor(String homeownerId) {
    final safe = homeownerId
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = safe.length <= 8 ? safe : safe.substring(safe.length - 8);
    return 'GE-TKT-HO-${suffix.isEmpty ? 'GUEST' : suffix}';
  }

  String _workerTicketIdFor(String chatId) {
    var hash = 2166136261;
    for (final codeUnit in chatId.codeUnits) {
      hash = ((hash ^ codeUnit) * 16777619) & 0xFFFFFFFF;
    }
    final stable = hash
        .toRadixString(36)
        .toUpperCase()
        .padLeft(7, '0')
        .substring(0, 7);
    return 'GE-TKT-$stable';
  }

  @override
  Future<void> shareAiExchange({
    required String homeownerId,
    required String userMessage,
    required String assistantMessage,
    String responseKind = '',
    String responseTitle = '',
    String responseSubtitle = '',
    List<String> responseItems = const <String>[],
    List<Map<String, String>> responseActions = const <Map<String, String>>[],
    String chatId = '',
    String ticketId = '',
    String responseMode = '',
  }) async {
    final normalizedId = homeownerId.trim();
    if (normalizedId.isEmpty) return;
    final threadId = homeownerSupportThreadDocId(normalizedId);
    await homeownerEnsureSupportThread(normalizedId);
    final threadRef = _firestore.collection('support_threads').doc(threadId);
    final userRef = threadRef.collection('messages').doc();
    final assistantRef = threadRef.collection('messages').doc();
    final ratingMatch = RegExp(
      r'(?:rate|rating)\s*(?:support\s*)?[:=-]?\s*([1-5])',
      caseSensitive: false,
    ).firstMatch(userMessage);
    final supportRating = int.tryParse(ratingMatch?.group(1) ?? '');
    final lowerMessage = userMessage.toLowerCase();
    final confirmsResolved =
        lowerMessage.contains('issue is resolved') ||
        lowerMessage.contains('issue was solved') ||
        lowerMessage.contains('support issue is resolved');
    final confirmsOpen =
        lowerMessage.contains('not resolved') ||
        lowerMessage.contains('still need help');
    final batch = _firestore.batch();
    batch.set(userRef, {
      'senderId': normalizedId,
      'senderType': 'customer',
      'text': userMessage,
      'sourceChannel': 'homeowner_ai_assistant',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(assistantRef, {
      'senderId': 'support_ai',
      'senderType': 'assistant',
      'text': assistantMessage,
      'sourceChannel': 'homeowner_ai_assistant',
      if (responseKind.isNotEmpty) 'responseKind': responseKind,
      if (responseTitle.isNotEmpty) 'responseTitle': responseTitle,
      if (responseSubtitle.isNotEmpty) 'responseSubtitle': responseSubtitle,
      if (responseItems.isNotEmpty) 'responseItems': responseItems,
      if (responseActions.isNotEmpty) 'responseActions': responseActions,
      if (chatId.isNotEmpty) 'chatId': chatId,
      if (ticketId.isNotEmpty) 'ticketId': ticketId,
      if (responseMode.isNotEmpty) 'responseMode': responseMode,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'lastMessage': assistantMessage.length > 200
          ? '${assistantMessage.substring(0, 200)}…'
          : assistantMessage,
      'messageCount': FieldValue.increment(2),
      'latestUserMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'chatId': chatId.isEmpty ? threadId : chatId,
      'supportTicketId': ticketId.isEmpty
          ? _ticketIdFor(normalizedId)
          : ticketId,
      'customerContextJson': _buildCustomerContextJson(
        userMessage: userMessage,
        previousContext: null,
      ),
      ...?supportRating == null
          ? null
          : <String, Object?>{
              'supportRating': supportRating,
              'supportFeedbackAt': FieldValue.serverTimestamp(),
            },
      if (confirmsResolved) 'supportResolvedByCustomer': true,
      if (confirmsOpen) 'supportResolvedByCustomer': false,
      if (confirmsResolved) 'status': 'customer_confirmed_resolved',
      if (confirmsOpen) 'status': 'open',
    }, SetOptions(merge: true));
    await batch.commit();
  }

  String _buildCustomerContextJson({
    required String userMessage,
    String? previousContext,
  }) {
    return '{"latestCustomerMessage":${jsonEncode(userMessage)},"previousContext":${jsonEncode(previousContext ?? '')}}';
  }

  @override
  Future<void> open({
    required String? homeownerId,
    required String customerName,
    String chatId = '',
    String ticketId = '',
  }) async {
    final normalizedId = homeownerId?.trim() ?? '';
    final threadId = normalizedId.isEmpty
        ? ''
        : homeownerSupportThreadDocId(normalizedId);
    final reference = chatId.trim().isNotEmpty
        ? chatId.trim()
        : (threadId.isEmpty ? '' : threadId);
    final resolvedTicketId = ticketId.trim().isNotEmpty
        ? ticketId.trim()
        : (reference.toUpperCase().startsWith('GE-CHAT-')
              ? _workerTicketIdFor(reference)
              : (normalizedId.isEmpty ? '' : _ticketIdFor(normalizedId)));

    if (normalizedId.isNotEmpty) {
      try {
        await homeownerEnsureSupportThread(normalizedId);
        await _firestore.collection('support_threads').doc(threadId).set({
          'handoffReference': reference,
          'chatId': reference,
          'supportTicketId': resolvedTicketId,
          'handoffStatus': 'awaiting_support',
          'sourceChannel': 'homeowner_app_whatsapp',
          'whatsappHandoffRequestedAt': FieldValue.serverTimestamp(),
          'transcriptSharedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // WhatsApp remains available if support-queue synchronization is
        // temporarily unavailable; the existing thread is not modified.
      }
    }

    final displayName = customerName.trim().isEmpty
        ? 'a Get Estimates homeowner'
        : customerName.trim();
    final referenceLine = reference.isEmpty
        ? ''
        : '\nChat ID: $reference\nSupport ticket: $resolvedTicketId';
    final message =
        'Assalam-o-Alaikum, I need help from Get Estimates Support.\n\n'
        'My name is $displayName.$referenceLine\n\n'
        'I have already discussed my requirements in the Get Estimates app. '
        'Please review my shared support conversation and guide me with the next step.';
    final uri = Uri.https('wa.me', '/$_supportNumber', <String, String>{
      'text': message,
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      throw StateError('WhatsApp could not be opened on this device.');
    }
  }
}

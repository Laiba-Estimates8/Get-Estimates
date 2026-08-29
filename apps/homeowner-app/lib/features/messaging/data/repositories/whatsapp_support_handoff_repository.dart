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

  @override
  Future<void> shareAiExchange({
    required String homeownerId,
    required String userMessage,
    required String assistantMessage,
  }) async {
    final normalizedId = homeownerId.trim();
    if (normalizedId.isEmpty) return;
    final threadId = homeownerSupportThreadDocId(normalizedId);
    await homeownerEnsureSupportThread(normalizedId);
    final threadRef = _firestore.collection('support_threads').doc(threadId);
    final userRef = threadRef.collection('messages').doc();
    final assistantRef = threadRef.collection('messages').doc();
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
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'lastMessage': assistantMessage.length > 200
          ? '${assistantMessage.substring(0, 200)}…'
          : assistantMessage,
      'messageCount': FieldValue.increment(2),
      'latestUserMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  @override
  Future<void> open({
    required String? homeownerId,
    required String customerName,
  }) async {
    final normalizedId = homeownerId?.trim() ?? '';
    final threadId = normalizedId.isEmpty
        ? ''
        : homeownerSupportThreadDocId(normalizedId);
    final reference = threadId.isEmpty ? '' : threadId;

    if (normalizedId.isNotEmpty) {
      try {
        await homeownerEnsureSupportThread(normalizedId);
        await _firestore.collection('support_threads').doc(threadId).set({
          'handoffReference': reference,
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
        : '\nSupport reference: $reference';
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

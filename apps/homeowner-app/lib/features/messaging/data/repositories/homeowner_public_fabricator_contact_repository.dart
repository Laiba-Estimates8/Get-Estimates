import 'dart:async';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/messaging/domain/entities/public_fabricator_contact_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerPublicFabricatorContactRepository {
  HomeownerPublicFabricatorContactRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get currentUserId =>
      HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ??
      _auth.currentUser?.uid;

  static String threadIdFor({
    required String homeownerId,
    required String fabricatorId,
  }) => 'public_contact_${homeownerId}_$fabricatorId';

  Stream<PublicFabricatorContactThreadView?> watchThread({
    required String fabricatorId,
    required String fabricatorName,
    required String companyName,
    required String avatarUrl,
    int messageLimit = 50,
  }) {
    final homeownerId = currentUserId?.trim() ?? '';
    final normalizedFabricatorId = fabricatorId.trim();
    if (homeownerId.isEmpty || normalizedFabricatorId.isEmpty) {
      return Stream<PublicFabricatorContactThreadView?>.value(null);
    }
    final threadId = threadIdFor(
      homeownerId: homeownerId,
      fabricatorId: normalizedFabricatorId,
    );
    final threadRef = _firestore
        .collection('fabricator_public_threads')
        .doc(threadId);

    return Stream<PublicFabricatorContactThreadView?>.multi((controller) {
      Map<String, dynamic>? threadData;
      List<PublicFabricatorContactMessage> messages =
          const <PublicFabricatorContactMessage>[];

      void emitCurrent() {
        if (controller.isClosed) {
          return;
        }
        final data = threadData ?? const <String, dynamic>{};
        controller.add(
          PublicFabricatorContactThreadView(
            threadId: threadId,
            homeownerId: homeownerId,
            fabricatorId: normalizedFabricatorId,
            fabricatorName: _firstNonEmpty([
              data['fabricatorName'],
              fabricatorName,
              'Fabricator',
            ]),
            companyName: _firstNonEmpty([data['companyName'], companyName]),
            avatarUrl: _firstNonEmpty([data['fabricatorAvatarUrl'], avatarUrl]),
            homeownerCanSend: true,
            fabricatorReplyEnabled:
                _boolFromAny(data['fabricatorReplyEnabled']) ?? false,
            subscriptionPublicStatus: _firstNonEmpty([
              data['subscriptionPublicStatus'],
            ]),
            subscriptionPlanLabel: _firstNonEmpty([
              data['subscriptionPlanLabel'],
            ]),
            subscriptionContactAdminRequired:
                _boolFromAny(data['subscriptionContactAdminRequired']) ?? false,
            messages: messages,
          ),
        );
      }

      final threadSub = threadRef.snapshots().listen((snapshot) {
        threadData = snapshot.data();
        emitCurrent();
      }, onError: controller.addError);
      final messageSub = threadRef
          .collection('messages')
          .orderBy('createdAt')
          .limitToLast(messageLimit)
          .snapshots()
          .listen((snapshot) {
            messages = snapshot.docs
                .map(
                  (doc) => PublicFabricatorContactMessage(
                    id: doc.id,
                    senderId: (doc.data()['senderId'] ?? '').toString(),
                    text: (doc.data()['text'] ?? '').toString(),
                    createdAt: _dateTimeFromAny(doc.data()['createdAt']),
                    messageType: (doc.data()['messageType'] ?? 'text')
                        .toString(),
                    imageBase64: (doc.data()['imageBase64'] ?? '').toString(),
                    product: doc.data()['product'] is Map
                        ? Map<String, dynamic>.from(
                            doc.data()['product'] as Map,
                          )
                        : null,
                  ),
                )
                .toList(growable: false);
            emitCurrent();
          }, onError: controller.addError);

      controller.onCancel = () async {
        await threadSub.cancel();
        await messageSub.cancel();
      };
    });
  }

  Future<void> sendMessage({
    required String fabricatorId,
    required String fabricatorName,
    required String companyName,
    required String avatarUrl,
    required String text,
    required String source,
    String sourceProjectId = '',
    String messageType = 'text',
    String imageBase64 = '',
  }) async {
    final homeowner = _auth.currentUser;
    final homeownerId = homeowner?.uid.trim() ?? '';
    final normalizedFabricatorId = fabricatorId.trim();
    final trimmedText = text.trim();
    final normalizedImageBase64 = imageBase64.trim();
    final normalizedType = messageType.trim().isEmpty
        ? 'text'
        : messageType.trim();
    if (homeownerId.isEmpty || normalizedFabricatorId.isEmpty) {
      throw StateError('Sign in again to continue.');
    }
    if (trimmedText.isEmpty && normalizedImageBase64.isEmpty) {
      throw StateError('Write your message first.');
    }

    final threadId = threadIdFor(
      homeownerId: homeownerId,
      fabricatorId: normalizedFabricatorId,
    );
    final threadRef = _firestore
        .collection('fabricator_public_threads')
        .doc(threadId);
    final messageRef = threadRef.collection('messages').doc();
    final publicFabricator = await _firestore
        .collection('fabricators')
        .doc(normalizedFabricatorId)
        .get();
    final fabricatorData = publicFabricator.data() ?? const <String, dynamic>{};
    if (fabricatorData['publicProfileEnabled'] != true) {
      throw StateError('This Fabricator profile is not publicly available.');
    }
    final homeownerProfile = await _firestore
        .collection('users')
        .doc(homeownerId)
        .get();
    final homeownerData = homeownerProfile.data() ?? const <String, dynamic>{};
    final homeownerName = _firstNonEmpty([
      homeownerData['fullName'],
      homeownerData['name'],
      homeowner?.displayName,
      'Homeowner',
    ]);
    final homeownerAvatar = _firstNonEmpty([
      homeownerData['photoUrl'],
      homeownerData['profileImageUrl'],
      homeowner?.photoURL,
    ]);
    final resolvedFabricatorName = _firstNonEmpty([
      fabricatorData['fullName'],
      fabricatorData['name'],
      fabricatorName,
      'Fabricator',
    ]);
    final resolvedCompanyName = _firstNonEmpty([
      fabricatorData['companyName'],
      fabricatorData['businessName'],
      companyName,
    ]);
    final resolvedAvatarUrl = _firstNonEmpty([
      fabricatorData['photoUrl'],
      fabricatorData['profileImageUrl'],
      avatarUrl,
    ]);

    if (_auth.currentUser?.uid != homeownerId) {
      throw StateError(
        'Your account changed. Please reopen this conversation.',
      );
    }
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(threadRef);
      transaction.set(threadRef, <String, Object?>{
        'threadId': threadId,
        'homeownerId': homeownerId,
        'fabricatorId': normalizedFabricatorId,
        'participants': <String>[homeownerId, normalizedFabricatorId],
        'source': source.trim().isNotEmpty ? source.trim() : 'public_profile',
        'sourceProjectId': sourceProjectId.trim(),
        'homeownerName': homeownerName,
        'homeownerAvatarUrl': homeownerAvatar,
        'fabricatorName': resolvedFabricatorName,
        'companyName': resolvedCompanyName,
        'fabricatorAvatarUrl': resolvedAvatarUrl,
        'homeownerMessageInitiationEnabled':
            _boolFromAny(fabricatorData['homeownerMessageInitiationEnabled']) ??
            true,
        'fabricatorReplyEnabled':
            _boolFromAny(fabricatorData['fabricatorReplyEnabled']) ?? false,
        'subscriptionPublicStatus':
            (fabricatorData['subscriptionPublicStatus'] ?? '')
                .toString()
                .trim(),
        'subscriptionPlanLabel': (fabricatorData['subscriptionPlanLabel'] ?? '')
            .toString()
            .trim(),
        'subscriptionContactAdminRequired':
            _boolFromAny(fabricatorData['subscriptionContactAdminRequired']) ??
            false,
        'lastMessage': trimmedText.isNotEmpty ? trimmedText : 'Photo',
        'lastMessageSenderId': homeownerId,
        'lastMessageSenderRole': 'homeowner',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.set(messageRef, <String, Object?>{
        'threadId': threadId,
        'senderId': homeownerId,
        'senderRole': 'homeowner',
        'text': trimmedText.isNotEmpty ? trimmedText : 'Photo',
        'messageType': normalizedType,
        if (normalizedImageBase64.isNotEmpty)
          'imageBase64': normalizedImageBase64,
        if (normalizedImageBase64.isNotEmpty) 'imageMime': 'image/jpeg',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }

  static bool? _boolFromAny(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') {
        return true;
      }
      if (normalized == 'false') {
        return false;
      }
    }
    return null;
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }
}

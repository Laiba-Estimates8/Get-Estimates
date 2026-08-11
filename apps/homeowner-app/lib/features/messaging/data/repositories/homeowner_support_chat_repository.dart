import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

class HomeownerSupportChatDesignSuggestion {
  const HomeownerSupportChatDesignSuggestion({
    required this.designId,
    required this.title,
    required this.category,
    required this.subcategory,
    this.productId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.description = '',
    this.galleryImageUrls = const <String>[],
    this.listedPricePkr,
    this.materialRatePerSqft,
  });

  final String designId;
  final String title;
  final String category;
  final String subcategory;
  final String? productId;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final String description;
  final List<String> galleryImageUrls;
  final int? listedPricePkr;
  final double? materialRatePerSqft;

  factory HomeownerSupportChatDesignSuggestion.fromMap(
    Map<String, dynamic> map,
  ) {
    final gallery =
        (map['galleryImageUrls'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        const <String>[];
    return HomeownerSupportChatDesignSuggestion(
      designId: (map['designId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      subcategory: (map['subcategory'] ?? '').toString(),
      productId: (map['productId'] ?? '').toString().trim().isEmpty
          ? null
          : (map['productId'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString().trim().isEmpty
          ? null
          : (map['imageUrl'] ?? '').toString(),
      fallbackImageUrl:
          (map['fallbackImageUrl'] ?? '').toString().trim().isEmpty
          ? null
          : (map['fallbackImageUrl'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      galleryImageUrls: gallery,
      listedPricePkr: (map['listedPricePkr'] as num?)?.round(),
      materialRatePerSqft: (map['materialRatePerSqft'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'designId': designId,
      'title': title,
      'category': category,
      'subcategory': subcategory,
      if (productId != null) 'productId': productId,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (fallbackImageUrl != null) 'fallbackImageUrl': fallbackImageUrl,
      'description': description,
      'galleryImageUrls': galleryImageUrls,
      if (listedPricePkr != null) 'listedPricePkr': listedPricePkr,
      if (materialRatePerSqft != null)
        'materialRatePerSqft': materialRatePerSqft,
    };
  }
}

class HomeownerSupportChatMessage {
  const HomeownerSupportChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.messageType,
    required this.imageBase64,
    required this.audioBase64,
    required this.audioMimeType,
    this.designSuggestions = const <HomeownerSupportChatDesignSuggestion>[],
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
  final String messageType;
  final String imageBase64;
  final String audioBase64;
  final String audioMimeType;
  final List<HomeownerSupportChatDesignSuggestion> designSuggestions;

  factory HomeownerSupportChatMessage.fromFirestore(Map<String, dynamic> map) {
    final rawSuggestions = map['designSuggestions'];
    return HomeownerSupportChatMessage(
      id: (map['id'] ?? '').toString(),
      senderId: (map['senderId'] ?? '').toString(),
      text: (map['text'] ?? '').toString(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      messageType: (map['messageType'] ?? 'text').toString(),
      imageBase64: (map['imageBase64'] ?? '').toString(),
      audioBase64: (map['audioBase64'] ?? '').toString(),
      audioMimeType: (map['audioMimeType'] ?? '').toString(),
      designSuggestions: rawSuggestions is! List
          ? const <HomeownerSupportChatDesignSuggestion>[]
          : rawSuggestions
                .whereType<Map>()
                .map(
                  (item) => HomeownerSupportChatDesignSuggestion.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((item) => item.designId.trim().isNotEmpty)
                .toList(growable: false),
    );
  }
}

class HomeownerSupportChatRepository {
  HomeownerSupportChatRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<HomeownerSupportChatMessage>> watchMessages(String threadId) {
    return _firestore
        .collection('support_threads')
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => HomeownerSupportChatMessage.fromFirestore({
                  'id': doc.id,
                  ...doc.data(),
                }),
              )
              .toList(growable: false),
        );
  }

  Future<void> sendUserMessage({
    required String threadId,
    required String senderId,
    required String text,
    String messageType = 'text',
    String imageBase64 = '',
    String audioBase64 = '',
    String audioMimeType = '',
  }) async {
    final threadRef = _firestore.collection('support_threads').doc(threadId);
    final msgRef = threadRef.collection('messages').doc();
    final normalizedType = messageType.trim().isEmpty
        ? 'text'
        : messageType.trim();
    final normalizedImageBase64 = imageBase64.trim();
    final normalizedAudioBase64 = audioBase64.trim();
    final normalizedAudioMimeType = audioMimeType.trim();
    final batch = _firestore.batch();
    batch.set(msgRef, {
      'senderId': senderId,
      'text': text,
      'messageType': normalizedType,
      if (normalizedImageBase64.isNotEmpty)
        'imageBase64': normalizedImageBase64,
      if (normalizedImageBase64.isNotEmpty) 'imageMime': 'image/jpeg',
      if (normalizedAudioBase64.isNotEmpty) 'audioBase64': normalizedAudioBase64,
      if (normalizedAudioMimeType.isNotEmpty) 'audioMimeType': normalizedAudioMimeType,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'lastMessage': text.length > 200 ? '${text.substring(0, 200)}…' : text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    try {
      await batch.commit();
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_live_chat',
        operation: 'sendSupportMessage',
        uid: senderId,
        durationMs: 0,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'support_threads',
          'documentPath': 'support_threads/$threadId/messages',
          'messageLength': text.length,
        },
      );
      await reportAppError(
        screenName: 'HomeOwnerLiveChatPage',
        operation: 'sendSupportMessage',
        errorCategory: 'SupportChatSendError',
        message: 'Support chat message send failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        context: {
          'threadReady': threadId.isNotEmpty,
          'messageLength': text.length,
        },
      );
      rethrow;
    }
  }

  Future<void> persistAiReply({
    required String threadId,
    required HomeOwnerAiChatReply reply,
  }) async {
    final threadRef = _firestore.collection('support_threads').doc(threadId);
    final msgRef = threadRef.collection('messages').doc();
    final batch = _firestore.batch();
    batch.set(msgRef, {
      'senderId': 'support_ai',
      'text': reply.text,
      if (reply.designSuggestions.isNotEmpty)
        'designSuggestions': reply.designSuggestions
            .map(
              (item) => HomeownerSupportChatDesignSuggestion(
                designId: item.designId,
                title: item.title,
                category: item.category,
                subcategory: item.subcategory,
                productId: item.productId,
                imageUrl: item.imageUrl,
                fallbackImageUrl: item.fallbackImageUrl,
                description: item.description,
                galleryImageUrls: item.galleryImageUrls,
                listedPricePkr: item.listedPricePkr,
                materialRatePerSqft: item.materialRatePerSqft,
              ).toMap(),
            )
            .toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'lastMessage': reply.text.length > 200
          ? '${reply.text.substring(0, 200)}…'
          : reply.text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    try {
      await batch.commit();
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_live_chat',
        operation: 'persistAiReply',
        durationMs: 0,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'support_threads',
          'documentPath': 'support_threads/$threadId/messages',
          'threadReady': threadId.isNotEmpty,
          'suggestionCount': reply.designSuggestions.length,
        },
      );
      await reportAppError(
        screenName: 'HomeOwnerLiveChatPage',
        operation: 'persistAiReply',
        errorCategory: 'SupportChatAiReplyError',
        message: 'Support AI reply persistence failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.medium,
        context: {'threadReady': threadId.isNotEmpty},
      );
      rethrow;
    }
  }

  Future<void> persistFallbackAiReply({
    required String threadId,
    required String fallbackText,
  }) async {
    try {
      await _firestore
          .collection('support_threads')
          .doc(threadId)
          .collection('messages')
          .doc()
          .set({
            'senderId': 'support_ai',
            'text': fallbackText,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_live_chat',
        operation: 'persistFallbackAiReply',
        durationMs: 0,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'support_threads',
          'documentPath': 'support_threads/$threadId/messages',
          'threadReady': threadId.isNotEmpty,
          'messageLength': fallbackText.length,
        },
      );
      rethrow;
    }
  }
}

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/services/user_management_service.dart';

class MessagingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const int maxMediaBytes = 10 * 1024 * 1024; // 10MB
  static const int _roleChunkSize = 10;

  static const Set<String> _blockedPeerRoles = {'hr', 'superadmin', 'admin'};

  bool _viewerHasGlobalMessaging(String? viewerRole) =>
      hasFullOfficeSuiteAccess(viewerRole);

  CollectionReference<Map<String, dynamic>> get _employeeThreads =>
      _db.collection('chat_threads');
  CollectionReference<Map<String, dynamic>> get _hrThreads =>
      _db.collection('hr_threads');

  Map<String, Object?> _traceFields(
    String? traceId, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    return <String, Object?>{
      if (traceId != null && traceId.trim().isNotEmpty) 'traceId': traceId,
      ...fields,
    };
  }

  bool canMessageRole(String peerRole, {String? viewerRole}) {
    if (_viewerHasGlobalMessaging(viewerRole)) return true;
    return !_blockedPeerRoles.contains(canonicalRole(peerRole));
  }

  /// True when the viewer may start a chat with this user.
  bool canMessageUser(Map<String, dynamic>? userData, {String? viewerRole}) {
    if (userData == null) return false;
    if (_viewerHasGlobalMessaging(viewerRole)) return true;
    return !userRolesFromDoc(
      userData,
    ).any((r) => _blockedPeerRoles.contains(r));
  }

  bool canCreateReachHr(String role) {
    const staffOnly = {
      'mag',
      'magmanager',
      'salesmanager',
      'fse',
      'qc',
      'vettingofficer',
      'cx',
      'financeaccounts',
      'technologydevelopment',
    };
    return staffOnly.contains(canonicalRole(role));
  }

  List<List<String>> _officeRoleChunks() {
    final roles = kOfficeStaffRoles.toList(growable: false);
    final chunks = <List<String>>[];
    for (var i = 0; i < roles.length; i += _roleChunkSize) {
      chunks.add(roles.sublist(i, (i + _roleChunkSize).clamp(0, roles.length)));
    }
    return chunks;
  }

  /// Office staff matching [query] by name, email, or employee ID (partial).
  Future<List<Map<String, dynamic>>> searchEmployeesForMessaging({
    required String query,
    required String excludeUid,
    required String viewerRole,
    int limit = 25,
    String? traceId,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('messaging');

    OfficeSuiteLogger.firestore(
      'searchEmployeesForMessaging query=$q excludeUid=$excludeUid viewerRole=$viewerRole',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_query_start',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'messaging',
        'collection': 'users',
        'action': 'search_employees_for_messaging',
        'excludeUid': excludeUid,
        'viewerRole': viewerRole,
        'query': q,
      }),
    );
    try {
      final matches = <Map<String, dynamic>>[];
      final seenUserIds = <String>{};
      for (final chunk in _officeRoleChunks()) {
        OfficeSuiteLogger.firestore(
          'users query chunk start roles=$chunk query=$q excludeUid=$excludeUid',
          fields: _traceFields(activeTraceId),
        );
        final snap = await _db
            .collection('users')
            .where('role', whereIn: chunk)
            .get();
        OfficeSuiteLogger.firestore(
          'users query chunk result roles=$chunk docs=${snap.docs.length}',
          fields: _traceFields(activeTraceId),
        );

        for (final doc in snap.docs) {
          if (doc.id == excludeUid || !seenUserIds.add(doc.id)) continue;
          final data = doc.data();
          final row = <String, dynamic>{'uid': doc.id, ...data};
          if (!canMessageUser(row, viewerRole: viewerRole)) continue;
          if (!_employeeMatchesQuery(data, q)) continue;
          matches.add(row);
        }
      }

      matches.sort(
        (a, b) => _employeeDisplayName(
          a,
        ).toLowerCase().compareTo(_employeeDisplayName(b).toLowerCase()),
      );
      final trimmed = matches.length <= limit
          ? matches
          : matches.sublist(0, limit);
      OfficeSuiteLogger.messaging(
        'searchEmployeesForMessaging success query=$q results=${trimmed.length}',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.info(
        'firestore_query_success',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'users',
          'action': 'search_employees_for_messaging',
          'excludeUid': excludeUid,
          'viewerRole': viewerRole,
          'query': q,
          'resultCount': trimmed.length,
        }),
      );
      return trimmed;
    } catch (error, stackTrace) {
      OfficeSuiteLogger.messaging(
        'searchEmployeesForMessaging error query=$q excludeUid=$excludeUid error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_query_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'users',
          'action': 'search_employees_for_messaging',
          'excludeUid': excludeUid,
          'viewerRole': viewerRole,
          'query': q,
        }),
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  static bool _employeeMatchesQuery(Map<String, dynamic> data, String q) {
    bool hit(String? value) => value != null && value.toLowerCase().contains(q);
    return hit(data['name'] as String?) ||
        hit(data['fullName'] as String?) ||
        hit(data['email'] as String?) ||
        hit(data['employeeId'] as String?);
  }

  static String _employeeDisplayName(Map<String, dynamic> data) {
    final full = (data['fullName'] as String?)?.trim();
    if (full != null && full.isNotEmpty) return full;
    final name = (data['name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) return name;
    return (data['employeeId'] as String?)?.trim() ?? 'Employee';
  }

  Stream<List<ChatThreadModel>> streamEmployeeThreadsForUser(String uid) {
    OfficeSuiteLogger.messaging(
      'streamEmployeeThreadsForUser subscribe uid=$uid',
    );
    OfficeSuiteLogger.firestore(
      'chat_threads query start participants arrayContains uid=$uid',
    );
    return _employeeThreads
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map(ChatThreadModel.fromFirestore)
              .where((thread) => !thread.hiddenFor.contains(uid))
              .toList();
          list.sort((a, b) {
            final aStarred = a.starredBy.contains(uid);
            final bStarred = b.starredBy.contains(uid);
            if (aStarred != bStarred) {
              return bStarred ? 1 : -1;
            }
            return b.updatedAt.compareTo(a.updatedAt);
          });
          OfficeSuiteLogger.messaging(
            'streamEmployeeThreadsForUser uid=$uid docs=${snap.docs.length} visible=${list.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.messaging(
            'streamEmployeeThreadsForUser error uid=$uid error=$error',
          );
          OfficeSuiteLogger.firestore(
            'chat_threads query error uid=$uid stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatMessageModel>> streamEmployeeMessages(String threadId) {
    OfficeSuiteLogger.messaging(
      'streamEmployeeMessages subscribe threadId=$threadId',
    );
    OfficeSuiteLogger.firestore(
      'chat_threads/$threadId/messages query start orderBy=createdAt',
    );
    return _employeeThreads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatMessageModel.fromFirestore).toList();
          OfficeSuiteLogger.messaging(
            'streamEmployeeMessages threadId=$threadId docs=${snap.docs.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.messaging(
            'streamEmployeeMessages error threadId=$threadId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'chat_threads/$threadId/messages stream error stack=$stackTrace',
          );
        });
  }

  Future<String> getOrCreateEmployeeThread({
    required String currentUserId,
    required String currentUserRole,
    required String peerUserId,
    required String peerRole,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('messaging');
    OfficeSuiteLogger.messaging(
      'getOrCreateEmployeeThread currentUserId=$currentUserId peerUserId=$peerUserId '
      'currentUserRole=$currentUserRole peerRole=$peerRole',
      fields: _traceFields(activeTraceId),
    );
    if (!canMessageRole(peerRole, viewerRole: currentUserRole)) {
      throw 'Messaging to this role is not allowed.';
    }
    final myRole = canonicalRole(currentUserRole);
    final theirRole = canonicalRole(peerRole);
    final key = _employeeThreadKey(currentUserId, peerUserId);

    // Legacy threads used auto IDs; query must include participants so rules align.
    final legacy = await _employeeThreads
        .where('participants', arrayContains: currentUserId)
        .where('threadKey', isEqualTo: key)
        .limit(1)
        .get();
    OfficeSuiteLogger.firestore(
      'chat_threads legacy lookup threadKey=$key currentUserId=$currentUserId docs=${legacy.docs.length}',
      fields: _traceFields(activeTraceId),
    );
    if (legacy.docs.isNotEmpty) {
      final threadId = legacy.docs.first.id;
      await _unhideEmployeeThreadForUser(
        threadId: threadId,
        userId: currentUserId,
      );
      return threadId;
    }

    final docRef = _employeeThreads.doc(key);
    final now = FieldValue.serverTimestamp();
    OfficeSuiteLogger.info(
      'firestore_write_start',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'messaging',
        'collection': 'chat_threads',
        'docId': key,
        'action': 'create_employee_thread',
        'uid': currentUserId,
        'peerUserId': peerUserId,
      }),
    );
    await docRef.set({
      'threadType': 'employee',
      'threadKey': key,
      'participants': [currentUserId, peerUserId],
      'participantRoles': {currentUserId: myRole, peerUserId: theirRole},
      'lastMessage': '',
      'unreadCounts': {currentUserId: 0, peerUserId: 0},
      'createdAt': now,
      'updatedAt': now,
    });
    OfficeSuiteLogger.firestore(
      'chat_threads/$key created participants=[$currentUserId,$peerUserId]',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_write_success',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'messaging',
        'collection': 'chat_threads',
        'docId': key,
        'action': 'create_employee_thread',
        'uid': currentUserId,
        'peerUserId': peerUserId,
      }),
    );
    await _unhideEmployeeThreadForUser(
      threadId: docRef.id,
      userId: currentUserId,
    );
    return docRef.id;
  }

  Future<void> sendEmployeeText({
    required String threadId,
    required String senderId,
    required String senderRole,
    required String text,
    String? traceId,
  }) async {
    final message = text.trim();
    if (message.isEmpty) return;
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('messaging');
    OfficeSuiteLogger.messaging(
      'sendEmployeeText threadId=$threadId senderId=$senderId senderRole=$senderRole length=${message.length}',
      fields: _traceFields(activeTraceId),
    );
    final threadRef = _employeeThreads.doc(threadId);
    try {
      OfficeSuiteLogger.info(
        'firestore_write_start',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_text',
          'uid': senderId,
        }),
      );
      await threadRef.collection('messages').add({
        'senderId': senderId,
        'senderRole': canonicalRole(senderRole),
        'messageType': 'text',
        'text': message,
        'seenBy': [senderId],
        'seenAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      OfficeSuiteLogger.messaging(
        'sendEmployeeText message write success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      await _bumpEmployeeUnread(
        threadId: threadId,
        senderId: senderId,
        lastMessage: message,
      );
      OfficeSuiteLogger.messaging(
        'sendEmployeeText unread update success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.info(
        'firestore_write_success',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_text',
          'uid': senderId,
        }),
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.messaging(
        'sendEmployeeText error threadId=$threadId senderId=$senderId error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_write_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_text',
          'uid': senderId,
        }),
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> sendEmployeeMedia({
    required String threadId,
    required String senderId,
    required String senderRole,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? traceId,
  }) async {
    if (bytes.length > maxMediaBytes) {
      throw 'File exceeds 10MB limit.';
    }
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('messaging');
    final folder = mimeType.startsWith('video/') ? 'videos' : 'images';
    final path =
        'chat_media/employee/$threadId/$folder/${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: mimeType));
    final url = await ref.getDownloadURL();

    OfficeSuiteLogger.messaging(
      'sendEmployeeMedia threadId=$threadId senderId=$senderId senderRole=$senderRole '
      'fileName=$fileName mimeType=$mimeType bytes=${bytes.length}',
      fields: _traceFields(activeTraceId),
    );
    final threadRef = _employeeThreads.doc(threadId);
    try {
      OfficeSuiteLogger.info(
        'firestore_write_start',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_media',
          'uid': senderId,
          'mimeType': mimeType,
        }),
      );
      await threadRef.collection('messages').add({
        'senderId': senderId,
        'senderRole': canonicalRole(senderRole),
        'messageType': mimeType.startsWith('video/') ? 'video' : 'image',
        'mediaUrl': url,
        'mediaMime': mimeType,
        'seenBy': [senderId],
        'seenAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      OfficeSuiteLogger.messaging(
        'sendEmployeeMedia message write success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      await _bumpEmployeeUnread(
        threadId: threadId,
        senderId: senderId,
        lastMessage: mimeType.startsWith('video/') ? '[Video]' : '[Image]',
      );
      OfficeSuiteLogger.messaging(
        'sendEmployeeMedia unread update success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.info(
        'firestore_write_success',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_media',
          'uid': senderId,
          'mimeType': mimeType,
        }),
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.messaging(
        'sendEmployeeMedia error threadId=$threadId senderId=$senderId error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_write_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'messaging',
          'collection': 'chat_threads/messages',
          'docId': threadId,
          'action': 'send_employee_media',
          'uid': senderId,
          'mimeType': mimeType,
        }),
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> toggleEmployeeThreadStar({
    required String threadId,
    required String userId,
    required bool starred,
  }) async {
    await _employeeThreads.doc(threadId).update({
      'starredBy': starred
          ? FieldValue.arrayUnion([userId])
          : FieldValue.arrayRemove([userId]),
    });
  }

  Future<void> hideEmployeeThreadForUser({
    required String threadId,
    required String userId,
  }) async {
    await _employeeThreads.doc(threadId).update({
      'hiddenFor': FieldValue.arrayUnion([userId]),
    });
  }

  Stream<List<ChatThreadModel>> streamHrThreadsForRequester(
    String requesterId,
  ) {
    OfficeSuiteLogger.hr(
      'streamHrThreadsForRequester subscribe requesterId=$requesterId',
    );
    OfficeSuiteLogger.firestore(
      'hr_threads query start requesterId=$requesterId',
    );
    return _hrThreads
        .where('requesterId', isEqualTo: requesterId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          OfficeSuiteLogger.hr(
            'streamHrThreadsForRequester requesterId=$requesterId docs=${snap.docs.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'streamHrThreadsForRequester error requesterId=$requesterId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'hr_threads requester stream error stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamHrInboxForHr(String hrId) {
    return streamOpenHrInboxForHr(hrId);
  }

  Stream<List<ChatThreadModel>> streamOpenHrInboxForHr(String hrId) {
    OfficeSuiteLogger.hr('streamOpenHrInboxForHr subscribe hrId=$hrId');
    OfficeSuiteLogger.firestore(
      'hr_threads open query start hrId=$hrId status=open',
    );
    return _hrThreads
        .where('status', isEqualTo: 'open')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          OfficeSuiteLogger.hr(
            'streamOpenHrInboxForHr hrId=$hrId docs=${snap.docs.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'streamOpenHrInboxForHr error hrId=$hrId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'hr_threads open stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamAssignedHrThreadsForHr(String hrId) {
    OfficeSuiteLogger.hr('streamAssignedHrThreadsForHr subscribe hrId=$hrId');
    OfficeSuiteLogger.firestore(
      'hr_threads assigned query start hrId=$hrId assignedHrId==$hrId',
    );
    return _hrThreads
        .where('assignedHrId', isEqualTo: hrId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map(ChatThreadModel.fromFirestore)
              .where((thread) => thread.status != HrThreadStatus.closed)
              .toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          OfficeSuiteLogger.hr(
            'streamAssignedHrThreadsForHr hrId=$hrId docs=${snap.docs.length} visible=${list.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'streamAssignedHrThreadsForHr error hrId=$hrId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'hr_threads assigned stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamClosedHrThreadsForHr(String hrId) {
    OfficeSuiteLogger.hr('streamClosedHrThreadsForHr subscribe hrId=$hrId');
    OfficeSuiteLogger.firestore(
      'hr_threads closed query start hrId=$hrId status=closed',
    );
    return _hrThreads
        .where('status', isEqualTo: 'closed')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          OfficeSuiteLogger.hr(
            'streamClosedHrThreadsForHr hrId=$hrId docs=${snap.docs.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'streamClosedHrThreadsForHr error hrId=$hrId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'hr_threads closed stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatMessageModel>> streamHrMessages(String threadId) {
    OfficeSuiteLogger.hr('streamHrMessages subscribe threadId=$threadId');
    OfficeSuiteLogger.firestore(
      'hr_threads/$threadId/messages query start orderBy=createdAt',
    );
    return _hrThreads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatMessageModel.fromFirestore).toList();
          OfficeSuiteLogger.hr(
            'streamHrMessages threadId=$threadId docs=${snap.docs.length}',
          );
          return list;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'streamHrMessages error threadId=$threadId error=$error',
          );
          OfficeSuiteLogger.firestore(
            'hr_threads/$threadId/messages stream error stack=$stackTrace',
          );
        });
  }

  Future<String> createHrThread({
    required String requesterId,
    required String requesterRole,
    required String requesterName,
    required String firstMessage,
    String? traceId,
  }) async {
    final msg = firstMessage.trim();
    if (msg.isEmpty) throw 'Message is required.';
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.hr(
      'createHrThread requesterId=$requesterId requesterRole=$requesterRole requesterName=$requesterName',
      fields: _traceFields(activeTraceId),
    );
    final now = FieldValue.serverTimestamp();
    OfficeSuiteLogger.info(
      'firestore_write_start',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'hr',
        'collection': 'hr_threads',
        'action': 'create_hr_thread',
        'uid': requesterId,
      }),
    );
    final thread = await _hrThreads.add({
      'threadType': 'hr',
      'requesterId': requesterId,
      'requesterRole': canonicalRole(requesterRole),
      'requesterName': requesterName,
      'status': 'open',
      'assignedHrId': null,
      'assignedHrName': null,
      'lastMessage': msg,
      'unreadRequester': 0,
      'unreadHr': 1,
      'createdAt': now,
      'updatedAt': now,
      'closedAt': null,
      'closedBy': null,
    });
    await thread.collection('messages').add({
      'senderId': requesterId,
      'senderRole': canonicalRole(requesterRole),
      'messageType': 'text',
      'text': msg,
      'seenBy': [requesterId],
      'seenAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    OfficeSuiteLogger.firestore(
      'hr_threads/${thread.id} created',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_write_success',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'hr',
        'collection': 'hr_threads',
        'docId': thread.id,
        'action': 'create_hr_thread',
        'uid': requesterId,
      }),
    );
    try {
      OfficeSuiteLogger.firestore(
        'hr_threads/${thread.id} post-create requester get start',
        fields: _traceFields(activeTraceId),
      );
      final threadSnap = await thread.get(
        const GetOptions(source: Source.server),
      );
      OfficeSuiteLogger.firestore(
        'hr_threads/${thread.id} post-create requester get exists=${threadSnap.exists}',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.firestore(
        'hr_threads/${thread.id}/messages post-create requester query start limit=5',
        fields: _traceFields(activeTraceId),
      );
      final msgSnap = await thread
          .collection('messages')
          .orderBy('createdAt')
          .limit(5)
          .get(const GetOptions(source: Source.server));
      OfficeSuiteLogger.firestore(
        'hr_threads/${thread.id}/messages post-create requester query docs=${msgSnap.docs.length}',
        fields: _traceFields(activeTraceId),
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'createHrThread post-create verification error threadId=${thread.id} requesterId=$requesterId error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_query_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'hr',
          'collection': 'hr_threads',
          'docId': thread.id,
          'action': 'verify_created_hr_thread',
          'uid': requesterId,
        }),
        error: error,
        stackTrace: stackTrace,
      );
    }
    return thread.id;
  }

  Future<void> claimHrThread({
    required String threadId,
    required String hrId,
    required String hrName,
    String? traceId,
  }) async {
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.hr(
      'claimHrThread threadId=$threadId hrId=$hrId hrName=$hrName',
      fields: _traceFields(activeTraceId),
    );
    final ref = _hrThreads.doc(threadId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw 'Thread not found.';
      if ((data['status'] ?? '').toString() == 'closed') {
        throw 'Thread is already closed.';
      }
      final assigned = data['assignedHrId']?.toString();
      if (assigned != null && assigned.isNotEmpty && assigned != hrId) {
        throw 'This request is already claimed by another HR.';
      }
      tx.update(ref, {
        'assignedHrId': hrId,
        'assignedHrName': hrName,
        'status': 'claimed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> closeHrThread({
    required String threadId,
    required String hrId,
    String? traceId,
  }) async {
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.hr(
      'closeHrThread threadId=$threadId hrId=$hrId',
      fields: _traceFields(activeTraceId),
    );
    final ref = _hrThreads.doc(threadId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw 'Thread not found.';
      final assigned = data['assignedHrId']?.toString();
      if (assigned != hrId) {
        throw 'Only assigned HR can close this thread.';
      }
      tx.update(ref, {
        'status': 'closed',
        'closedAt': FieldValue.serverTimestamp(),
        'closedBy': hrId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> sendHrText({
    required String threadId,
    required String senderId,
    required String senderRole,
    required String text,
    String? traceId,
  }) async {
    final message = text.trim();
    if (message.isEmpty) return;
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.hr(
      'sendHrText threadId=$threadId senderId=$senderId senderRole=$senderRole length=${message.length}',
      fields: _traceFields(activeTraceId),
    );
    final ref = _hrThreads.doc(threadId);
    try {
      final snap = await ref.get();
      final status = (snap.data()?['status'] ?? '').toString();
      OfficeSuiteLogger.hr(
        'sendHrText thread status threadId=$threadId status=$status exists=${snap.exists}',
        fields: _traceFields(activeTraceId),
      );
      if (status == 'closed') throw 'Thread is closed.';
      await ref.collection('messages').add({
        'senderId': senderId,
        'senderRole': canonicalRole(senderRole),
        'messageType': 'text',
        'text': message,
        'seenBy': [senderId],
        'seenAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      OfficeSuiteLogger.hr(
        'sendHrText message write success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      var metadataSyncFailed = false;
      try {
        await _bumpHrUnread(
          threadId: threadId,
          senderRole: canonicalRole(senderRole),
          lastMessage: message,
        );
        OfficeSuiteLogger.hr(
          'sendHrText unread update success threadId=$threadId senderId=$senderId',
          fields: _traceFields(activeTraceId),
        );
      } catch (error) {
        metadataSyncFailed = true;
        OfficeSuiteLogger.hr(
          'sendHrText metadata sync warning threadId=$threadId senderId=$senderId error=$error',
          fields: _traceFields(activeTraceId),
        );
      }
      try {
        await _verifyHrThreadReadable(
          threadId: threadId,
          contextLabel: 'sendHrText',
        );
      } catch (error) {
        metadataSyncFailed = true;
        OfficeSuiteLogger.hr(
          'sendHrText readback warning threadId=$threadId senderId=$senderId error=$error',
          fields: _traceFields(activeTraceId),
        );
      }
      if (metadataSyncFailed) {
        OfficeSuiteLogger.hr(
          'sendHrText completed with warning threadId=$threadId senderId=$senderId messageSaved=true',
          fields: _traceFields(activeTraceId),
        );
      }
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'sendHrText error threadId=$threadId senderId=$senderId error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_write_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'hr',
          'collection': 'hr_threads/messages',
          'docId': threadId,
          'action': 'send_hr_text',
          'uid': senderId,
        }),
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> sendHrMedia({
    required String threadId,
    required String senderId,
    required String senderRole,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? traceId,
  }) async {
    if (bytes.length > maxMediaBytes) {
      throw 'File exceeds 10MB limit.';
    }
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.hr(
      'sendHrMedia threadId=$threadId senderId=$senderId senderRole=$senderRole '
      'fileName=$fileName mimeType=$mimeType bytes=${bytes.length}',
      fields: _traceFields(activeTraceId),
    );
    final ref = _hrThreads.doc(threadId);
    try {
      final snap = await ref.get();
      final status = (snap.data()?['status'] ?? '').toString();
      OfficeSuiteLogger.hr(
        'sendHrMedia thread status threadId=$threadId status=$status exists=${snap.exists}',
        fields: _traceFields(activeTraceId),
      );
      if (status == 'closed') throw 'Thread is closed.';

      final folder = mimeType.startsWith('video/') ? 'videos' : 'images';
      final path =
          'chat_media/hr/$threadId/$folder/${DateTime.now().millisecondsSinceEpoch}_$fileName';
      final storageRef = _storage.ref(path);
      await storageRef.putData(bytes, SettableMetadata(contentType: mimeType));
      final url = await storageRef.getDownloadURL();

      await ref.collection('messages').add({
        'senderId': senderId,
        'senderRole': canonicalRole(senderRole),
        'messageType': mimeType.startsWith('video/') ? 'video' : 'image',
        'mediaUrl': url,
        'mediaMime': mimeType,
        'seenBy': [senderId],
        'seenAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      OfficeSuiteLogger.hr(
        'sendHrMedia message write success threadId=$threadId senderId=$senderId',
        fields: _traceFields(activeTraceId),
      );
      var metadataSyncFailed = false;
      try {
        await _bumpHrUnread(
          threadId: threadId,
          senderRole: canonicalRole(senderRole),
          lastMessage: mimeType.startsWith('video/') ? '[Video]' : '[Image]',
        );
        OfficeSuiteLogger.hr(
          'sendHrMedia unread update success threadId=$threadId senderId=$senderId',
          fields: _traceFields(activeTraceId),
        );
      } catch (error) {
        metadataSyncFailed = true;
        OfficeSuiteLogger.hr(
          'sendHrMedia metadata sync warning threadId=$threadId senderId=$senderId error=$error',
          fields: _traceFields(activeTraceId),
        );
      }
      try {
        await _verifyHrThreadReadable(
          threadId: threadId,
          contextLabel: 'sendHrMedia',
        );
      } catch (error) {
        metadataSyncFailed = true;
        OfficeSuiteLogger.hr(
          'sendHrMedia readback warning threadId=$threadId senderId=$senderId error=$error',
          fields: _traceFields(activeTraceId),
        );
      }
      if (metadataSyncFailed) {
        OfficeSuiteLogger.hr(
          'sendHrMedia completed with warning threadId=$threadId senderId=$senderId messageSaved=true',
          fields: _traceFields(activeTraceId),
        );
      }
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'sendHrMedia error threadId=$threadId senderId=$senderId error=$error',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.error(
        'firestore_write_error',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'hr',
          'collection': 'hr_threads/messages',
          'docId': threadId,
          'action': 'send_hr_media',
          'uid': senderId,
          'mimeType': mimeType,
        }),
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> markEmployeeThreadRead({
    required String threadId,
    required String userId,
  }) async {
    final threadRef = _employeeThreads.doc(threadId);
    final snap = await threadRef.collection('messages').get();
    for (final doc in snap.docs) {
      final data = doc.data();
      if ((data['senderId'] ?? '').toString() == userId) continue;
      await doc.reference.update({
        'seenBy': FieldValue.arrayUnion([userId]),
        'seenAt': FieldValue.serverTimestamp(),
      });
    }
    await threadRef.update({
      'unreadCounts.$userId': 0,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markHrThreadRead({
    required String threadId,
    required bool isHr,
    required String userId,
  }) async {
    final ref = _hrThreads.doc(threadId);
    final snap = await ref.collection('messages').get();
    for (final doc in snap.docs) {
      final data = doc.data();
      if ((data['senderId'] ?? '').toString() == userId) continue;
      await doc.reference.update({
        'seenBy': FieldValue.arrayUnion([userId]),
        'seenAt': FieldValue.serverTimestamp(),
      });
    }
    await ref.update({
      isHr ? 'unreadHr' : 'unreadRequester': 0,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  String _employeeThreadKey(String a, String b) {
    final ordered = [a, b]..sort();
    return '${ordered.first}_${ordered.last}';
  }

  Future<void> _bumpEmployeeUnread({
    required String threadId,
    required String senderId,
    required String lastMessage,
  }) async {
    final ref = _employeeThreads.doc(threadId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) return;
      final participants = ((data['participants'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList();
      final unread = Map<String, dynamic>.from(
        data['unreadCounts'] as Map<String, dynamic>? ?? {},
      );

      for (final uid in participants) {
        if (uid == senderId) {
          unread[uid] = 0;
        } else {
          final current = (unread[uid] as num?)?.toInt() ?? 0;
          unread[uid] = current + 1;
        }
      }
      tx.update(ref, {
        'lastMessage': lastMessage,
        'unreadCounts': unread,
        'hiddenFor': <String>[],
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> _unhideEmployeeThreadForUser({
    required String threadId,
    required String userId,
  }) async {
    await _employeeThreads.doc(threadId).update({
      'hiddenFor': FieldValue.arrayRemove([userId]),
    });
  }

  Future<void> _bumpHrUnread({
    required String threadId,
    required String senderRole,
    required String lastMessage,
  }) async {
    final ref = _hrThreads.doc(threadId);
    final isHrSender = canonicalRole(senderRole) == 'hr';
    try {
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId unread update start senderRole=$senderRole mode=${isHrSender ? 'hr_to_requester' : 'requester_to_hr'}',
      );
      await ref.update({
        'lastMessage': lastMessage,
        'unreadRequester': isHrSender ? FieldValue.increment(1) : 0,
        'unreadHr': isHrSender ? 0 : FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      OfficeSuiteLogger.hr(
        '_bumpHrUnread success threadId=$threadId senderRole=$senderRole lastMessage=$lastMessage',
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        '_bumpHrUnread error threadId=$threadId senderRole=$senderRole error=$error',
      );
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId unread update stack=$stackTrace',
      );
      rethrow;
    }
  }

  Future<void> _verifyHrThreadReadable({
    required String threadId,
    required String contextLabel,
  }) async {
    final ref = _hrThreads.doc(threadId);
    try {
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId verify start context=$contextLabel',
      );
      final threadSnap = await ref.get(const GetOptions(source: Source.server));
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId verify thread exists=${threadSnap.exists} context=$contextLabel',
      );
      final messageSnap = await ref
          .collection('messages')
          .orderBy('createdAt')
          .limit(5)
          .get(const GetOptions(source: Source.server));
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId verify messages docs=${messageSnap.docs.length} context=$contextLabel',
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        '_verifyHrThreadReadable error threadId=$threadId context=$contextLabel error=$error',
      );
      OfficeSuiteLogger.firestore(
        'hr_threads/$threadId verify stack context=$contextLabel stack=$stackTrace',
      );
      rethrow;
    }
  }
}

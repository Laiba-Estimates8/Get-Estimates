import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:office_suite/core/debug/app_logger.dart';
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
      chunks.add(
        roles.sublist(
          i,
          (i + _roleChunkSize).clamp(0, roles.length),
        ),
      );
    }
    return chunks;
  }

  /// Office staff matching [query] by name, email, or employee ID (partial).
  Future<List<Map<String, dynamic>>> searchEmployeesForMessaging({
    required String query,
    required String excludeUid,
    required String viewerRole,
    int limit = 25,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    AppLogger.firestore(
      'searchEmployeesForMessaging query=$q excludeUid=$excludeUid viewerRole=$viewerRole',
    );
    AppLogger.firestore(
      'users query start path=users roleChunks=${_officeRoleChunks()}',
    );
    try {
      final matches = <Map<String, dynamic>>[];
      final seenUserIds = <String>{};
      for (final chunk in _officeRoleChunks()) {
        AppLogger.firestore(
          'users query chunk start roles=$chunk query=$q excludeUid=$excludeUid',
        );
        final snap = await _db
            .collection('users')
            .where('role', whereIn: chunk)
            .get();
        AppLogger.firestore(
          'users query chunk result roles=$chunk docs=${snap.docs.length}',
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
      final trimmed = matches.length <= limit ? matches : matches.sublist(0, limit);
      AppLogger.messaging(
        'searchEmployeesForMessaging success query=$q results=${trimmed.length}',
      );
      return trimmed;
    } catch (error, stackTrace) {
      AppLogger.messaging(
        'searchEmployeesForMessaging error query=$q excludeUid=$excludeUid error=$error',
      );
      AppLogger.firestore(
        'users query error for messaging search stack=$stackTrace',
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
    AppLogger.messaging('streamEmployeeThreadsForUser subscribe uid=$uid');
    AppLogger.firestore(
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
          AppLogger.messaging(
            'streamEmployeeThreadsForUser uid=$uid docs=${snap.docs.length} visible=${list.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.messaging(
            'streamEmployeeThreadsForUser error uid=$uid error=$error',
          );
          AppLogger.firestore(
            'chat_threads query error uid=$uid stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatMessageModel>> streamEmployeeMessages(String threadId) {
    AppLogger.messaging(
      'streamEmployeeMessages subscribe threadId=$threadId',
    );
    AppLogger.firestore(
      'chat_threads/$threadId/messages query start orderBy=createdAt',
    );
    return _employeeThreads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatMessageModel.fromFirestore).toList();
          AppLogger.messaging(
            'streamEmployeeMessages threadId=$threadId docs=${snap.docs.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.messaging(
            'streamEmployeeMessages error threadId=$threadId error=$error',
          );
          AppLogger.firestore(
            'chat_threads/$threadId/messages stream error stack=$stackTrace',
          );
        });
  }

  Future<String> getOrCreateEmployeeThread({
    required String currentUserId,
    required String currentUserRole,
    required String peerUserId,
    required String peerRole,
  }) async {
    AppLogger.messaging(
      'getOrCreateEmployeeThread currentUserId=$currentUserId peerUserId=$peerUserId '
      'currentUserRole=$currentUserRole peerRole=$peerRole',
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
    AppLogger.firestore(
      'chat_threads legacy lookup threadKey=$key currentUserId=$currentUserId docs=${legacy.docs.length}',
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
    AppLogger.firestore(
      'chat_threads/$key created participants=[$currentUserId,$peerUserId]',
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
  }) async {
    final message = text.trim();
    if (message.isEmpty) return;
    AppLogger.messaging(
      'sendEmployeeText threadId=$threadId senderId=$senderId senderRole=$senderRole length=${message.length}',
    );
    final threadRef = _employeeThreads.doc(threadId);
    try {
      await threadRef.collection('messages').add({
        'senderId': senderId,
        'senderRole': canonicalRole(senderRole),
        'messageType': 'text',
        'text': message,
        'seenBy': [senderId],
        'seenAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      AppLogger.messaging(
        'sendEmployeeText message write success threadId=$threadId senderId=$senderId',
      );
      await _bumpEmployeeUnread(
        threadId: threadId,
        senderId: senderId,
        lastMessage: message,
      );
      AppLogger.messaging(
        'sendEmployeeText unread update success threadId=$threadId senderId=$senderId',
      );
    } catch (error, stackTrace) {
      AppLogger.messaging(
        'sendEmployeeText error threadId=$threadId senderId=$senderId error=$error',
      );
      AppLogger.firestore(
        'chat_threads/$threadId sendEmployeeText stack=$stackTrace',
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
  }) async {
    if (bytes.length > maxMediaBytes) {
      throw 'File exceeds 10MB limit.';
    }
    final folder = mimeType.startsWith('video/') ? 'videos' : 'images';
    final path =
        'chat_media/employee/$threadId/$folder/${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: mimeType));
    final url = await ref.getDownloadURL();

    AppLogger.messaging(
      'sendEmployeeMedia threadId=$threadId senderId=$senderId senderRole=$senderRole '
      'fileName=$fileName mimeType=$mimeType bytes=${bytes.length}',
    );
    final threadRef = _employeeThreads.doc(threadId);
    try {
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
      AppLogger.messaging(
        'sendEmployeeMedia message write success threadId=$threadId senderId=$senderId',
      );
      await _bumpEmployeeUnread(
        threadId: threadId,
        senderId: senderId,
        lastMessage: mimeType.startsWith('video/') ? '[Video]' : '[Image]',
      );
      AppLogger.messaging(
        'sendEmployeeMedia unread update success threadId=$threadId senderId=$senderId',
      );
    } catch (error, stackTrace) {
      AppLogger.messaging(
        'sendEmployeeMedia error threadId=$threadId senderId=$senderId error=$error',
      );
      AppLogger.firestore(
        'chat_threads/$threadId sendEmployeeMedia stack=$stackTrace',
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
    AppLogger.hr('streamHrThreadsForRequester subscribe requesterId=$requesterId');
    AppLogger.firestore(
      'hr_threads query start requesterId=$requesterId',
    );
    return _hrThreads
        .where('requesterId', isEqualTo: requesterId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          AppLogger.hr(
            'streamHrThreadsForRequester requesterId=$requesterId docs=${snap.docs.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'streamHrThreadsForRequester error requesterId=$requesterId error=$error',
          );
          AppLogger.firestore(
            'hr_threads requester stream error stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamHrInboxForHr(String hrId) {
    return streamOpenHrInboxForHr(hrId);
  }

  Stream<List<ChatThreadModel>> streamOpenHrInboxForHr(String hrId) {
    AppLogger.hr('streamOpenHrInboxForHr subscribe hrId=$hrId');
    AppLogger.firestore(
      'hr_threads open query start hrId=$hrId status=open',
    );
    return _hrThreads
        .where('status', isEqualTo: 'open')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          AppLogger.hr(
            'streamOpenHrInboxForHr hrId=$hrId docs=${snap.docs.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'streamOpenHrInboxForHr error hrId=$hrId error=$error',
          );
          AppLogger.firestore(
            'hr_threads open stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamAssignedHrThreadsForHr(String hrId) {
    AppLogger.hr('streamAssignedHrThreadsForHr subscribe hrId=$hrId');
    AppLogger.firestore(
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
          AppLogger.hr(
            'streamAssignedHrThreadsForHr hrId=$hrId docs=${snap.docs.length} visible=${list.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'streamAssignedHrThreadsForHr error hrId=$hrId error=$error',
          );
          AppLogger.firestore(
            'hr_threads assigned stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatThreadModel>> streamClosedHrThreadsForHr(String hrId) {
    AppLogger.hr('streamClosedHrThreadsForHr subscribe hrId=$hrId');
    AppLogger.firestore(
      'hr_threads closed query start hrId=$hrId status=closed',
    );
    return _hrThreads
        .where('status', isEqualTo: 'closed')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatThreadModel.fromFirestore).toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          AppLogger.hr(
            'streamClosedHrThreadsForHr hrId=$hrId docs=${snap.docs.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'streamClosedHrThreadsForHr error hrId=$hrId error=$error',
          );
          AppLogger.firestore(
            'hr_threads closed stream error hrId=$hrId stack=$stackTrace',
          );
        });
  }

  Stream<List<ChatMessageModel>> streamHrMessages(String threadId) {
    AppLogger.hr('streamHrMessages subscribe threadId=$threadId');
    AppLogger.firestore(
      'hr_threads/$threadId/messages query start orderBy=createdAt',
    );
    return _hrThreads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(ChatMessageModel.fromFirestore).toList();
          AppLogger.hr(
            'streamHrMessages threadId=$threadId docs=${snap.docs.length}',
          );
          return list;
        }).handleError((error, stackTrace) {
          AppLogger.hr('streamHrMessages error threadId=$threadId error=$error');
          AppLogger.firestore(
            'hr_threads/$threadId/messages stream error stack=$stackTrace',
          );
        });
  }

  Future<String> createHrThread({
    required String requesterId,
    required String requesterRole,
    required String requesterName,
    required String firstMessage,
  }) async {
    final msg = firstMessage.trim();
    if (msg.isEmpty) throw 'Message is required.';
    AppLogger.hr(
      'createHrThread requesterId=$requesterId requesterRole=$requesterRole requesterName=$requesterName',
    );
    final now = FieldValue.serverTimestamp();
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
    AppLogger.firestore('hr_threads/${thread.id} created');
    try {
      AppLogger.firestore('hr_threads/${thread.id} post-create requester get start');
      final threadSnap = await thread.get(const GetOptions(source: Source.server));
      AppLogger.firestore(
        'hr_threads/${thread.id} post-create requester get exists=${threadSnap.exists}',
      );
      AppLogger.firestore(
        'hr_threads/${thread.id}/messages post-create requester query start limit=5',
      );
      final msgSnap = await thread
          .collection('messages')
          .orderBy('createdAt')
          .limit(5)
          .get(const GetOptions(source: Source.server));
      AppLogger.firestore(
        'hr_threads/${thread.id}/messages post-create requester query docs=${msgSnap.docs.length}',
      );
    } catch (error, stackTrace) {
      AppLogger.hr(
        'createHrThread post-create verification error threadId=${thread.id} requesterId=$requesterId error=$error',
      );
      AppLogger.firestore(
        'hr_threads/${thread.id} post-create verification stack=$stackTrace',
      );
    }
    return thread.id;
  }

  Future<void> claimHrThread({
    required String threadId,
    required String hrId,
    required String hrName,
  }) async {
    AppLogger.hr('claimHrThread threadId=$threadId hrId=$hrId hrName=$hrName');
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
  }) async {
    AppLogger.hr('closeHrThread threadId=$threadId hrId=$hrId');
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
  }) async {
    final message = text.trim();
    if (message.isEmpty) return;
    AppLogger.hr(
      'sendHrText threadId=$threadId senderId=$senderId senderRole=$senderRole length=${message.length}',
    );
    final ref = _hrThreads.doc(threadId);
    try {
      final snap = await ref.get();
      final status = (snap.data()?['status'] ?? '').toString();
      AppLogger.hr(
        'sendHrText thread status threadId=$threadId status=$status exists=${snap.exists}',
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
      AppLogger.hr(
        'sendHrText message write success threadId=$threadId senderId=$senderId',
      );
      var metadataSyncFailed = false;
      try {
        await _bumpHrUnread(
          threadId: threadId,
          senderRole: canonicalRole(senderRole),
          lastMessage: message,
        );
        AppLogger.hr(
          'sendHrText unread update success threadId=$threadId senderId=$senderId',
        );
      } catch (error) {
        metadataSyncFailed = true;
        AppLogger.hr(
          'sendHrText metadata sync warning threadId=$threadId senderId=$senderId error=$error',
        );
      }
      try {
        await _verifyHrThreadReadable(
          threadId: threadId,
          contextLabel: 'sendHrText',
        );
      } catch (error) {
        metadataSyncFailed = true;
        AppLogger.hr(
          'sendHrText readback warning threadId=$threadId senderId=$senderId error=$error',
        );
      }
      if (metadataSyncFailed) {
        AppLogger.hr(
          'sendHrText completed with warning threadId=$threadId senderId=$senderId messageSaved=true',
        );
      }
    } catch (error, stackTrace) {
      AppLogger.hr(
        'sendHrText error threadId=$threadId senderId=$senderId error=$error',
      );
      AppLogger.firestore(
        'hr_threads/$threadId sendHrText stack=$stackTrace',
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
  }) async {
    if (bytes.length > maxMediaBytes) {
      throw 'File exceeds 10MB limit.';
    }
    AppLogger.hr(
      'sendHrMedia threadId=$threadId senderId=$senderId senderRole=$senderRole '
      'fileName=$fileName mimeType=$mimeType bytes=${bytes.length}',
    );
    final ref = _hrThreads.doc(threadId);
    try {
      final snap = await ref.get();
      final status = (snap.data()?['status'] ?? '').toString();
      AppLogger.hr(
        'sendHrMedia thread status threadId=$threadId status=$status exists=${snap.exists}',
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
      AppLogger.hr(
        'sendHrMedia message write success threadId=$threadId senderId=$senderId',
      );
      var metadataSyncFailed = false;
      try {
        await _bumpHrUnread(
          threadId: threadId,
          senderRole: canonicalRole(senderRole),
          lastMessage: mimeType.startsWith('video/') ? '[Video]' : '[Image]',
        );
        AppLogger.hr(
          'sendHrMedia unread update success threadId=$threadId senderId=$senderId',
        );
      } catch (error) {
        metadataSyncFailed = true;
        AppLogger.hr(
          'sendHrMedia metadata sync warning threadId=$threadId senderId=$senderId error=$error',
        );
      }
      try {
        await _verifyHrThreadReadable(
          threadId: threadId,
          contextLabel: 'sendHrMedia',
        );
      } catch (error) {
        metadataSyncFailed = true;
        AppLogger.hr(
          'sendHrMedia readback warning threadId=$threadId senderId=$senderId error=$error',
        );
      }
      if (metadataSyncFailed) {
        AppLogger.hr(
          'sendHrMedia completed with warning threadId=$threadId senderId=$senderId messageSaved=true',
        );
      }
    } catch (error, stackTrace) {
      AppLogger.hr(
        'sendHrMedia error threadId=$threadId senderId=$senderId error=$error',
      );
      AppLogger.firestore(
        'hr_threads/$threadId sendHrMedia stack=$stackTrace',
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
      AppLogger.firestore(
        'hr_threads/$threadId unread update start senderRole=$senderRole mode=${isHrSender ? 'hr_to_requester' : 'requester_to_hr'}',
      );
      await ref.update({
        'lastMessage': lastMessage,
        'unreadRequester': isHrSender ? FieldValue.increment(1) : 0,
        'unreadHr': isHrSender ? 0 : FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppLogger.hr(
        '_bumpHrUnread success threadId=$threadId senderRole=$senderRole lastMessage=$lastMessage',
      );
    } catch (error, stackTrace) {
      AppLogger.hr(
        '_bumpHrUnread error threadId=$threadId senderRole=$senderRole error=$error',
      );
      AppLogger.firestore(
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
      AppLogger.firestore(
        'hr_threads/$threadId verify start context=$contextLabel',
      );
      final threadSnap = await ref.get(const GetOptions(source: Source.server));
      AppLogger.firestore(
        'hr_threads/$threadId verify thread exists=${threadSnap.exists} context=$contextLabel',
      );
      final messageSnap = await ref
          .collection('messages')
          .orderBy('createdAt')
          .limit(5)
          .get(const GetOptions(source: Source.server));
      AppLogger.firestore(
        'hr_threads/$threadId verify messages docs=${messageSnap.docs.length} context=$contextLabel',
      );
    } catch (error, stackTrace) {
      AppLogger.hr(
        '_verifyHrThreadReadable error threadId=$threadId context=$contextLabel error=$error',
      );
      AppLogger.firestore(
        'hr_threads/$threadId verify stack context=$contextLabel stack=$stackTrace',
      );
      rethrow;
    }
  }
}

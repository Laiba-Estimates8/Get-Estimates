import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/conversation.dart';

class FirestoreDesignerConversation implements ConversationRepository {
  FirestoreDesignerConversation({
    required String inquiryId,
    required this.senderRole,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _database = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance {
    if (inquiryId.isEmpty || !['architect', 'homeowner'].contains(senderRole)) {
      throw ArgumentError('Invalid conversation.');
    }
    ownerId = _auth.currentUser?.uid ?? '';
    _parent = _database.collection('architect_inquiries').doc(inquiryId);
  }

  static const pageSize = 50;
  final FirebaseFirestore _database;
  final FirebaseAuth _auth;
  final String senderRole;
  @override
  late final String ownerId;
  late final DocumentReference<Map<String, dynamic>> _parent;
  final _events = StreamController<ConversationState>.broadcast();
  final _rows = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messages;
  StreamSubscription<User?>? _session;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _receipts;
  DateTime? _peerReadAt;
  QueryDocumentSnapshot<Map<String, dynamic>>? _oldest;
  bool _disposed = false;
  bool _invalidSession = false;
  bool _loadingEarlier = false;
  bool _hasEarlier = true;
  bool _started = false;
  Future<void> _snapshots = Future<void>.value();
  static final _sending = <String, Future<void>>{};

  int _compareRows(
    DocumentSnapshot<Map<String, dynamic>> a,
    DocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final left = a.data()?['createdAt'];
    final right = b.data()?['createdAt'];
    if (left is! Timestamp || right is! Timestamp) return 0;
    final result = left.compareTo(right);
    return result == 0 ? a.id.compareTo(b.id) : result;
  }

  Query<Map<String, dynamic>> get _query =>
      _parent.collection('messages').orderBy('createdAt', descending: true);

  bool get _authorized =>
      !_disposed &&
      !_invalidSession &&
      ownerId.isNotEmpty &&
      _auth.currentUser?.uid == ownerId;

  void _requireSession() {
    if (!_authorized) throw StateError('Sign in again to continue.');
  }

  @override
  Stream<ConversationState> watch() {
    if (!_started) {
      _started = true;
      _receipts = _parent.snapshots().listen((snapshot) {
        if (!_authorized) return;
        final value =
            snapshot.data()?[senderRole == 'homeowner'
                ? 'architectLastReadAt'
                : 'homeownerLastReadAt'];
        _peerReadAt = value is Timestamp ? value.toDate() : null;
        _emit();
      }, onError: (Object _) {});
      _session = _auth.authStateChanges().listen((user) {
        if (user?.uid != ownerId) {
          _invalidSession = true;
          _rows.clear();
          _messages?.cancel();
          if (!_disposed) {
            _events.add(
              ConversationState(
                error: StateError('Sign in again to continue.'),
              ),
            );
          }
        }
      });
      _messages = _query
          .limit(pageSize)
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              _snapshots = _snapshots.then((_) => _accept(snapshot)).catchError(
                (Object error) {
                  _emit(error: error);
                },
              );
            },
            onError: (Object error) {
              if (_disposed) return;
              _rows.clear();
              _events.add(ConversationState(error: error));
            },
          );
    }
    return _events.stream;
  }

  Future<void> _accept(QuerySnapshot<Map<String, dynamic>> snapshot) async {
    if (!_authorized) return;
    // Reconnects can advance by more than one live window. Fetch the
    // intervening range in bounded pages before applying the new tail.
    if (!snapshot.metadata.isFromCache &&
        snapshot.docs.isNotEmpty &&
        _rows.isNotEmpty) {
      final previous =
          _rows.values
              .where((row) => row.data()['createdAt'] is Timestamp)
              .toList()
            ..sort((a, b) => _compareRows(b, a));
      final edge = snapshot.docs.last;
      final edgeAt = edge.data()['createdAt'];
      if (previous.isNotEmpty &&
          edgeAt is Timestamp &&
          _compareRows(edge, previous.first) > 0) {
        var cursor = edge;
        while (_authorized) {
          final gap = await _query
              .startAfterDocument(cursor)
              .endBeforeDocument(previous.first)
              .limit(pageSize)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 12));
          _requireSession();
          for (final row in gap.docs) {
            _rows[row.id] = row;
          }
          if (gap.docs.length < pageSize) break;
          cursor = gap.docs.last;
        }
      }
    }
    if (!_authorized) return;
    if (snapshot.docs.isEmpty && !snapshot.metadata.isFromCache) {
      _rows.clear();
      _oldest = null;
    }
    for (final change in snapshot.docChanges) {
      // A bounded query also reports eviction as removal. Retain those
      // rows as history; only remove a document still inside the window.
      if (change.type == DocumentChangeType.removed &&
          snapshot.docs.isNotEmpty) {
        final removedAt = change.doc.data()?['createdAt'];
        final edgeAt = snapshot.docs.last.data()['createdAt'];
        if (removedAt is Timestamp &&
            edgeAt is Timestamp &&
            _compareRows(change.doc, snapshot.docs.last) >= 0) {
          _rows.remove(change.doc.id);
        }
      }
    }
    for (final doc in snapshot.docs) {
      _rows[doc.id] = doc;
    }
    if (_oldest == null && snapshot.docs.isNotEmpty) {
      _oldest = snapshot.docs.last;
    }
    if (_rows.length <= pageSize && !snapshot.metadata.isFromCache) {
      _hasEarlier = snapshot.docs.length == pageSize;
    }
    _emit();
  }

  void _emit({Object? error}) {
    if (!_authorized) return;
    final messages =
        _rows.values.map((doc) {
          final data = doc.data();
          final timestamp = data['createdAt'];
          return ConversationMessage(
            id: doc.id,
            senderId: '${data['senderId'] ?? ''}',
            text: '${data['text'] ?? ''}',
            createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
            imageBase64: '${data['imageBase64'] ?? ''}',
            product: data['product'] is Map
                ? Map<String, dynamic>.unmodifiable(data['product'] as Map)
                : null,
            pending: doc.metadata.hasPendingWrites,
          );
        }).toList()..sort((a, b) {
          final time = (a.createdAt ?? DateTime(9999)).compareTo(
            b.createdAt ?? DateTime(9999),
          );
          return time == 0 ? a.id.compareTo(b.id) : time;
        });
    _events.add(
      ConversationState(
        messages: messages,
        hasEarlier: _hasEarlier,
        loadingEarlier: _loadingEarlier,
        error: error,
        peerReadAt: _peerReadAt,
      ),
    );
  }

  @override
  Future<void> loadEarlier() async {
    if (_loadingEarlier || !_hasEarlier || _oldest == null) return;
    _requireSession();
    _loadingEarlier = true;
    _emit();
    try {
      final page = await _query
          .startAfterDocument(_oldest!)
          .limit(pageSize)
          .get()
          .timeout(const Duration(seconds: 12));
      _requireSession();
      for (final doc in page.docs) {
        _rows[doc.id] = doc;
      }
      if (page.docs.isNotEmpty) _oldest = page.docs.last;
      // An incomplete offline cache must never hide remaining server history.
      _hasEarlier = page.metadata.isFromCache || page.docs.length == pageSize;
      _loadingEarlier = false;
      _emit();
    } catch (error) {
      _loadingEarlier = false;
      _emit(error: error);
    }
  }

  @override
  Future<void> send({required String text, String? imageBase64}) async {
    _requireSession();
    final signature = sha256
        .convert(
          utf8.encode(jsonEncode([ownerId, _parent.path, text, imageBase64])),
        )
        .toString();
    final key = 'designer_chat_operation:$signature';
    final pending = _sending[key];
    if (pending != null) return pending;
    final operation = _sendOperation(key, text, imageBase64);
    _sending[key] = operation;
    try {
      await operation;
    } finally {
      if (identical(_sending[key], operation)) _sending.remove(key);
    }
  }

  Future<void> _sendOperation(
    String key,
    String text,
    String? imageBase64,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    _requireSession();
    final id =
        preferences.getString(key) ?? _parent.collection('messages').doc().id;
    if (!await preferences.setString(key, id)) {
      throw StateError('Message retry could not be saved.');
    }
    _requireSession();
    final reference = _parent.collection('messages').doc(id);
    await _database
        .runTransaction((transaction) async {
          _requireSession();
          if ((await transaction.get(reference)).exists) return;
          final now = FieldValue.serverTimestamp();
          transaction.set(reference, {
            'senderId': ownerId,
            'senderRole': senderRole,
            'text': text,
            if (imageBase64 != null) 'messageType': 'image',
            'imageBase64': ?imageBase64,
            'createdAt': now,
          });
          final homeowner = senderRole == 'homeowner';
          transaction.update(_parent, {
            'status': homeowner ? 'awaiting_response' : 'responded',
            homeowner ? 'homeownerMessage' : 'architectMessage': text,
            'lastMessageSenderId': ownerId,
            'lastMessageSenderRole': senderRole,
            'homeownerUnread': !homeowner,
            'architectUnread': homeowner,
            'lastMessageAt': now,
            'updatedAt': now,
          });
        }, maxAttempts: 3)
        .timeout(const Duration(seconds: 12));
    await preferences.remove(key);
  }

  @override
  Future<bool> markRead(DateTime seenAt) async {
    _requireSession();
    final field = senderRole == 'homeowner'
        ? 'homeownerLastReadAt'
        : 'architectLastReadAt';
    return _database
        .runTransaction((transaction) async {
          _requireSession();
          final data = (await transaction.get(_parent)).data();
          _requireSession();
          final latest = data?['lastMessageAt'];
          if (latest is Timestamp && latest.toDate().isAfter(seenAt)) {
            return false;
          }
          final previous = data?[field];
          if (previous is Timestamp && !previous.toDate().isBefore(seenAt)) {
            return true;
          }
          transaction.update(_parent, {
            senderRole == 'homeowner' ? 'homeownerUnread' : 'architectUnread':
                false,
            field: Timestamp.fromDate(seenAt),
          });
          return true;
        }, maxAttempts: 3)
        .timeout(const Duration(seconds: 12));
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _messages?.cancel();
    await _session?.cancel();
    await _receipts?.cancel();
    _rows.clear();
    await _events.close();
  }
}

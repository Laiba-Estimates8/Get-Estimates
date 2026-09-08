import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/product_share.dart';

class FirestoreProductShareRepository implements ProductShareRepository {
  FirestoreProductShareRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  static final Map<String, Future<void>> _pending = {};
  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to share a product.');
    return uid;
  }

  @override
  Future<List<ProductShareChat>> loadChats() async {
    final uid = _uid;
    final results = await Future.wait([
      _db
          .collection('fabricator_public_threads')
          .where('homeownerId', isEqualTo: uid)
          .get(),
      _db
          .collection('architect_inquiries')
          .where('homeownerUid', isEqualTo: uid)
          .get(),
    ]).timeout(const Duration(seconds: 20));
    if (_auth.currentUser?.uid != uid) {
      throw StateError('Your account changed.');
    }
    final chats = <ProductShareChat>[];
    for (var i = 0; i < results.length; i++) {
      for (final doc in results[i].docs) {
        final d = doc.data();
        final designer = i == 1;
        final name = (d[designer ? 'architectName' : 'fabricatorName'] ?? '')
            .toString()
            .trim();
        chats.add(
          ProductShareChat(
            id: doc.id,
            designer: designer,
            avatarUrl:
                (d[designer ? 'architectAvatarUrl' : 'fabricatorAvatarUrl'] ??
                        '')
                    .toString()
                    .trim(),
            name: name.isEmpty ? (designer ? 'Designer' : 'Fabricator') : name,
            subtitle: (d[designer ? 'projectTitle' : 'companyName'] ?? '')
                .toString(),
          ),
        );
      }
    }
    chats.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return chats;
  }

  @override
  Future<void> send(ProductShareChat chat, SharedProduct product) {
    final uid = _uid;
    final key =
        'product_share_operation:${jsonEncode([uid, chat.designer, chat.id, product.id, product.designId])}';
    return _pending.putIfAbsent(
      key,
      () => _send(
        uid,
        key,
        chat,
        product,
      ).whenComplete(() => _pending.remove(key)),
    );
  }

  Future<void> _send(
    String uid,
    String key,
    ProductShareChat chat,
    SharedProduct product,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final parent = _db
        .collection(
          chat.designer ? 'architect_inquiries' : 'fabricator_public_threads',
        )
        .doc(chat.id);
    final message = parent
        .collection('messages')
        .doc(preferences.getString(key));
    await preferences.setString(key, message.id);
    // Retain the operation ID after an uncertain failure. Retrying cannot create
    // a second message, even after the picker or the app has been reopened.
    await _db.runTransaction(
      (transaction) async {
        if (_auth.currentUser?.uid != uid) {
          throw StateError('Your account changed.');
        }
        if ((await transaction.get(message)).exists) return;
        transaction.set(message, {
          'threadId': chat.id,
          'senderId': uid,
          'senderRole': 'homeowner',
          'text': product.text,
          'messageType': 'product',
          'product': product.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(parent, {
          'lastMessageSenderId': uid,
          'lastMessageSenderRole': 'homeowner',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          if (chat.designer) ...{
            'status': 'awaiting_response',
            'homeownerMessage': product.text,
            'homeownerUnread': false,
            'architectUnread': true,
          } else
            'lastMessage': product.text,
        });
      },
      timeout: const Duration(seconds: 12),
      maxAttempts: 3,
    );
    await preferences.remove(key);
  }
}

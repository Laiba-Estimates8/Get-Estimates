import 'dart:io';
import 'dart:math';

import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class HomeownerPurchaseOrderSubmission {
  const HomeownerPurchaseOrderSubmission({
    required this.orderId,
    required this.status,
  });

  final String orderId;
  final String status;
}

class HomeownerPurchaseOrderStatus {
  const HomeownerPurchaseOrderStatus({
    required this.orderId,
    required this.status,
    required this.title,
    required this.totalDuePkr,
    required this.architectureTermIndex,
    required this.submittedAt,
  });

  final String orderId;
  final String status;
  final String title;
  final int totalDuePkr;
  final int architectureTermIndex;
  final DateTime? submittedAt;

  factory HomeownerPurchaseOrderStatus.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawItems = data['items'];
    final titles = <String>[];
    if (rawItems is List) {
      for (final rawItem in rawItems) {
        if (rawItem is! Map) continue;
        final title = rawItem['title']?.toString().trim() ?? '';
        if (title.isNotEmpty) titles.add(title);
      }
    }
    final submittedAt = data['submittedAt'];
    return HomeownerPurchaseOrderStatus(
      orderId: id,
      status: data['status']?.toString().trim().toLowerCase() ?? 'submitted',
      title: titles.isEmpty ? 'Architecture purchase' : titles.join(', '),
      totalDuePkr: (data['totalDuePkr'] as num?)?.round() ?? 0,
      architectureTermIndex:
          (data['architectureTermIndex'] as num?)?.round() ?? 1,
      submittedAt: submittedAt is Timestamp ? submittedAt.toDate() : null,
    );
  }
}

class HomeownerPurchaseOrderService {
  const HomeownerPurchaseOrderService();

  Stream<List<HomeownerPurchaseOrderStatus>> watchMyOrders() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('homeowner_purchase_orders')
        .where('ownerUid', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map(
                (document) => HomeownerPurchaseOrderStatus.fromFirestore(
                  document.id,
                  document.data(),
                ),
              )
              .toList(growable: false);
          orders.sort((a, b) {
            final aTime = a.submittedAt?.millisecondsSinceEpoch ?? 0;
            final bTime = b.submittedAt?.millisecondsSinceEpoch ?? 0;
            return bTime.compareTo(aTime);
          });
          return orders;
        });
  }

  Future<HomeownerPurchaseOrderSubmission> submitBankTransferProof({
    required File proofFile,
    required List<CartItem> items,
    required ArchitecturePaymentTerm architectureTerm,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to submit payment proof.');
    }
    final architectureItems = items
        .where((item) => item.isArchitecture)
        .toList(growable: false);
    if (architectureItems.isEmpty || architectureItems.length != items.length) {
      throw StateError('Only Architecture designs can be purchased here.');
    }
    final operationId = _operationId();
    final extension = _safeExtension(proofFile.path);
    final storagePath =
        'homeowners/purchase_orders/payment_proofs/${user.uid}/'
        '$operationId/proof$extension';
    final storageRef = FirebaseStorage.instance.ref(storagePath);
    await storageRef.putFile(
      proofFile,
      SettableMetadata(
        contentType: _contentType(extension),
        customMetadata: <String, String>{
          'ownerUid': user.uid,
          'clientOperationId': operationId,
        },
      ),
    );
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'submitHomeownerPurchaseOrder',
      );
      final response = await callable.call<Map<String, dynamic>>(
        <String, dynamic>{
          'clientOperationId': operationId,
          'proofStoragePath': storagePath,
          'architectureTermIndex': architectureTerm.termIndex,
          'items': architectureItems
              .map(
                (item) => <String, dynamic>{
                  'productId': item.id,
                  'quantity': item.quantity,
                },
              )
              .toList(growable: false),
        },
      );
      final data = Map<String, dynamic>.from(response.data);
      final orderId = data['orderId']?.toString().trim() ?? '';
      if (orderId.isEmpty) {
        throw StateError('The order service returned an invalid response.');
      }
      return HomeownerPurchaseOrderSubmission(
        orderId: orderId,
        status: data['status']?.toString().trim() ?? 'submitted',
      );
    } catch (_) {
      try {
        await storageRef.delete();
      } catch (_) {
        // The scheduled account cleanup also removes abandoned owner uploads.
      }
      rethrow;
    }
  }

  String _operationId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    final buffer = StringBuffer('hop_');
    for (var index = 0; index < 28; index++) {
      buffer.write(alphabet[random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }

  String _safeExtension(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return '.png';
    if (lower.endsWith('.webp')) return '.webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return '.heic';
    return '.jpg';
  }

  String _contentType(String extension) => switch (extension) {
    '.png' => 'image/png',
    '.webp' => 'image/webp',
    '.heic' => 'image/heic',
    _ => 'image/jpeg',
  };
}

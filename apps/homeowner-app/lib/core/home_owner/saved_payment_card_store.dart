import 'dart:async';

import 'package:app/core/utils/app_debug_log.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Card details persisted on `users/{uid}.savedPaymentCard` after checkout.
class SavedPaymentCard {
  const SavedPaymentCard({
    required this.nameOnCard,
    required this.cardNumber,
    required this.expiry,
    required this.cvc,
  });

  final String nameOnCard;
  final String cardNumber;
  final String expiry;
  final String cvc;

  factory SavedPaymentCard.fromMap(Map<String, dynamic> data) {
    return SavedPaymentCard(
      nameOnCard: (data['nameOnCard'] ?? '').toString().trim(),
      cardNumber: (data['cardNumber'] ?? '').toString().trim(),
      expiry: (data['expiry'] ?? '').toString().trim(),
      cvc: (data['cvc'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toMap() => {
        'nameOnCard': nameOnCard,
        'cardNumber': cardNumber,
        'expiry': expiry,
        'cvc': cvc,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  bool get isValid =>
      nameOnCard.isNotEmpty &&
      cardNumber.replaceAll(RegExp(r'\D'), '').length >= 13 &&
      RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$').hasMatch(expiry) &&
      cvc.length >= 3;

  String get displayLabel {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 4) {
      return '•••• ${digits.substring(digits.length - 4)}';
    }
    return cardNumber;
  }
}

/// Loads and persists the homeowner's saved debit/credit card on Firestore.
class SavedPaymentCardStore {
  SavedPaymentCardStore._();

  static final SavedPaymentCardStore instance = SavedPaymentCardStore._();

  static const firestoreField = 'savedPaymentCard';

  final ValueNotifier<SavedPaymentCard?> savedCardListenable =
      ValueNotifier<SavedPaymentCard?>(null);

  SavedPaymentCard? get savedCard => savedCardListenable.value;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;
  bool _firebaseBound = false;
  bool _applyingRemote = false;

  void ensureFirebaseSyncStarted() {
    if (_firebaseBound) return;
    _firebaseBound = true;
    FirebaseAuth.instance.authStateChanges().listen(_onAuthUser);
    _onAuthUser(FirebaseAuth.instance.currentUser);
  }

  void _onAuthUser(User? user) {
    _userDocSub?.cancel();
    _userDocSub = null;
    if (user == null) {
      savedCardListenable.value = null;
      return;
    }
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    _userDocSub = ref.snapshots().listen(
      (snap) {
        final raw = snap.data()?[firestoreField];
        if (raw is! Map) {
          savedCardListenable.value = null;
          return;
        }
        _applyingRemote = true;
        try {
          final card = SavedPaymentCard.fromMap(Map<String, dynamic>.from(raw));
          savedCardListenable.value = card.isValid ? card : null;
        } finally {
          _applyingRemote = false;
        }
      },
      onError: (Object e) =>
          appDebugLog('SavedPaymentCardStore listen error: $e'),
    );
  }

  Future<void> save(SavedPaymentCard card) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    savedCardListenable.value = card;
    if (_applyingRemote) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      {firestoreField: card.toMap()},
      SetOptions(merge: true),
    );
  }

  Future<void> delete() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      savedCardListenable.value = null;
      return;
    }
    savedCardListenable.value = null;
    if (_applyingRemote) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      {firestoreField: FieldValue.delete()},
      SetOptions(merge: true),
    );
  }
}

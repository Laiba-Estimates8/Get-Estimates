import 'dart:async';
import 'dart:io';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FabricatorSubscriptionRemoteDataSource {
  FabricatorSubscriptionRemoteDataSource(
    this._auth,
    this._firestore,
    this._storage,
    this._functions,
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseFunctions _functions;

  String get currentUserId => _auth.currentUser?.uid.trim() ?? '';

  Future<void> ensureSubscriptionRecord() async {
    if (currentUserId.isEmpty) {
      throw StateError('Sign in again to continue.');
    }
    final callable = _functions.httpsCallable(
      'ensureFabricatorSubscriptionRecord',
    );
    await callable.call<Map<String, dynamic>>(<String, dynamic>{});
  }

  Stream<FabricatorSubscriptionViewData> watchViewData() {
    final uid = currentUserId;
    if (uid.isEmpty) {
      return const Stream<FabricatorSubscriptionViewData>.empty();
    }
    final traceId = FabricatorLogger.traceId('subscription-watch');

    final userRef = _firestore.collection('users').doc(uid);
    final subscriptionRef = _firestore
        .collection('fabricator_subscriptions')
        .doc(uid);
    final catalogRef = _firestore
        .collection('app_config')
        .doc('subscription_catalog');
    final paymentConfigRef = _firestore
        .collection('app_config')
        .doc('fabricator_subscription_payment_config');
    final paymentRequestsQuery = _firestore
        .collection('fabricator_subscription_payment_requests')
        .where('ownerUid', isEqualTo: uid);

    return Stream<FabricatorSubscriptionViewData>.multi((controller) {
      Map<String, dynamic>? userData;
      Map<String, dynamic>? subscriptionData;
      Map<String, dynamic> catalog = const <String, dynamic>{};
      Map<String, dynamic> paymentConfig = const <String, dynamic>{};
      List<Map<String, dynamic>> paymentRequests =
          const <Map<String, dynamic>>[];

      void emitCurrent() {
        if (controller.isClosed) return;
        final accountName = _firstNonEmpty([
          userData?['fullName'],
          userData?['name'],
          _auth.currentUser?.displayName,
        ]);
        final resolvedSubscription =
            subscriptionData ?? _subscriptionMirrorFromUser(userData);
        controller.add(
          FabricatorSubscriptionViewData(
            uid: uid,
            subscription: resolvedSubscription,
            catalog: catalog,
            paymentConfig: paymentConfig,
            paymentRequests: paymentRequests,
            accountName: accountName,
          ),
        );
      }

      final userSub = userRef.snapshots().listen(
        (snapshot) {
          userData = snapshot.data();
          emitCurrent();
        },
        onError: (Object error, StackTrace stackTrace) {
          FabricatorLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'subscription',
            'route': 'subscription',
            'collection': 'users',
            'documentPath': 'users/{uid}',
            'uid': uid,
            'traceId': traceId,
          }, error: error.toString());
          controller.addError(error, stackTrace);
        },
      );
      final subscriptionSub = subscriptionRef.snapshots().listen(
        (snapshot) {
          subscriptionData = snapshot.data();
          emitCurrent();
        },
        onError: (Object error, StackTrace stackTrace) {
          FabricatorLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'subscription',
            'route': 'subscription',
            'collection': 'fabricator_subscriptions',
            'documentPath': 'fabricator_subscriptions/{uid}',
            'uid': uid,
            'traceId': traceId,
          }, error: error.toString());
          controller.addError(error, stackTrace);
        },
      );
      final catalogSub = catalogRef.snapshots().listen(
        (snapshot) {
          catalog = snapshot.data() ?? const <String, dynamic>{};
          emitCurrent();
        },
        onError: (Object error, StackTrace stackTrace) {
          FabricatorLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'subscription',
            'route': 'subscription',
            'collection': 'app_config',
            'documentPath': 'app_config/subscription_catalog',
            'uid': uid,
            'traceId': traceId,
          }, error: error.toString());
          controller.addError(error, stackTrace);
        },
      );
      final paymentConfigSub = paymentConfigRef.snapshots().listen(
        (snapshot) {
          paymentConfig = snapshot.data() ?? const <String, dynamic>{};
          emitCurrent();
        },
        onError: (Object error, StackTrace stackTrace) {
          FabricatorLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'subscription',
            'route': 'subscription',
            'collection': 'app_config',
            'documentPath': 'app_config/fabricator_subscription_payment_config',
            'uid': uid,
            'traceId': traceId,
          }, error: error.toString());
          controller.addError(error, stackTrace);
        },
      );
      final requestsSub = paymentRequestsQuery.snapshots().listen(
        (snapshot) {
          final items = snapshot.docs
              .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
              .toList(growable: false);
          items.sort(
            (a, b) => _compareDatesDesc(a['updatedAt'], b['updatedAt']),
          );
          paymentRequests = items;
          emitCurrent();
        },
        onError: (Object error, StackTrace stackTrace) {
          FabricatorLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'subscription',
            'route': 'subscription',
            'collection': 'fabricator_subscription_payment_requests',
            'documentPath': 'fabricator_subscription_payment_requests/*',
            'uid': uid,
            'traceId': traceId,
          }, error: error.toString());
          paymentRequests = const <Map<String, dynamic>>[];
          emitCurrent();
        },
      );

      controller.onCancel = () async {
        await userSub.cancel();
        await subscriptionSub.cancel();
        await catalogSub.cancel();
        await paymentConfigSub.cancel();
        await requestsSub.cancel();
      };
    });
  }

  Future<void> submitPaymentProof({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  }) async {
    final uid = currentUserId;
    final traceId = FabricatorLogger.traceId('subscription-payment');
    final stopwatch = Stopwatch()..start();
    if (uid.isEmpty) {
      throw StateError('Sign in again to continue.');
    }
    final trimmedPayerName = payerName.trim();
    if (trimmedPayerName.isEmpty) {
      throw StateError('Payer name is required.');
    }
    if (localImagePath.trim().isEmpty) {
      throw StateError('Upload a payment screenshot first.');
    }
    final subscriptionSnap = await _firestore
        .collection('fabricator_subscriptions')
        .doc(uid)
        .get();
    final subscriptionData =
        subscriptionSnap.data() ?? const <String, dynamic>{};
    final cycleKey = _cycleKeyFor(subscriptionData);
    final requestId = '${uid}_$cycleKey';
    final extension = _normalizedImageExtension(localImagePath);
    final fileName = 'payment_proof$extension';
    final storagePath =
        'fabricators/subscriptions/payment_proofs/$uid/$requestId/$fileName';
    final ref = _storage.ref().child(storagePath);

    FabricatorLogger.info('repository_write_start', <String, Object?>{
      'operation': 'submitPaymentProof',
      'feature': 'subscription',
      'route': 'subscription_payment',
      'uid': uid,
      'traceId': traceId,
      'planId': planId,
      'requestId': requestId,
      'storagePath': storagePath,
    });

    try {
      await ref.putFile(
        File(localImagePath),
        SettableMetadata(
          contentType: _contentTypeForExtension(extension),
          customMetadata: <String, String>{
            'ownerUid': uid,
            'requestId': requestId,
            'planId': planId,
            'feature': 'fabricator_subscription_payment',
          },
        ),
      );
      final proofUrl = await ref.getDownloadURL();
      final existingRequest = await _firestore
          .collection('fabricator_subscription_payment_requests')
          .doc(requestId)
          .get();
      final existingData = existingRequest.data() ?? const <String, dynamic>{};
      final resubmissionCount =
          (existingData['resubmissionCount'] as num?)?.toInt() ?? 0;

      await _firestore
          .collection('fabricator_subscription_payment_requests')
          .doc(requestId)
          .set(<String, Object?>{
            'requestId': requestId,
            'fabricatorId': uid,
            'ownerUid': uid,
            'subscriptionCycleKey': cycleKey,
            'planId': planId,
            'planLabel': planLabel,
            'planInterval': _normalizedPlanInterval(planInterval),
            'billingCycleMonths': _billingCycleMonthsForInterval(planInterval),
            'amountPkr': amountPkr,
            'status': 'submitted',
            'paymentMethod': 'manual_transfer',
            'paymentProofImagePath': storagePath,
            'paymentProofImageUrl': proofUrl,
            'paymentScreenshotFileName': fileName,
            'payerName': trimmedPayerName,
            'payerNameSource': 'prefilled_from_account_name',
            'payerNameInstruction':
                'Payer name must match account name or payment may be rejected.',
            'resubmissionCount': existingRequest.exists
                ? resubmissionCount + 1
                : 0,
            'latestResubmittedAt': existingRequest.exists
                ? FieldValue.serverTimestamp()
                : null,
            'submittedAt': FieldValue.serverTimestamp(),
            'reviewedAt': null,
            'reviewedByUid': null,
            'reviewedByRole': null,
            'reviewDecision': null,
            'reviewNote': null,
            'linkedSubscriptionId': uid,
            'createdAt': existingRequest.exists
                ? (existingData['createdAt'] ?? FieldValue.serverTimestamp())
                : FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      FabricatorLogger.info('repository_write_success', <String, Object?>{
        'operation': 'submitPaymentProof',
        'feature': 'subscription',
        'route': 'subscription_payment',
        'uid': uid,
        'traceId': traceId,
        'requestId': requestId,
        'durationMs': stopwatch.elapsedMilliseconds,
      });
    } on FirebaseException catch (error) {
      FabricatorLogger.error('repository_write_error', <String, Object?>{
        'operation': 'submitPaymentProof',
        'feature': 'subscription',
        'route': 'subscription_payment',
        'uid': uid,
        'traceId': traceId,
        'errorType': 'FirebaseException',
        'errorCode': error.code,
        'durationMs': stopwatch.elapsedMilliseconds,
      }, error: error.message ?? error.toString());
      rethrow;
    } catch (error) {
      FabricatorLogger.error('repository_write_error', <String, Object?>{
        'operation': 'submitPaymentProof',
        'feature': 'subscription',
        'route': 'subscription_payment',
        'uid': uid,
        'traceId': traceId,
        'errorType': error.runtimeType.toString(),
        'durationMs': stopwatch.elapsedMilliseconds,
      }, error: error.toString());
      rethrow;
    }
  }

  Future<void> updateCancelAtPeriodEnd(bool enabled) async {
    final uid = currentUserId;
    if (uid.isEmpty) {
      throw StateError('Sign in again to continue.');
    }
    await _firestore
        .collection('fabricator_subscriptions')
        .doc(uid)
        .set(<String, Object?>{
          'cancelAtPeriodEnd': enabled,
          'cancelRequestedAt': enabled ? FieldValue.serverTimestamp() : null,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  static String _cycleKeyFor(Map<String, dynamic> subscriptionData) {
    final now = DateTime.now();
    final planInterval = (subscriptionData['planInterval'] ?? 'monthly')
        .toString()
        .trim();
    final periodEnd = _dateTimeFromAny(subscriptionData['currentPeriodEndAt']);
    final trialEnd = _dateTimeFromAny(subscriptionData['trialEndsAt']);
    final anchor = periodEnd ?? trialEnd ?? now;
    return '${anchor.year}-${anchor.month.toString().padLeft(2, '0')}_$planInterval';
  }

  static int _compareDatesDesc(dynamic left, dynamic right) {
    final leftDate = _dateTimeFromAny(left);
    final rightDate = _dateTimeFromAny(right);
    if (leftDate == null && rightDate == null) return 0;
    if (leftDate == null) return 1;
    if (rightDate == null) return -1;
    return rightDate.compareTo(leftDate);
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static Map<String, dynamic>? _subscriptionMirrorFromUser(
    Map<String, dynamic>? userData,
  ) {
    if (userData == null) return null;
    final status = (userData['fabricatorSubscriptionStatus'] ?? '')
        .toString()
        .trim();
    final planId = (userData['fabricatorSubscriptionPlanId'] ?? '')
        .toString()
        .trim();
    final planLabel = (userData['fabricatorSubscriptionPlanLabel'] ?? '')
        .toString()
        .trim();
    final trialEndsAt = _dateTimeFromAny(userData['fabricatorTrialEndsAt']);
    final currentPeriodEndAt = _dateTimeFromAny(
      userData['fabricatorCurrentPeriodEndAt'],
    );
    final graceEndsAt = _dateTimeFromAny(userData['fabricatorGraceEndsAt']);
    final hasMirrorData =
        status.isNotEmpty ||
        planId.isNotEmpty ||
        planLabel.isNotEmpty ||
        trialEndsAt != null ||
        currentPeriodEndAt != null ||
        graceEndsAt != null;
    if (!hasMirrorData) return null;
    return <String, dynamic>{
      'status': status,
      'planId': planId,
      'planLabel': planLabel,
      'planInterval': (userData['fabricatorSubscriptionPlanInterval'] ?? '')
          .toString()
          .trim(),
      'trialEndsAt': trialEndsAt,
      'currentPeriodEndAt': currentPeriodEndAt,
      'graceEndsAt': graceEndsAt,
      'entitlementActive': userData['fabricatorEntitlementActive'],
      'entitlementSource': userData['fabricatorEntitlementSource'],
    };
  }

  static String _normalizedImageExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == path.length - 1) return '.jpg';
    final extension = path.substring(dotIndex).toLowerCase();
    switch (extension) {
      case '.png':
      case '.jpg':
      case '.jpeg':
      case '.webp':
        return extension;
      default:
        return '.jpg';
    }
  }

  static String _contentTypeForExtension(String extension) {
    switch (extension) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.jpeg':
      case '.jpg':
      default:
        return 'image/jpeg';
    }
  }

  static String _normalizedPlanInterval(String value) {
    return value.trim().toLowerCase() == 'yearly' ? 'yearly' : 'monthly';
  }

  static int _billingCycleMonthsForInterval(String value) {
    return _normalizedPlanInterval(value) == 'yearly' ? 12 : 1;
  }
}

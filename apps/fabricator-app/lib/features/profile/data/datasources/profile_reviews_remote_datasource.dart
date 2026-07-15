import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileReviewsRemoteDataSource {
  ProfileReviewsRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<FabricatorReviewBundle> watchReviewBundle({
    required String fabricatorId,
  }) {
    final traceId = FabricatorLogger.traceId('review-bundle');
    late final StreamController<FabricatorReviewBundle> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profileSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? publicSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? homeownerSub;
    Map<String, dynamic>? profileData;
    List<FabricatorReviewItem> publicReviews = const <FabricatorReviewItem>[];
    List<FabricatorReviewItem> homeownerReviews =
        const <FabricatorReviewItem>[];

    void emitBundle() {
      if (profileData == null || controller.isClosed) return;
      final profile = profileData!;
      final publicStats = _statsFromAny(
        profile['publicReviewStats'] ?? profile['publicReviewsStats'],
        fallback: publicReviews,
      );
      final homeownerStats = _statsFromAny(
        profile['homeownerReviewStats'],
        fallback: homeownerReviews,
      );
      final slug = _stringValue(profile['slug']).isNotEmpty
          ? _stringValue(profile['slug'])
          : fabricatorId;
      controller.add(
        FabricatorReviewBundle(
          fabricatorId: fabricatorId,
          publicProfileSlug: slug,
          publicShareUrl: _stringValue(profile['shareUrl']).isNotEmpty
              ? _stringValue(profile['shareUrl'])
              : 'https://getestimates.pk/profile/fabricator/$slug',
          publicReviewsEnabled: _boolValue(
            profile['publicReviewsEnabled'],
            fallback: true,
          ),
          publicReviewsDailyCap: _intValue(profile['publicReviewsDailyCap']),
          publicReviewsDailyReceived: _intValue(
            profile['publicReviewsDailyReceived'],
          ),
          publicReviews: publicReviews,
          homeownerReviews: homeownerReviews,
          publicStats: publicStats,
          homeownerStats: homeownerStats,
        ),
      );
    }

    controller = StreamController<FabricatorReviewBundle>.broadcast(
      onListen: () {
        FabricatorLogger.info('firestore_stream_subscribe', {
          'feature': 'profile',
          'route': 'reviews',
          'collection': 'fabricators',
          'documentPath': 'fabricators/{uid}',
          'uid': fabricatorId,
          'traceId': traceId,
        });
        profileSub = _firestore
            .collection('fabricators')
            .doc(fabricatorId)
            .snapshots()
            .listen(
              (snapshot) {
                profileData = snapshot.data() ?? <String, dynamic>{};
                FabricatorLogger.info('firestore_stream_event', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricators',
                  'documentPath': 'fabricators/{uid}',
                  'uid': fabricatorId,
                  'traceId': traceId,
                  'exists': snapshot.exists,
                });
                emitBundle();
              },
              onError: (Object error, StackTrace stackTrace) {
                FabricatorLogger.error('firestore_stream_error', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricators',
                  'documentPath': 'fabricators/{uid}',
                  'uid': fabricatorId,
                  'traceId': traceId,
                }, error: error.toString());
                controller.addError(error, stackTrace);
              },
            );

        FabricatorLogger.info('firestore_stream_subscribe', {
          'feature': 'profile',
          'route': 'reviews',
          'collection': 'fabricator_public_reviews',
          'documentPath': 'fabricator_public_reviews/*',
          'uid': fabricatorId,
          'traceId': traceId,
        });
        publicSub = _firestore
            .collection('fabricator_public_reviews')
            .where('fabricatorId', isEqualTo: fabricatorId)
            .where('status', isEqualTo: 'published')
            .orderBy('submittedAt', descending: true)
            .limit(8)
            .snapshots()
            .listen(
              (snapshot) {
                publicReviews = snapshot.docs
                    .map(
                      (doc) =>
                          _mapReview(doc, type: FabricatorReviewType.public),
                    )
                    .toList(growable: false);
                FabricatorLogger.info('firestore_stream_event', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricator_public_reviews',
                  'documentPath': 'fabricator_public_reviews/*',
                  'uid': fabricatorId,
                  'traceId': traceId,
                  'count': publicReviews.length,
                });
                emitBundle();
              },
              onError: (Object error, StackTrace stackTrace) {
                FabricatorLogger.error('firestore_stream_error', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricator_public_reviews',
                  'documentPath': 'fabricator_public_reviews/*',
                  'uid': fabricatorId,
                  'traceId': traceId,
                }, error: error.toString());
                controller.addError(error, stackTrace);
              },
            );

        FabricatorLogger.info('firestore_stream_subscribe', {
          'feature': 'profile',
          'route': 'reviews',
          'collection': 'fabricator_homeowner_reviews',
          'documentPath': 'fabricator_homeowner_reviews/*',
          'uid': fabricatorId,
          'traceId': traceId,
        });
        homeownerSub = _firestore
            .collection('fabricator_homeowner_reviews')
            .where('fabricatorId', isEqualTo: fabricatorId)
            .where('status', isEqualTo: 'published')
            .orderBy('submittedAt', descending: true)
            .limit(8)
            .snapshots()
            .listen(
              (snapshot) {
                homeownerReviews = snapshot.docs
                    .map(
                      (doc) =>
                          _mapReview(doc, type: FabricatorReviewType.homeowner),
                    )
                    .toList(growable: false);
                FabricatorLogger.info('firestore_stream_event', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricator_homeowner_reviews',
                  'documentPath': 'fabricator_homeowner_reviews/*',
                  'uid': fabricatorId,
                  'traceId': traceId,
                  'count': homeownerReviews.length,
                });
                emitBundle();
              },
              onError: (Object error, StackTrace stackTrace) {
                FabricatorLogger.error('firestore_stream_error', {
                  'feature': 'profile',
                  'route': 'reviews',
                  'collection': 'fabricator_homeowner_reviews',
                  'documentPath': 'fabricator_homeowner_reviews/*',
                  'uid': fabricatorId,
                  'traceId': traceId,
                }, error: error.toString());
                controller.addError(error, stackTrace);
              },
            );
      },
      onCancel: () async {
        await profileSub?.cancel();
        await publicSub?.cancel();
        await homeownerSub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> submitPublicReview(
    SubmitFabricatorPublicReviewInput input,
  ) async {
    final traceId = FabricatorLogger.traceId('submit-public-review');
    final normalizedName = input.displayName.trim();
    final normalizedText = input.reviewText.trim();
    final rating = input.rating.clamp(1, 5).toDouble();
    final profileRef = _firestore
        .collection('fabricators')
        .doc(input.fabricatorId);
    final todayKey = _todayKey();

    FabricatorLogger.info('firestore_write_start', {
      'feature': 'profile',
      'route': 'public_review',
      'collection': 'fabricator_public_reviews',
      'documentPath': 'fabricator_public_reviews/*',
      'uid': input.fabricatorId,
      'traceId': traceId,
      'fabricatorSlug': input.fabricatorSlug.trim(),
    });
    await _firestore.runTransaction((transaction) async {
      final profileSnapshot = await transaction.get(profileRef);
      final profileData = profileSnapshot.data() ?? <String, dynamic>{};
      final publicReviewsEnabled = _boolValue(
        profileData['publicReviewsEnabled'],
        fallback: true,
      );
      if (!publicReviewsEnabled) {
        throw StateError(
          'Public reviews are currently disabled for this profile.',
        );
      }

      final cap = _intValue(profileData['publicReviewsDailyCap']);
      final storedDay = _stringValue(
        profileData['publicReviewsDailyReceivedDate'],
      );
      final currentReceived = storedDay == todayKey
          ? _intValue(profileData['publicReviewsDailyReceived'])
          : 0;
      if (cap > 0 && currentReceived >= cap) {
        throw StateError(
          'Public reviews are full for today. Please try again tomorrow.',
        );
      }
      final publicStats = _mapValue(profileData['publicReviewStats']);
      final currentCount = _intValue(publicStats['reviewCount']);
      final currentAverage = _doubleValue(publicStats['averageRating']);
      final newCount = currentCount + 1;
      final newAverage = ((currentAverage * currentCount) + rating) / newCount;

      final reviewRef = _firestore
          .collection('fabricator_public_reviews')
          .doc();
      transaction.set(reviewRef, <String, Object?>{
        'fabricatorId': input.fabricatorId,
        'fabricatorSlug': input.fabricatorSlug.trim(),
        'displayName': normalizedName,
        'reviewText': normalizedText,
        'rating': rating,
        'city': input.city.trim(),
        'status': 'published',
        'source': 'public_profile_page',
        'submittedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(profileRef, <String, Object?>{
        'publicReviewsDailyReceived': currentReceived + 1,
        'publicReviewsDailyReceivedDate': todayKey,
        'publicReviewStats': <String, Object?>{
          'averageRating': newAverage,
          'reviewCount': newCount,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    FabricatorLogger.info('firestore_write_success', {
      'feature': 'profile',
      'route': 'public_review',
      'collection': 'fabricator_public_reviews',
      'documentPath': 'fabricator_public_reviews/*',
      'uid': input.fabricatorId,
      'traceId': traceId,
    });
  }

  FabricatorReviewItem _mapReview(
    QueryDocumentSnapshot<Map<String, dynamic>> doc, {
    required FabricatorReviewType type,
  }) {
    final data = doc.data();
    final submittedAt = data['submittedAt'];
    return FabricatorReviewItem(
      id: doc.id,
      type: type,
      reviewerName: _stringValue(
        type == FabricatorReviewType.homeowner
            ? data['homeownerDisplayName']
            : data['displayName'],
      ),
      reviewText: _stringValue(data['reviewText']),
      rating: _doubleValue(
        type == FabricatorReviewType.homeowner
            ? data['ratingOverall']
            : data['rating'],
      ),
      status: _stringValue(data['status']),
      city: _stringValue(data['city']),
      projectTitle: _stringValue(data['projectTitle']),
      submittedAt: submittedAt is Timestamp
          ? submittedAt.toDate()
          : submittedAt is DateTime
          ? submittedAt
          : null,
      verified:
          type == FabricatorReviewType.homeowner ||
          data['verified'] == true ||
          _stringValue(data['verifiedRelationType']).isNotEmpty,
    );
  }

  FabricatorReviewStats _statsFromAny(
    Object? value, {
    required List<FabricatorReviewItem> fallback,
  }) {
    if (value is Map) {
      final map = value.cast<Object?, Object?>();
      final averageRating = _doubleValue(
        map['averageRating'] ?? map['avgRating'] ?? map['rating'],
      );
      final reviewCount = _intValue(map['reviewCount'] ?? map['count']);
      if (reviewCount == 0 || averageRating > 0 || fallback.isEmpty) {
        return FabricatorReviewStats(
          averageRating: averageRating,
          reviewCount: reviewCount,
        );
      }
    }
    if (fallback.isEmpty) {
      return const FabricatorReviewStats();
    }
    final total = fallback.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.rating,
    );
    return FabricatorReviewStats(
      averageRating: total / fallback.length,
      reviewCount: fallback.length,
    );
  }

  bool _boolValue(Object? value, {required bool fallback}) {
    if (value is bool) return value;
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
    return fallback;
  }

  int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _doubleValue(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _stringValue(Object? value) => value?.toString().trim() ?? '';

  Map<String, Object?> _mapValue(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (key, entryValue) => MapEntry(key.toString(), entryValue),
      );
    }
    return const <String, Object?>{};
  }

  String _todayKey() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }
}

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

const Duration kStoryImagePlayback = Duration(seconds: 5);
const Duration kStoryExpiryWindow = Duration(hours: 24);
const Duration _storyMediaLoadTimeout = Duration(seconds: 15);

final _storyMediaCache = _StoryMediaCache();

class _StoryMediaCache {
  final BaseCacheManager _cacheManager = DefaultCacheManager();

  Future<File?> resolveImage(StoryItem story) async {
    final localPath = story.localFilePath.trim();
    if (localPath.isNotEmpty) {
      final localFile = File(localPath);
      if (localFile.existsSync()) return localFile;
    }

    final mediaUrl = story.mediaUrl.trim();
    if (mediaUrl.isEmpty) return null;
    final cached = await _cacheManager.getFileFromCache(mediaUrl);
    if (cached != null && cached.file.existsSync()) return cached.file;
    return _cacheManager
        .getSingleFile(mediaUrl)
        .timeout(_storyMediaLoadTimeout);
  }

  void prefetchImages(Iterable<StoryItem> stories, {int limit = 12}) {
    var scheduled = 0;
    for (final story in stories) {
      if (story.mediaType != StoryMediaType.image) continue;
      final uri = Uri.tryParse(story.mediaUrl);
      if (uri == null || uri.host != 'firebasestorage.googleapis.com') continue;
      unawaited(resolveImage(story).catchError((_) => null));
      scheduled++;
      if (scheduled >= limit) return;
    }
  }
}

enum StoryOwnerType { homeowner, fabricator }

enum StoryMediaType { image, video }

enum StoryComposerSource {
  cameraPhoto,
  cameraVideo,
  galleryImage,
  galleryVideo,
}

class StoryLaunchRequest {
  const StoryLaunchRequest({this.storyId, this.ownerId});

  final String? storyId;
  final String? ownerId;
}

class PendingStoryLaunch {
  PendingStoryLaunch._();

  static StoryLaunchRequest? _pending;

  static void schedule({String? storyId, String? ownerId}) {
    _pending = StoryLaunchRequest(storyId: storyId, ownerId: ownerId);
  }

  static StoryLaunchRequest? consume() {
    final next = _pending;
    _pending = null;
    return next;
  }
}

class StoryReaction {
  const StoryReaction({
    required this.senderId,
    required this.senderName,
    required this.emoji,
    required this.createdAt,
  });

  final String senderId;
  final String senderName;
  final String emoji;
  final DateTime? createdAt;
}

class StoryReply {
  const StoryReply({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.storyOwnerId,
    required this.storyId,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String message;
  final String storyOwnerId;
  final String storyId;
  final DateTime? createdAt;
  final bool isRead;
}

class StoryViewEntry {
  const StoryViewEntry({
    required this.viewerId,
    required this.viewerName,
    required this.createdAt,
  });

  final String viewerId;
  final String viewerName;
  final DateTime? createdAt;
}

class StoryActivitySnapshot {
  const StoryActivitySnapshot({
    required this.views,
    required this.reactions,
    required this.replies,
  });

  final List<StoryViewEntry> views;
  final List<StoryReaction> reactions;
  final List<StoryReply> replies;
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.ownerId,
    required this.ownerType,
    required this.ownerName,
    required this.ownerAvatarUrl,
    required this.mediaUrl,
    required this.mediaPath,
    required this.mediaType,
    required this.caption,
    required this.createdAt,
    required this.expiresAt,
    required this.durationMs,
    required this.viewCount,
    required this.reactionCount,
    required this.isSeen,
    this.localFilePath = '',
  });

  final String id;
  final String ownerId;
  final StoryOwnerType ownerType;
  final String ownerName;
  final String ownerAvatarUrl;
  final String mediaUrl;
  final String mediaPath;
  final StoryMediaType mediaType;
  final String caption;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final int durationMs;
  final int viewCount;
  final int reactionCount;
  final bool isSeen;
  final String localFilePath;

  StoryItem copyWith({String? ownerName, String? ownerAvatarUrl}) {
    return StoryItem(
      id: id,
      ownerId: ownerId,
      ownerType: ownerType,
      ownerName: ownerName ?? this.ownerName,
      ownerAvatarUrl: ownerAvatarUrl ?? this.ownerAvatarUrl,
      mediaUrl: mediaUrl,
      mediaPath: mediaPath,
      mediaType: mediaType,
      caption: caption,
      createdAt: createdAt,
      expiresAt: expiresAt,
      durationMs: durationMs,
      viewCount: viewCount,
      reactionCount: reactionCount,
      isSeen: isSeen,
      localFilePath: localFilePath,
    );
  }

  bool get isExpired {
    final expiresAt = this.expiresAt;
    if (expiresAt == null) return false;
    return expiresAt.isBefore(DateTime.now());
  }

  Duration get playbackDuration {
    if (mediaType == StoryMediaType.video && durationMs > 0) {
      return Duration(milliseconds: durationMs);
    }
    return kStoryImagePlayback;
  }
}

class StoryGroup {
  const StoryGroup({
    required this.ownerId,
    required this.ownerType,
    required this.ownerName,
    required this.ownerAvatarUrl,
    required this.items,
  });

  final String ownerId;
  final StoryOwnerType ownerType;
  final String ownerName;
  final String ownerAvatarUrl;
  final List<StoryItem> items;

  bool get hasActiveStories => items.any((item) => !item.isExpired);
  bool get isSeen => items.every((item) => item.isSeen);
  bool get isCurrentUserStory =>
      items.isNotEmpty &&
      items.first.ownerId == FirebaseAuth.instance.currentUser?.uid;
}

abstract class StoriesRepository {
  Stream<List<StoryGroup>> watchStoryFeed();

  Stream<StoryGroup?> watchOwnerStories(String ownerId);

  Future<bool> publishStory({
    required StoryComposerSource source,
    String caption = '',
  });

  Future<bool> publishMediaFile({
    required String path,
    required StoryMediaType mediaType,
    String caption = '',
  });

  Future<void> deleteStory(StoryItem story);

  Future<void> recordView(StoryItem story);

  Future<void> sendReaction(StoryItem story, {String emoji = '❤️'});

  Future<void> sendReply(StoryItem story, {required String message});

  Future<void> reportStory(StoryItem story, {required String reason});

  Future<void> blockStoryOwner(StoryItem story);

  Future<StoryActivitySnapshot> loadActivity(StoryItem story);

  Future<void> markRepliesRead(StoryItem story);
}

class FirebaseStoriesRepository implements StoriesRepository {
  FirebaseStoriesRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    ImagePicker? picker,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _picker = picker ?? ImagePicker();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final ImagePicker _picker;
  final Map<String, String> _localMediaPaths = <String, String>{};
  final Map<String, _ResolvedStoryProfile> _profileCache =
      <String, _ResolvedStoryProfile>{};

  CollectionReference<Map<String, dynamic>> get _stories =>
      _firestore.collection('stories');

  User get _currentUser {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to use stories.');
    }
    return user;
  }

  @override
  Stream<List<StoryGroup>> watchStoryFeed() {
    final user = _currentUser;
    return _stories
        .where('expiresAt', isGreaterThan: Timestamp.now())
        .orderBy('expiresAt')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final blockedSnapshot = await _firestore
              .collection('user_blocks')
              .where('blockerId', isEqualTo: user.uid)
              .get();
          final blockedIds = blockedSnapshot.docs
              .map((doc) => (doc.data()['blockedId'] ?? '').toString())
              .where((id) => id.isNotEmpty)
              .toSet();
          final viewedSnapshot = await _firestore
              .collection('users')
              .doc(user.uid)
              .collection('storyViews')
              .get();
          final seenIds = viewedSnapshot.docs.map((doc) => doc.id).toSet();
          final storyItems = snapshot.docs
              .map((doc) => _storyFromDoc(doc, seenIds: seenIds))
              .where(
                (story) =>
                    !story.isExpired && !blockedIds.contains(story.ownerId),
              )
              .toList();
          _storyMediaCache.prefetchImages(storyItems);
          final ownerProfiles = await _resolveStoryOwnerProfiles(storyItems);
          final byOwner = <String, List<StoryItem>>{};
          for (final story in storyItems) {
            final profile = ownerProfiles[story.ownerId];
            final enrichedStory = profile == null
                ? story
                : story.copyWith(
                    ownerName: profile.displayName,
                    ownerAvatarUrl: profile.avatarUrl,
                  );
            byOwner
                .putIfAbsent(enrichedStory.ownerId, () => <StoryItem>[])
                .add(enrichedStory);
          }
          final groups = byOwner.entries.map((entry) {
            final items = entry.value
              ..sort((a, b) {
                final left = a.createdAt?.millisecondsSinceEpoch ?? 0;
                final right = b.createdAt?.millisecondsSinceEpoch ?? 0;
                return left.compareTo(right);
              });
            final first = items.first;
            return StoryGroup(
              ownerId: first.ownerId,
              ownerType: first.ownerType,
              ownerName: first.ownerName,
              ownerAvatarUrl: first.ownerAvatarUrl,
              items: items,
            );
          }).toList();
          groups.sort((a, b) {
            if (a.isCurrentUserStory != b.isCurrentUserStory) {
              return a.isCurrentUserStory ? -1 : 1;
            }
            if (a.isSeen != b.isSeen) {
              return a.isSeen ? 1 : -1;
            }
            final left = a.items.last.createdAt?.millisecondsSinceEpoch ?? 0;
            final right = b.items.last.createdAt?.millisecondsSinceEpoch ?? 0;
            return right.compareTo(left);
          });
          return groups;
        });
  }

  @override
  Stream<StoryGroup?> watchOwnerStories(String ownerId) {
    final normalizedOwnerId = ownerId.trim();
    if (normalizedOwnerId.isEmpty) return Stream<StoryGroup?>.value(null);
    return _stories
        .where('ownerId', isEqualTo: normalizedOwnerId)
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final items =
              snapshot.docs
                  .map((doc) => _storyFromDoc(doc, seenIds: const <String>{}))
                  .where(
                    (story) =>
                        story.expiresAt == null ||
                        story.expiresAt!.isAfter(now),
                  )
                  .toList(growable: false)
                ..sort((a, b) {
                  final left = a.createdAt?.millisecondsSinceEpoch ?? 0;
                  final right = b.createdAt?.millisecondsSinceEpoch ?? 0;
                  return left.compareTo(right);
                });
          if (items.isEmpty) return null;
          _storyMediaCache.prefetchImages(items);
          final first = items.first;
          _profileCache[normalizedOwnerId] = _ResolvedStoryProfile(
            ownerType: first.ownerType,
            displayName: first.ownerName,
            avatarUrl: first.ownerAvatarUrl,
          );
          return StoryGroup(
            ownerId: first.ownerId,
            ownerType: first.ownerType,
            ownerName: first.ownerName,
            ownerAvatarUrl: first.ownerAvatarUrl,
            items: items,
          );
        });
  }

  @override
  Future<bool> publishStory({
    required StoryComposerSource source,
    String caption = '',
  }) async {
    final picked = await _pickStorySource(source);
    if (picked == null) return false;
    return publishMediaFile(
      path: picked.path,
      mediaType: _mediaTypeForSource(source),
      caption: caption,
    );
  }

  @override
  Future<bool> publishMediaFile({
    required String path,
    required StoryMediaType mediaType,
    String caption = '',
  }) async {
    if (path.trim().isEmpty) return false;
    final user = _currentUser;
    final durationFuture = mediaType == StoryMediaType.video
        ? _resolveVideoDurationMs(File(path))
        : Future<int>.value(0);
    final profile = await _resolveProfile(user.uid);
    final now = DateTime.now();
    final extension = _extensionForPath(path);
    final docRef = _stories.doc();
    final storagePath =
        'stories/${profile.ownerType.name}/${user.uid}/${docRef.id}$extension';
    final uploadTask = await _storage
        .ref(storagePath)
        .putFile(
          File(path),
          SettableMetadata(contentType: _contentTypeForPath(path, mediaType)),
        );
    final mediaUrl = await uploadTask.ref.getDownloadURL();
    final durationMs = await durationFuture;

    await docRef.set({
      'ownerId': user.uid,
      'ownerType': profile.ownerType.name,
      'ownerName': profile.displayName,
      'ownerAvatarUrl': profile.avatarUrl,
      'mediaType': mediaType.name,
      'mediaUrl': mediaUrl,
      'mediaPath': storagePath,
      'caption': caption.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(now.add(kStoryExpiryWindow)),
      'durationMs': durationMs,
      'viewCount': 0,
      'reactionCount': 0,
    });
    _localMediaPaths[docRef.id] = path;
    return true;
  }

  @override
  Future<void> deleteStory(StoryItem story) async {
    if (_currentUser.uid != story.ownerId) {
      throw StateError('Only the story owner can delete this story.');
    }
    await _stories.doc(story.id).delete();
  }

  @override
  Future<void> recordView(StoryItem story) async {
    final user = _currentUser;
    if (user.uid == story.ownerId) return;
    final profile = await _resolveProfile(user.uid);
    final viewRef = _stories.doc(story.id).collection('views').doc(user.uid);
    await _firestore.runTransaction((tx) async {
      final viewSnap = await tx.get(viewRef);
      if (viewSnap.exists) return;
      tx.set(viewRef, {
        'viewerId': user.uid,
        'viewerName': profile.displayName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(
        _firestore
            .collection('users')
            .doc(user.uid)
            .collection('storyViews')
            .doc(story.id),
        {
          'storyId': story.id,
          'ownerId': story.ownerId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      tx.update(_stories.doc(story.id), {'viewCount': FieldValue.increment(1)});
    });
  }

  @override
  Future<void> sendReaction(StoryItem story, {String emoji = '❤️'}) async {
    final user = _currentUser;
    if (user.uid == story.ownerId) return;
    final profile = await _resolveProfile(user.uid);
    final reactionRef = _stories
        .doc(story.id)
        .collection('reactions')
        .doc(user.uid);
    await _firestore.runTransaction((tx) async {
      final reactionSnap = await tx.get(reactionRef);
      if (!reactionSnap.exists) {
        tx.update(_stories.doc(story.id), {
          'reactionCount': FieldValue.increment(1),
        });
      }
      tx.set(reactionRef, {
        'senderId': user.uid,
        'senderName': profile.displayName,
        'emoji': emoji,
        'storyId': story.id,
        'storyOwnerId': story.ownerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> sendReply(StoryItem story, {required String message}) async {
    final text = message.trim();
    if (text.isEmpty) return;
    final user = _currentUser;
    if (user.uid == story.ownerId) return;
    final profile = await _resolveProfile(user.uid);
    final storyOwnerProfile = story.ownerType == StoryOwnerType.fabricator
        ? await _resolveFabricatorProfile(story.ownerId)
        : null;
    await _firestore.collection('storyReplies').add({
      'storyId': story.id,
      'storyOwnerId': story.ownerId,
      'senderId': user.uid,
      'senderName': profile.displayName,
      'message': text,
      'storyOwnerType': story.ownerType.name,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (story.ownerType == StoryOwnerType.fabricator) {
      await _sendFabricatorPublicThreadReply(
        story: story,
        homeownerProfile: profile,
        fabricatorProfile: storyOwnerProfile,
        message: text,
      );
    }
  }

  @override
  Future<void> reportStory(StoryItem story, {required String reason}) async {
    final text = reason.trim();
    if (text.isEmpty) return;
    final user = _currentUser;
    await _firestore.collection('storyReports').add({
      'storyId': story.id,
      'storyOwnerId': story.ownerId,
      'reporterId': user.uid,
      'reason': text,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'open',
    });
  }

  @override
  Future<void> blockStoryOwner(StoryItem story) async {
    final user = _currentUser;
    if (story.ownerId == user.uid) return;
    await _firestore
        .collection('user_blocks')
        .doc('${user.uid}_${story.ownerId}')
        .set(<String, dynamic>{
          'blockerId': user.uid,
          'blockedId': story.ownerId,
          'source': 'story',
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  @override
  Future<StoryActivitySnapshot> loadActivity(StoryItem story) async {
    final doc = _stories.doc(story.id);
    final results = await Future.wait<QuerySnapshot<Map<String, dynamic>>>([
      doc.collection('views').orderBy('createdAt', descending: true).get(),
      doc.collection('reactions').orderBy('createdAt', descending: true).get(),
      _firestore
          .collection('storyReplies')
          .where('storyId', isEqualTo: story.id)
          .orderBy('createdAt', descending: true)
          .get(),
    ]);
    final views = results[0].docs
        .map(
          (doc) => StoryViewEntry(
            viewerId: _stringValue(doc.data(), 'viewerId'),
            viewerName: _stringValue(doc.data(), 'viewerName'),
            createdAt: _dateValue(doc.data()['createdAt']),
          ),
        )
        .toList();
    final reactions = results[1].docs
        .map(
          (doc) => StoryReaction(
            senderId: _stringValue(doc.data(), 'senderId'),
            senderName: _stringValue(doc.data(), 'senderName'),
            emoji: _stringValue(doc.data(), 'emoji', fallback: '❤️'),
            createdAt: _dateValue(doc.data()['createdAt']),
          ),
        )
        .toList();
    final replies = results[2].docs
        .map(
          (doc) => StoryReply(
            id: doc.id,
            senderId: _stringValue(doc.data(), 'senderId'),
            senderName: _stringValue(doc.data(), 'senderName'),
            message: _stringValue(doc.data(), 'message'),
            storyOwnerId: _stringValue(doc.data(), 'storyOwnerId'),
            storyId: _stringValue(doc.data(), 'storyId'),
            createdAt: _dateValue(doc.data()['createdAt']),
            isRead: doc.data()['read'] == true,
          ),
        )
        .toList();
    return StoryActivitySnapshot(
      views: views,
      reactions: reactions,
      replies: replies,
    );
  }

  @override
  Future<void> markRepliesRead(StoryItem story) async {
    if (_currentUser.uid != story.ownerId) return;
    final unreadReplies = await _firestore
        .collection('storyReplies')
        .where('storyId', isEqualTo: story.id)
        .where('storyOwnerId', isEqualTo: story.ownerId)
        .where('read', isEqualTo: false)
        .get();
    if (unreadReplies.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unreadReplies.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  Future<_ResolvedStoryProfile> _resolveProfile(String uid) async {
    final cached = _profileCache[uid];
    if (cached != null) return cached;
    final userSnap = await _firestore.collection('users').doc(uid).get();
    final userData = userSnap.data() ?? const <String, dynamic>{};
    final role = _normalizedRole(userData);
    if (role == StoryOwnerType.fabricator.name) {
      final profile = await _resolveFabricatorProfile(uid, userData: userData);
      _profileCache[uid] = profile;
      return profile;
    }
    final profile = _ResolvedStoryProfile(
      ownerType: StoryOwnerType.homeowner,
      displayName: _displayNameFromData(userData),
      avatarUrl: _avatarUrlFromData(userData),
    );
    _profileCache[uid] = profile;
    return profile;
  }

  Future<Map<String, _ResolvedStoryProfile>> _resolveStoryOwnerProfiles(
    List<StoryItem> stories,
  ) async {
    final fabricatorIds = stories
        .where((story) => story.ownerType == StoryOwnerType.fabricator)
        .map((story) => story.ownerId)
        .where((ownerId) => ownerId.trim().isNotEmpty)
        .toSet();
    if (fabricatorIds.isEmpty) return const <String, _ResolvedStoryProfile>{};
    final entries = await Future.wait(
      fabricatorIds.map((ownerId) async {
        try {
          return MapEntry(ownerId, await _resolveFabricatorProfile(ownerId));
        } catch (_) {
          return null;
        }
      }),
    );
    return Map.fromEntries(entries.nonNulls);
  }

  Future<_ResolvedStoryProfile> _resolveFabricatorProfile(
    String uid, {
    Map<String, dynamic>? userData,
  }) async {
    final fabricatorSnap = await _firestore
        .collection('fabricators')
        .doc(uid)
        .get();
    var fabricatorData = fabricatorSnap.data() ?? const <String, dynamic>{};
    final fallback =
        userData ??
        (await _firestore.collection('users').doc(uid).get()).data();
    if (fabricatorData.isEmpty) {
      fabricatorData = await _lookupFabricatorData(uid, fallback: fallback);
    }
    return _ResolvedStoryProfile(
      ownerType: StoryOwnerType.fabricator,
      displayName: _fabricatorDisplayNameFromData(
        fabricatorData,
        fallback: fallback,
      ),
      avatarUrl: _avatarUrlFromData(fabricatorData, fallback: fallback),
    );
  }

  Future<Map<String, dynamic>> _lookupFabricatorData(
    String ownerId, {
    Map<String, dynamic>? fallback,
  }) async {
    final phoneCandidates = <String>{
      _normalizePhone(ownerId),
      _normalizePhone(fallback?['phoneNumber']),
      _normalizePhone(fallback?['phone']),
      _normalizePhone(fallback?['phoneE164']),
    }..removeWhere((value) => value.isEmpty);
    for (final key in const ['uid', 'userId']) {
      try {
        final snapshot = await _firestore
            .collection('fabricators')
            .where(key, isEqualTo: ownerId)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          return snapshot.docs.first.data();
        }
      } catch (_) {}
    }
    for (final phone in phoneCandidates) {
      for (final key in const ['phoneNumber', 'phone', 'phoneE164']) {
        try {
          final snapshot = await _firestore
              .collection('fabricators')
              .where(key, isEqualTo: phone)
              .limit(1)
              .get();
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.first.data();
          }
        } catch (_) {}
      }
    }
    return const <String, dynamic>{};
  }

  Future<String> _resolveFabricatorMessageId(String ownerId) async {
    final normalizedOwnerId = ownerId.trim();
    if (normalizedOwnerId.isEmpty) return '';
    try {
      final directSnap = await _firestore
          .collection('fabricators')
          .doc(normalizedOwnerId)
          .get();
      if (directSnap.exists) return directSnap.id;
    } catch (_) {}
    for (final key in const ['uid', 'userId']) {
      try {
        final snapshot = await _firestore
            .collection('fabricators')
            .where(key, isEqualTo: normalizedOwnerId)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) return snapshot.docs.first.id;
      } catch (_) {}
    }
    final phone = _normalizePhone(normalizedOwnerId);
    if (phone.isNotEmpty) {
      for (final key in const ['phoneNumber', 'phone', 'phoneE164']) {
        try {
          final snapshot = await _firestore
              .collection('fabricators')
              .where(key, isEqualTo: phone)
              .limit(1)
              .get();
          if (snapshot.docs.isNotEmpty) return snapshot.docs.first.id;
        } catch (_) {}
      }
    }
    return normalizedOwnerId;
  }

  Future<void> _sendFabricatorPublicThreadReply({
    required StoryItem story,
    required _ResolvedStoryProfile homeownerProfile,
    required _ResolvedStoryProfile? fabricatorProfile,
    required String message,
  }) async {
    final user = _currentUser;
    final fabricatorId = await _resolveFabricatorMessageId(story.ownerId);
    if (fabricatorId.isEmpty) return;
    final threadId = 'public_contact_${user.uid}_$fabricatorId';
    final threadRef = _firestore
        .collection('fabricator_public_threads')
        .doc(threadId);
    final messageRef = threadRef.collection('messages').doc();
    final fabricatorName = _firstNonEmpty([
      fabricatorProfile?.displayName,
      story.ownerName,
      'Fabricator',
    ]);
    final fabricatorAvatar = _firstNonEmpty([
      fabricatorProfile?.avatarUrl,
      story.ownerAvatarUrl,
    ]);
    final batch = _firestore.batch();
    batch.set(threadRef, <String, Object?>{
      'threadId': threadId,
      'homeownerId': user.uid,
      'fabricatorId': fabricatorId,
      'participants': <String>[user.uid, fabricatorId],
      'source': 'story_reply',
      'sourceProjectId': story.id,
      'storyId': story.id,
      'homeownerName': homeownerProfile.displayName,
      'homeownerAvatarUrl': homeownerProfile.avatarUrl,
      'fabricatorName': fabricatorName,
      'companyName': fabricatorName,
      'fabricatorAvatarUrl': fabricatorAvatar,
      'lastMessage': message,
      'lastMessageSenderId': user.uid,
      'lastMessageSenderRole': 'homeowner',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(messageRef, <String, Object?>{
      'threadId': threadId,
      'senderId': user.uid,
      'senderRole': 'homeowner',
      'text': message,
      'messageType': 'text',
      'source': 'story_reply',
      'storyId': story.id,
      'storyMediaUrl': story.mediaUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<int> _resolveVideoDurationMs(File file) async {
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
      final ms = controller.value.duration.inMilliseconds;
      return ms.clamp(0, 60000);
    } catch (_) {
      return 60000;
    } finally {
      await controller.dispose();
    }
  }

  Future<XFile?> _pickStorySource(StoryComposerSource source) {
    switch (source) {
      case StoryComposerSource.cameraPhoto:
        return _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      case StoryComposerSource.galleryImage:
        return _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      case StoryComposerSource.cameraVideo:
        return _picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(seconds: 60),
        );
      case StoryComposerSource.galleryVideo:
        return _picker.pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 60),
        );
    }
  }

  StoryItem _storyFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc, {
    required Set<String> seenIds,
  }) {
    final data = doc.data();
    return StoryItem(
      id: doc.id,
      ownerId: _stringValue(data, 'ownerId'),
      ownerType: _ownerTypeFromString(_stringValue(data, 'ownerType')),
      ownerName: _stringValue(data, 'ownerName', fallback: 'Get Estimates'),
      ownerAvatarUrl: _stringValue(data, 'ownerAvatarUrl'),
      mediaUrl: _stringValue(data, 'mediaUrl'),
      mediaPath: _stringValue(data, 'mediaPath'),
      mediaType: _mediaTypeFromString(_stringValue(data, 'mediaType')),
      caption: _stringValue(data, 'caption'),
      createdAt: _dateValue(data['createdAt']),
      expiresAt: _dateValue(data['expiresAt']),
      durationMs: _intValue(data['durationMs']),
      viewCount: _intValue(data['viewCount']),
      reactionCount: _intValue(data['reactionCount']),
      isSeen: seenIds.contains(doc.id),
      localFilePath: _localMediaPaths[doc.id] ?? '',
    );
  }
}

class InstagramStoriesStrip extends StatefulWidget {
  const InstagramStoriesStrip({
    super.key,
    required this.repository,
    required this.ownerType,
    this.title = 'Stories',
    this.topPadding = 0,
  });

  final StoriesRepository repository;
  final StoryOwnerType ownerType;
  final String title;
  final double topPadding;

  @override
  State<InstagramStoriesStrip> createState() => _InstagramStoriesStripState();
}

class _InstagramStoriesStripState extends State<InstagramStoriesStrip> {
  bool _handledPendingLaunch = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StoryGroup>>(
      stream: widget.repository.watchStoryFeed(),
      builder: (context, snapshot) {
        final groups = snapshot.data ?? const <StoryGroup>[];
        _consumePendingLaunch(groups);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.topPadding > 0) SizedBox(height: widget.topPadding),
            SizedBox(
              height: 110,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: groups.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final myGroup = groups.cast<StoryGroup?>().firstWhere(
                      (group) => group?.isCurrentUserStory == true,
                      orElse: () => null,
                    );
                    return _YourStoryCard(
                      group: myGroup,
                      onTap: () async {
                        if (myGroup != null && myGroup.items.isNotEmpty) {
                          await _openViewer(
                            context,
                            groups,
                            initialOwnerId: myGroup.ownerId,
                          );
                          return;
                        }
                        await _showComposer(context);
                      },
                      onAddTap: () => _showComposer(context),
                    );
                  }
                  final group = groups[index - 1];
                  return _StoryBubble(
                    group: group,
                    onTap: () => _openViewer(
                      context,
                      groups,
                      initialOwnerId: group.ownerId,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _consumePendingLaunch(List<StoryGroup> groups) {
    if (_handledPendingLaunch || groups.isEmpty) return;
    final pending = PendingStoryLaunch.consume();
    if (pending == null) return;
    _handledPendingLaunch = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openViewer(
        context,
        groups,
        initialOwnerId: pending.ownerId,
        initialStoryId: pending.storyId,
      );
    });
  }

  Future<void> _showComposer(BuildContext context) async {
    final captionController = TextEditingController();
    StoryComposerSource? selectedSource;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111216),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: StatefulBuilder(
              builder: (context, setModalState) {
                Widget actionTile(
                  String label,
                  IconData icon,
                  StoryComposerSource value,
                ) {
                  final selected = selectedSource == value;
                  return InkWell(
                    onTap: () => setModalState(() => selectedSource = value),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF252831)
                            : const Color(0xFF1A1D24),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFF4D8D)
                              : const Color(0xFF2A2E39),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(icon, color: Colors.white),
                          const SizedBox(width: 12),
                          Text(
                            label,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Post a story',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    actionTile(
                      'Camera photo',
                      Icons.photo_camera_outlined,
                      StoryComposerSource.cameraPhoto,
                    ),
                    const SizedBox(height: 10),
                    actionTile(
                      'Camera video',
                      Icons.videocam_outlined,
                      StoryComposerSource.cameraVideo,
                    ),
                    const SizedBox(height: 10),
                    actionTile(
                      'Gallery image',
                      Icons.image_outlined,
                      StoryComposerSource.galleryImage,
                    ),
                    const SizedBox(height: 10),
                    actionTile(
                      'Gallery video',
                      Icons.video_library_outlined,
                      StoryComposerSource.galleryVideo,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: captionController,
                      maxLength: 160,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Write a caption',
                        hintStyle: const TextStyle(color: Color(0xFF9FA6B2)),
                        filled: true,
                        fillColor: const Color(0xFF1A1D24),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF4D8D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: selectedSource == null
                            ? null
                            : () async {
                                Navigator.of(context).pop();
                                await widget.repository.publishStory(
                                  source: selectedSource!,
                                  caption: captionController.text,
                                );
                              },
                        child: const Text('Share story'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    captionController.dispose();
  }

  Future<void> _openViewer(
    BuildContext context,
    List<StoryGroup> groups, {
    String? initialOwnerId,
    String? initialStoryId,
  }) async {
    if (groups.isEmpty) return;
    final resolvedIndex = groups.indexWhere(
      (group) =>
          (initialOwnerId != null && group.ownerId == initialOwnerId) ||
          (initialStoryId != null &&
              group.items.any((item) => item.id == initialStoryId)),
    );
    final initialGroupIndex = resolvedIndex >= 0 ? resolvedIndex : 0;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, animation, secondaryAnimation) => StoryViewerSheet(
          repository: widget.repository,
          groups: groups,
          initialGroupIndex: initialGroupIndex,
          initialStoryId: initialStoryId,
        ),
      ),
    );
  }
}

class StoryViewerSheet extends StatefulWidget {
  const StoryViewerSheet({
    super.key,
    required this.repository,
    required this.groups,
    required this.initialGroupIndex,
    this.initialStoryId,
  });

  final StoriesRepository repository;
  final List<StoryGroup> groups;
  final int initialGroupIndex;
  final String? initialStoryId;

  @override
  State<StoryViewerSheet> createState() => _StoryViewerSheetState();
}

class _StoryViewerSheetState extends State<StoryViewerSheet> {
  Timer? _timer;
  VideoPlayerController? _videoController;
  final TextEditingController _replyController = TextEditingController();
  int _groupIndex = 0;
  int _storyIndex = 0;
  double _progress = 0;
  bool _paused = false;
  bool _busy = false;
  bool _mediaLoading = true;
  bool _mediaLoadFailed = false;
  File? _resolvedImageFile;
  bool _advancing = false;
  bool _closing = false;
  int _loadGeneration = 0;

  StoryGroup get _group => widget.groups[_groupIndex];
  StoryItem get _story => _group.items[_storyIndex];
  bool get _isOwner => _story.ownerId == FirebaseAuth.instance.currentUser?.uid;
  String get _storyHeaderName => _isOwner ? 'You' : _story.ownerName;

  @override
  void initState() {
    super.initState();
    _groupIndex = widget.initialGroupIndex.clamp(0, widget.groups.length - 1);
    final storyId = widget.initialStoryId;
    if (storyId != null) {
      final idx = _group.items.indexWhere((item) => item.id == storyId);
      if (idx >= 0) _storyIndex = idx;
    }
    _loadStory();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _videoController?.dispose();
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _loadStory() async {
    if (_closing) return;
    final loadGeneration = ++_loadGeneration;
    final story = _story;
    _timer?.cancel();
    final prior = _videoController;
    _videoController = null;
    await prior?.dispose();
    if (!mounted || loadGeneration != _loadGeneration) return;
    setState(() {
      _progress = 0;
      _paused = false;
      _mediaLoading = true;
      _mediaLoadFailed = false;
      _resolvedImageFile = null;
    });
    if (story.mediaType == StoryMediaType.video) {
      final localFile = File(story.localFilePath);
      final controller =
          story.localFilePath.isNotEmpty && localFile.existsSync()
          ? VideoPlayerController.file(localFile)
          : VideoPlayerController.networkUrl(Uri.parse(story.mediaUrl));
      _videoController = controller;
      try {
        await controller.initialize();
        if (!mounted ||
            _closing ||
            loadGeneration != _loadGeneration ||
            _videoController != controller) {
          await controller.dispose();
          return;
        }
        await controller.play();
        await controller.setLooping(false);
      } catch (_) {
        if (mounted &&
            loadGeneration == _loadGeneration &&
            _videoController == controller) {
          _videoController = null;
          await controller.dispose();
          setState(() {
            _mediaLoading = false;
            _mediaLoadFailed = true;
          });
        }
        return;
      }
      controller.addListener(() {
        if (!mounted ||
            _closing ||
            loadGeneration != _loadGeneration ||
            _videoController != controller) {
          return;
        }
        if (!controller.value.isInitialized || _paused) return;
        final duration = controller.value.duration;
        if (duration.inMilliseconds > 0) {
          setState(() {
            _progress =
                controller.value.position.inMilliseconds /
                duration.inMilliseconds;
          });
        }
        if (controller.value.position >= duration &&
            duration.inMilliseconds > 0) {
          _advance();
        }
      });
      setState(() => _mediaLoading = false);
      unawaited(widget.repository.recordView(story));
      return;
    }

    try {
      final imageFile = await _storyMediaCache.resolveImage(story);
      if (imageFile == null) {
        throw StateError('Story image is unavailable.');
      }
      await precacheImage(FileImage(imageFile), context);
      if (!mounted || loadGeneration != _loadGeneration) return;
      _resolvedImageFile = imageFile;
    } catch (_) {
      if (mounted && loadGeneration == _loadGeneration) {
        setState(() {
          _mediaLoading = false;
          _mediaLoadFailed = true;
        });
      }
      return;
    }
    if (!mounted || loadGeneration != _loadGeneration) return;
    setState(() => _mediaLoading = false);
    unawaited(widget.repository.recordView(story));
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted ||
          _closing ||
          loadGeneration != _loadGeneration ||
          _paused ||
          _mediaLoading) {
        return;
      }
      final total = story.playbackDuration.inMilliseconds;
      setState(() {
        _progress += 50 / total;
      });
      if (_progress >= 1) {
        _advance();
      }
    });
  }

  Future<void> _advance() async {
    if (_advancing || _closing) return;
    _advancing = true;
    try {
      if (_storyIndex < _group.items.length - 1) {
        setState(() => _storyIndex += 1);
        await _loadStory();
        return;
      }
      if (_groupIndex < widget.groups.length - 1) {
        setState(() {
          _groupIndex += 1;
          _storyIndex = 0;
        });
        await _loadStory();
        return;
      }
      await _closeViewer();
    } finally {
      if (!_closing) _advancing = false;
    }
  }

  Future<void> _closeViewer() async {
    if (_closing) return;
    _closing = true;
    _loadGeneration++;
    _timer?.cancel();
    _timer = null;
    final controller = _videoController;
    _videoController = null;
    if (controller != null) {
      try {
        if (controller.value.isInitialized) {
          await controller.pause();
        }
      } catch (_) {
        // The route is closing; ignore late media-controller shutdown errors.
      }
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  Future<void> _rewind() async {
    if (_storyIndex > 0) {
      setState(() => _storyIndex -= 1);
      await _loadStory();
      return;
    }
    if (_groupIndex > 0) {
      setState(() {
        _groupIndex -= 1;
        _storyIndex = widget.groups[_groupIndex].items.length - 1;
      });
      await _loadStory();
    }
  }

  Future<void> _togglePause(bool pause) async {
    if (_mediaLoading || _mediaLoadFailed) return;
    setState(() => _paused = pause);
    if (_videoController != null && _videoController!.value.isInitialized) {
      if (pause) {
        await _videoController!.pause();
      } else {
        await _videoController!.play();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPressStart: (_) => _togglePause(true),
                onLongPressEnd: (_) => _togglePause(false),
                onVerticalDragEnd: (_) => _closeViewer(),
                onTapDown: _mediaLoading || _mediaLoadFailed
                    ? null
                    : (details) async {
                        final half = MediaQuery.of(context).size.width / 2;
                        if (details.localPosition.dx < half) {
                          await _rewind();
                        } else {
                          await _advance();
                        }
                      },
                child: _buildStoryMedia(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xAA000000),
                      Color(0x22000000),
                      Color(0x00000000),
                      Color(0xAA000000),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              top: 8,
              child: Column(
                children: [
                  Row(
                    children: _group.items.asMap().entries.map((entry) {
                      final idx = entry.key;
                      double value;
                      if (idx < _storyIndex) {
                        value = 1;
                      } else if (idx == _storyIndex) {
                        value = _progress.clamp(0, 1);
                      } else {
                        value = 0;
                      }
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: _story.ownerAvatarUrl.isNotEmpty
                            ? NetworkImage(_story.ownerAvatarUrl)
                            : null,
                        backgroundColor: const Color(0xFF28303E),
                        child: _story.ownerAvatarUrl.isEmpty
                            ? Text(
                                _storyHeaderName.isEmpty
                                    ? 'G'
                                    : _storyHeaderName[0].toUpperCase(),
                                style: const TextStyle(color: Colors.white),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _storyHeaderName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _timeAgo(_story.createdAt),
                              style: const TextStyle(
                                color: Color(0xFFD4D7DD),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _busy ? null : _showStoryMenu,
                        icon: const Icon(Icons.more_horiz, color: Colors.white),
                      ),
                      IconButton(
                        onPressed: _closeViewer,
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_story.caption.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: _isOwner ? 98 : 92,
                child: Text(
                  _story.caption,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                  ),
                ),
              ),
            if (_isOwner)
              Positioned(
                left: 14,
                bottom: 16,
                child: _OwnerActionsBar(
                  story: _story,
                  onInsights: _showInsightsSheet,
                ),
              )
            else
              Positioned(
                left: 14,
                right: 14,
                bottom: 16,
                child: _ViewerReplyBar(
                  controller: _replyController,
                  onSend: _sendReply,
                  onHeart: _sendHeart,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryMedia() {
    if (_mediaLoadFailed) {
      return Center(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white12,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onPressed: _loadStory,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry media'),
        ),
      );
    }
    if (_mediaLoading) {
      return const Center(
        child: SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    final media = _videoController;
    if (_story.mediaType == StoryMediaType.video &&
        media != null &&
        media.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: media.value.size.width,
          height: media.value.size.height,
          child: VideoPlayer(media),
        ),
      );
    }
    final imageFile = _resolvedImageFile;
    if (imageFile == null) {
      return const SizedBox.shrink();
    }
    return Image(
      image: FileImage(imageFile),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Center(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white12,
            foregroundColor: Colors.white,
          ),
          onPressed: _loadStory,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry media'),
        ),
      ),
    );
  }

  Future<void> _sendHeart() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.repository.sendReaction(_story);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendReply() async {
    if (_busy) return;
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.repository.sendReply(_story, message: text);
      _replyController.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showStoryMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14171D),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            if (_isOwner)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.white),
                title: const Text(
                  'Delete story',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  setState(() => _busy = true);
                  try {
                    await widget.repository.deleteStory(_story);
                    if (!mounted) return;
                    await _closeViewer();
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
              ),
            if (!_isOwner)
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Colors.white),
                title: const Text(
                  'Report story',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _reportStory();
                },
              ),
            if (!_isOwner)
              ListTile(
                leading: const Icon(Icons.block, color: Colors.white),
                title: const Text(
                  'Block this user',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Their stories and messages will be hidden.',
                  style: TextStyle(color: Color(0xFFB8BEC8)),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _blockStoryOwner();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reportStory() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D24),
        title: const Text(
          'Report story',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          maxLength: 160,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Why are you reporting this?',
            hintStyle: TextStyle(color: Color(0xFF9FA6B2)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await widget.repository.reportStory(
                _story,
                reason: controller.text,
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _blockStoryOwner() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block this user?'),
        content: const Text(
          'You will no longer see their stories or receive new messages from them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await widget.repository.blockStoryOwner(_story);
      if (mounted) await _closeViewer();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showInsightsSheet() async {
    await widget.repository.markRepliesRead(_story);
    final activity = await widget.repository.loadActivity(_story);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111216),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (context, controller) {
            return DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A5160),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Story activity',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const TabBar(
                    tabs: [
                      Tab(text: 'Views'),
                      Tab(text: 'Reactions'),
                      Tab(text: 'Replies'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _ActivityList(
                          controller: controller,
                          rows: activity.views
                              .map(
                                (entry) =>
                                    '${entry.viewerName} • ${_timeAgo(entry.createdAt)}',
                              )
                              .toList(),
                          emptyLabel: 'No views yet',
                        ),
                        _ActivityList(
                          controller: controller,
                          rows: activity.reactions
                              .map(
                                (entry) =>
                                    '${entry.emoji}  ${entry.senderName} • ${_timeAgo(entry.createdAt)}',
                              )
                              .toList(),
                          emptyLabel: 'No reactions yet',
                        ),
                        _ActivityList(
                          controller: controller,
                          rows: activity.replies
                              .map(
                                (entry) =>
                                    '${entry.senderName}: ${entry.message}',
                              )
                              .toList(),
                          emptyLabel: 'No replies yet',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({
    required this.controller,
    required this.rows,
    required this.emptyLabel,
  });

  final ScrollController controller;
  final List<String> rows;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Center(
        child: Text(
          emptyLabel,
          style: const TextStyle(color: Color(0xFF9FA6B2)),
        ),
      );
    }
    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.all(20),
      itemBuilder: (_, index) =>
          Text(rows[index], style: const TextStyle(color: Colors.white)),
      separatorBuilder: (_, _) => const Divider(color: Color(0xFF232834)),
      itemCount: rows.length,
    );
  }
}

class _ViewerReplyBar extends StatelessWidget {
  const _ViewerReplyBar({
    required this.controller,
    required this.onSend,
    required this.onHeart,
  });

  final TextEditingController controller;
  final Future<void> Function() onSend;
  final Future<void> Function() onHeart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Reply to story',
              hintStyle: const TextStyle(color: Color(0xFFB9BEC8)),
              filled: true,
              fillColor: const Color(0x22181A20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: Colors.white30),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: Colors.white30),
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onHeart,
          icon: const Icon(Icons.favorite_border, color: Colors.white),
        ),
        IconButton(
          onPressed: onSend,
          icon: const Icon(Icons.send, color: Colors.white),
        ),
      ],
    );
  }
}

class _OwnerActionsBar extends StatelessWidget {
  const _OwnerActionsBar({required this.story, required this.onInsights});

  final StoryItem story;
  final VoidCallback onInsights;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.white38),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onInsights,
      icon: const Icon(Icons.visibility_outlined, size: 16),
      label: Text(
        '${story.viewCount} views',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _YourStoryCard extends StatelessWidget {
  const _YourStoryCard({
    required this.group,
    required this.onTap,
    required this.onAddTap,
  });

  final StoryGroup? group;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final avatar = group?.ownerAvatarUrl ?? '';
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _StoryAvatar(imageUrl: avatar, seen: group?.isSeen ?? true),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: GestureDetector(
                    onTap: onAddTap,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: const Icon(Icons.add, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Your story',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({required this.group, required this.onTap});

  final StoryGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            _StoryAvatar(imageUrl: group.ownerAvatarUrl, seen: group.isSeen),
            const SizedBox(height: 8),
            Text(
              group.ownerName,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryAvatar extends StatelessWidget {
  const _StoryAvatar({required this.imageUrl, required this.seen});

  final String imageUrl;
  final bool seen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: seen
            ? const LinearGradient(
                colors: [Color(0xFF7C869A), Color(0xFF5A6270)],
              )
            : const LinearGradient(
                colors: [
                  Color(0xFFFFC700),
                  Color(0xFFFF4D8D),
                  Color(0xFF7A5CFF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black,
        ),
        child: CircleAvatar(
          backgroundColor: const Color(0xFF233146),
          backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          child: imageUrl.isEmpty
              ? const Icon(Icons.person, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}

class _ResolvedStoryProfile {
  const _ResolvedStoryProfile({
    required this.ownerType,
    required this.displayName,
    required this.avatarUrl,
  });

  final StoryOwnerType ownerType;
  final String displayName;
  final String avatarUrl;
}

String _displayNameFromData(
  Map<String, dynamic> data, {
  Map<String, dynamic>? fallback,
}) {
  for (final source in [data, ?fallback]) {
    for (final key in const [
      'displayName',
      'fullName',
      'name',
      'customerName',
      'companyPersonName',
      'companyName',
      'phoneNumber',
    ]) {
      final value = source[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
  }
  return 'Get Estimates';
}

String _fabricatorDisplayNameFromData(
  Map<String, dynamic> data, {
  Map<String, dynamic>? fallback,
}) {
  for (final source in [data, ?fallback]) {
    for (final key in const [
      'companyName',
      'businessName',
      'businessTitle',
      'shopName',
      'brandName',
      'tradingName',
      'displayName',
      'fullName',
      'name',
      'companyPersonName',
    ]) {
      final value = source[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
  }
  return 'Fabricator';
}

String _avatarUrlFromData(
  Map<String, dynamic> data, {
  Map<String, dynamic>? fallback,
}) {
  for (final source in [data, ?fallback]) {
    for (final key in const [
      'profileImageUrl',
      'profilePictureUrl',
      'profilePhotoUrl',
      'photoUrl',
      'photoURL',
      'profileImage',
      'avatarUrl',
      'imageUrl',
      'logoUrl',
      'companyLogoUrl',
      'businessLogoUrl',
    ]) {
      final value = source[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
  }
  return '';
}

String _firstNonEmpty(List<Object?> values) {
  for (final value in values) {
    final text = (value ?? '').toString().trim();
    if (text.isNotEmpty) return text;
  }
  return '';
}

String _normalizePhone(Object? value) {
  final text = (value ?? '').toString().trim();
  if (text.isEmpty) return '';
  final hasPlus = text.startsWith('+');
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  return hasPlus ? '+$digits' : digits;
}

String _normalizedRole(Map<String, dynamic> data) {
  final raw = data['role']?.toString().trim().toLowerCase() ?? '';
  if (raw == 'fabricator') return raw;
  return 'homeowner';
}

StoryOwnerType _ownerTypeFromString(String raw) {
  return raw == StoryOwnerType.fabricator.name
      ? StoryOwnerType.fabricator
      : StoryOwnerType.homeowner;
}

StoryMediaType _mediaTypeForSource(StoryComposerSource source) {
  switch (source) {
    case StoryComposerSource.cameraVideo:
    case StoryComposerSource.galleryVideo:
      return StoryMediaType.video;
    case StoryComposerSource.cameraPhoto:
    case StoryComposerSource.galleryImage:
      return StoryMediaType.image;
  }
}

StoryMediaType _mediaTypeFromString(String raw) {
  return raw == StoryMediaType.video.name
      ? StoryMediaType.video
      : StoryMediaType.image;
}

String _extensionForPath(String path) {
  final idx = path.lastIndexOf('.');
  if (idx < 0) {
    return '.jpg';
  }
  return path.substring(idx);
}

String _contentTypeForPath(String path, StoryMediaType mediaType) {
  if (mediaType == StoryMediaType.image) return 'image/jpeg';
  final extension = _extensionForPath(path).toLowerCase();
  return switch (extension) {
    '.mov' => 'video/quicktime',
    '.webm' => 'video/webm',
    '.m4v' => 'video/x-m4v',
    _ => 'video/mp4',
  };
}

String _stringValue(
  Map<String, dynamic> data,
  String key, {
  String fallback = '',
}) {
  final value = data[key]?.toString().trim() ?? '';
  return value.isEmpty ? fallback : value;
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _dateValue(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

String _timeAgo(DateTime? value) {
  if (value == null) return 'Now';
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}

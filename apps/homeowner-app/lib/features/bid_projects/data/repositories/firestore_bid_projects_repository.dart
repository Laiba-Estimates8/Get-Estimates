import 'dart:async';

import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FirestoreHomeownerBidProjectsRepository
    implements HomeownerBidProjectsRepositoryContract {
  FirestoreHomeownerBidProjectsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  static final FirestoreHomeownerBidProjectsRepository instance =
      FirestoreHomeownerBidProjectsRepository();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_PK');

  String _submittedLabel(DateTime? createdAt) {
    if (createdAt == null) return 'Submitted';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Submitted just now';
    if (diff.inHours < 1) return 'Submitted ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Submitted ${diff.inHours} hr ago';
    if (diff.inDays < 14) return 'Submitted ${diff.inDays} days ago';
    return 'Submitted on ${DateFormat.yMMMd().format(createdAt)}';
  }

  String _statusPillLabel(DateTime? createdAt) {
    if (createdAt == null) return 'New';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.MMMd().format(createdAt);
  }

  int _estimatedAmount(Map<String, dynamic> project) {
    final payload = project['estimatePayload'];
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final budget = map['budgetPkr'];
      if (budget is int) return budget;
      if (budget is num) return budget.round();
      final totalBudget = map['totalBudget'];
      if (totalBudget is int) return totalBudget;
      if (totalBudget is num) return totalBudget.round();
    }
    return homeownerBidInt(project['estimatedAmountByApp']);
  }

  HomeownerBidResponse _mapResponse(
    String responseDocId,
    Map<String, dynamic> map,
  ) {
    final vendorId = (map['vendorId'] ?? '').toString().trim();
    final vendorName = (map['vendorName'] ?? 'Fabricator').toString().trim();
    final companyName =
        (map['companyName'] ??
                map['businessName'] ??
                map['vendorCompany'] ??
                '')
            .toString()
            .trim();
    final avatarUrl =
        (map['photoUrl'] ??
                map['photoURL'] ??
                map['profileImageUrl'] ??
                map['profileImage'] ??
                map['avatarUrl'] ??
                map['imageUrl'] ??
                '')
            .toString()
            .trim();
    final customerBudget = homeownerBidInt(map['customerBudget']);
    final quote = homeownerBidInt(map['quotationAmount']);
    final differenceValue = map['differenceValue'] is num
        ? (map['differenceValue'] as num).round()
        : quote - customerBudget;
    final differencePercent = map['differencePercent'] is num
        ? (map['differencePercent'] as num).toDouble()
        : (customerBudget == 0
              ? 0.0
              : (differenceValue / customerBudget) * 100);
    final differenceColor = quote <= customerBudget
        ? const Color(0xFF00A63E)
        : const Color(0xFFC2410C);
    final createdAt = homeownerBidDateTime(map['createdAt']);
    final proposal = (map['proposalText'] ?? '').toString().trim();
    final verified =
        map['verifiedFabricator'] == true ||
        map['isVerified'] == true ||
        map['verified'] == true;
    return HomeownerBidResponse(
      responseDocId: responseDocId,
      quotationAmount: quote,
      vendorId: vendorId,
      bidderName: vendorName.isEmpty ? 'Fabricator' : vendorName,
      companyName: companyName.isEmpty ? '—' : companyName,
      avatarUrl: avatarUrl,
      customerBudget: customerBudget,
      quotedPriceLabel: 'PKR ${_pkrFormat.format(quote)}',
      customerBudgetLabel: 'PKR ${_pkrFormat.format(customerBudget)}',
      differenceValue: differenceValue,
      differencePercent: differencePercent,
      differenceText:
          '${_pkrFormat.format(differenceValue)} PKR (${differencePercent.toStringAsFixed(1)}%)',
      differenceColor: differenceColor,
      proposal: proposal.isEmpty
          ? 'No proposal description was provided.'
          : proposal,
      submittedText: _submittedLabel(createdAt),
      submittedShortText: _statusPillLabel(createdAt),
      showVerifiedBadge: verified,
      isRejected:
          (map['homeownerDecision'] ?? '').toString().trim().toLowerCase() ==
          'rejected',
      createdAt: createdAt,
      rawData: map,
    );
  }

  Future<void> _upsertVendorChatSummary({
    required String bidProjectId,
    required String vendorId,
    required String lastMessage,
    required String lastMessageType,
    required String lastSenderId,
  }) async {
    final projectSnap = await _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .get();
    final project = projectSnap.data();
    if (project == null) return;
    final projectTitle =
        (project['projectTitle'] ?? project['scope'] ?? 'Project')
            .toString()
            .trim();
    final homeownerId = (project['homeownerId'] ?? '').toString().trim();
    final homeownerName = (project['homeownerName'] ?? 'Customer')
        .toString()
        .trim();
    await _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .set({
          'bidProjectId': bidProjectId,
          'homeownerId': homeownerId,
          'homeownerName': homeownerName,
          'vendorId': vendorId,
          'projectTitle': projectTitle.isEmpty ? 'Project' : projectTitle,
          'lastMessage': lastMessage,
          'lastMessageType': lastMessageType,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': lastSenderId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  @override
  Stream<HomeownerBidProjectView?> watchBidProjectView(String bidProjectId) {
    late final StreamController<HomeownerBidProjectView?> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? projectSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? responsesSub;
    Map<String, dynamic>? latestProject;
    List<HomeownerBidResponse> latestResponses = const [];

    void emitCombined() {
      final projectData = latestProject;
      if (projectData == null) {
        controller.add(null);
        return;
      }
      controller.add(
        HomeownerBidProjectView(
          project: HomeownerBidProject(
            projectId: bidProjectId,
            homeownerId: (projectData['homeownerId'] ?? '').toString().trim(),
            scope: (projectData['scope'] ?? '').toString().trim(),
            projectTitle: (projectData['projectTitle'] ?? '').toString().trim(),
            designId: (projectData['designId'] ?? '').toString().trim(),
            estimatedAmountPkr: _estimatedAmount(projectData),
            status: (projectData['status'] ?? 'Live').toString().trim(),
            acceptedResponseId: (projectData['acceptedResponseId'] ?? '')
                .toString()
                .trim(),
            projectData: projectData,
          ),
          responses: latestResponses,
        ),
      );
    }

    controller = StreamController<HomeownerBidProjectView?>.broadcast(
      onListen: () {
        projectSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .snapshots()
            .listen((snapshot) {
              latestProject = snapshot.data();
              emitCombined();
            }, onError: controller.addError);
        responsesSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .collection('responses')
            .snapshots()
            .listen((snapshot) {
              latestResponses =
                  snapshot.docs
                      .map((doc) => _mapResponse(doc.id, doc.data()))
                      .toList()
                    ..sort((a, b) {
                      final aDate =
                          a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      final bDate =
                          b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      return bDate.compareTo(aDate);
                    });
              emitCombined();
            }, onError: controller.addError);
      },
      onCancel: () async {
        await projectSub?.cancel();
        await responsesSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> acceptBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    if (response.responseDocId.isEmpty || response.vendorId.isEmpty) {
      throw StateError('This bid cannot be accepted.');
    }
    await _firestore.runTransaction((transaction) async {
      final projectRef = _firestore
          .collection('bid_projects')
          .doc(bidProjectId);
      final responseRef = projectRef
          .collection('responses')
          .doc(response.responseDocId);
      final projectSnap = await transaction.get(projectRef);
      final responseSnap = await transaction.get(responseRef);
      if (!projectSnap.exists || !responseSnap.exists) {
        throw StateError('Project or response not found.');
      }
      final projectData = projectSnap.data() ?? const <String, dynamic>{};
      final acceptedResponseId = (projectData['acceptedResponseId'] ?? '')
          .toString()
          .trim();
      final status = (projectData['status'] ?? 'Live')
          .toString()
          .trim()
          .toLowerCase();
      if (status == 'closed' || status == 'cancelled') {
        throw StateError('This project is already closed.');
      }
      if (acceptedResponseId.isNotEmpty) {
        throw StateError('A bid was already accepted for this project.');
      }
      transaction.update(projectRef, {
        'status': 'Closed',
        'acceptedResponseId': response.responseDocId,
        'acceptedAt': FieldValue.serverTimestamp(),
        'acceptedVendorId': response.vendorId,
        'acceptedVendorName': response.bidderName,
        'acceptedCompanyName': response.companyName,
        'acceptedQuotationAmount': response.quotationAmount,
        'acceptedProposalText': response.proposal,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(responseRef, {
        'status': 'Accepted',
        'homeownerDecision': 'accepted',
        'homeownerDecisionAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<void> rejectBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    if (response.responseDocId.isEmpty) {
      throw StateError('This bid cannot be rejected.');
    }
    await _firestore.runTransaction((transaction) async {
      final projectRef = _firestore
          .collection('bid_projects')
          .doc(bidProjectId);
      final responseRef = projectRef
          .collection('responses')
          .doc(response.responseDocId);
      final projectSnap = await transaction.get(projectRef);
      final responseSnap = await transaction.get(responseRef);
      if (!projectSnap.exists || !responseSnap.exists) {
        throw StateError('Project or response not found.');
      }
      final projectData = projectSnap.data() ?? const <String, dynamic>{};
      final acceptedResponseId = (projectData['acceptedResponseId'] ?? '')
          .toString()
          .trim();
      final status = (projectData['status'] ?? 'Live')
          .toString()
          .trim()
          .toLowerCase();
      if (acceptedResponseId.isNotEmpty ||
          status == 'closed' ||
          status == 'cancelled') {
        throw StateError('This project is already closed.');
      }
      transaction.set(responseRef, {
        'status': 'Rejected',
        'homeownerDecision': 'rejected',
        'homeownerDecisionAt': FieldValue.serverTimestamp(),
        'homeownerDecisionVendorId': response.vendorId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  @override
  Stream<List<HomeownerBidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  }) {
    return _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => HomeownerBidChatMessage(
                  id: doc.id,
                  senderId: (doc.data()['senderId'] ?? '').toString().trim(),
                  text: (doc.data()['text'] ?? '').toString(),
                  messageType: (doc.data()['messageType'] ?? 'text')
                      .toString()
                      .trim(),
                  imageBase64: (doc.data()['imageBase64'] ?? '')
                      .toString()
                      .trim(),
                  createdAt: homeownerBidDateTime(doc.data()['createdAt']),
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> sendBidChatMessage({
    required String bidProjectId,
    required String vendorId,
    required String text,
    String messageType = 'text',
    String imageBase64 = '',
    String imageMime = '',
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Sign in to chat.');
    }
    if (text.trim().isEmpty && imageBase64.trim().isEmpty) {
      throw StateError('Message is empty.');
    }
    await _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .collection('messages')
        .add({
          'senderId': uid,
          'text': text,
          if (messageType != 'text') 'messageType': messageType,
          if (imageBase64.trim().isNotEmpty) 'imageBase64': imageBase64.trim(),
          if (imageMime.trim().isNotEmpty) 'imageMime': imageMime.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
    await _upsertVendorChatSummary(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      lastMessage: text.trim().isNotEmpty ? text.trim() : 'Photo',
      lastMessageType: messageType,
      lastSenderId: uid,
    );
  }
}

import 'dart:async';

import 'package:app/features/bid_projects/data/mappers/bid_project_listing_mapper.dart';
import 'package:app/features/bid_projects/data/models/bid_project_listing_record.dart';
import 'package:app/features/bid_projects/domain/policies/bid_project_access_policy.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/shared/config/fabricator_category_map.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

bool isFabricatorBidProjectOpen(Map<String, dynamic> data, DateTime now) {
  final accepted = (data['acceptedResponseId'] ?? '').toString().trim();
  if (accepted.isNotEmpty) return false;
  final status = (data['status'] ?? 'Live').toString().trim().toLowerCase();
  if (status == 'closed' || status == 'cancelled') return false;
  final expiresAt = data['expiresAt'];
  if (expiresAt is Timestamp && !expiresAt.toDate().isAfter(now)) return false;
  return true;
}

int fabricatorProjectCustomerBudget(Map<String, dynamic> data) {
  final raw = data['estimatePayload'];
  if (raw is Map) {
    final payload = Map<String, dynamic>.from(raw);
    final budgetPkr = payload['budgetPkr'];
    if (budgetPkr is int) return budgetPkr;
    if (budgetPkr is num) return budgetPkr.round();
    final totalBudget = payload['totalBudget'];
    if (totalBudget is int) return totalBudget;
    if (totalBudget is num) return totalBudget.round();
    final windowEstimates = payload['windowEstimates'];
    if (windowEstimates is List) {
      double sum = 0;
      for (final row in windowEstimates) {
        if (row is Map && row['total'] is num) {
          sum += (row['total'] as num).toDouble();
        }
      }
      if (sum > 0) return sum.round();
    }
  }
  return bidProjectsInt(data['estimatedAmountByApp']);
}

String fabricatorBidStatusFromProject({
  required Map<String, dynamic> project,
  required String responseDocId,
  required Map<String, dynamic> response,
}) {
  final accepted = (project['acceptedResponseId'] ?? '').toString().trim();
  final homeownerDecision = (response['homeownerDecision'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  if (accepted.isNotEmpty && accepted == responseDocId) {
    return 'Accepted';
  }
  if (homeownerDecision == 'rejected') {
    return 'Rejected';
  }
  if (accepted.isNotEmpty && accepted != responseDocId) {
    return 'Rejected';
  }
  return 'Pending';
}

class _FabricatorBidAccessProfile {
  const _FabricatorBidAccessProfile({
    required this.userData,
    required this.fabricatorData,
    required this.cityNormalized,
  });

  final Map<String, dynamic> userData;
  final Map<String, dynamic> fabricatorData;
  final String cityNormalized;
}

class FirestoreFabricatorBidProjectsRepository
    implements FabricatorBidProjectsRepositoryContract {
  FirestoreFabricatorBidProjectsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  @Deprecated(
    'Use dependency injection instead of the static repository instance.',
  )
  static final FirestoreFabricatorBidProjectsRepository instance =
      FirestoreFabricatorBidProjectsRepository();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_PK');

  String _formatPkr(int value) => 'PKR ${_pkrFormat.format(value)}';

  String _normalizeCity(String value) {
    return value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _cityFromData(Map<String, dynamic> data) {
    for (final key in const [
      'homeownerCityNormalized',
      'homeownerCity',
      'city',
      'location',
      'address',
    ]) {
      final value = (data[key] ?? '').toString().trim();
      if (value.isNotEmpty) {
        return key == 'homeownerCityNormalized' ? value : _normalizeCity(value);
      }
    }
    return '';
  }

  String _postedAgo(DateTime? createdAt) {
    if (createdAt == null) return '';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.yMMMd().format(createdAt);
  }

  String _daysLeftText(dynamic expiresAt) {
    final date = bidProjectsDateTime(expiresAt);
    if (date == null) return 'Open';
    final days = date.difference(DateTime.now()).inDays;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Last day';
    return '$days days left';
  }

  String _windowsLine(String scope, Map<String, dynamic> payload) {
    if (scope == 'windows') {
      final count = payload['panelCount'] ?? payload['windowCount'];
      if (count is num) return '${count.round()} windows';
    }
    return scope.isNotEmpty ? scope : 'Estimate';
  }

  String _sizeLine(Map<String, dynamic> payload) {
    final width = payload['width'] ?? payload['length'];
    final height = payload['height'];
    if (width != null && height != null) {
      return '$width × $height';
    }
    return '—';
  }

  String _quantityLine(String scope, Map<String, dynamic> payload) {
    if (scope == 'windows') {
      final count = payload['panelCount'] ?? payload['windowCount'];
      if (count is num) return '${count.round()} windows';
    }
    return '—';
  }

  List<String> _extraTags(Map<String, dynamic> payload) {
    final material = (payload['material'] ?? payload['materialLabel'])
        ?.toString()
        .trim();
    return material == null || material.isEmpty ? const [] : [material];
  }

  BidProjectListingRecord _mapListingRecord({
    required String projectId,
    required String vendorId,
    required Map<String, dynamic> projectData,
  }) {
    final scope = (projectData['scope'] ?? '').toString().trim();
    final payload = Map<String, dynamic>.from(
      (projectData['estimatePayload'] as Map?)?.cast<String, dynamic>() ??
          const {},
    );
    final title =
        ((projectData['projectTitle'] ?? '').toString().trim()).isNotEmpty
        ? (projectData['projectTitle'] ?? '').toString().trim()
        : (scope.isNotEmpty ? scope : 'Marketplace project');
    final budget = fabricatorProjectCustomerBudget(projectData);

    return BidProjectListingRecord(
      projectId: projectId,
      vendorId: vendorId,
      title: title,
      customerName: (projectData['homeownerName'] ?? 'Customer')
          .toString()
          .trim(),
      daysLeftText: _daysLeftText(projectData['expiresAt']),
      windowsText: _windowsLine(scope, payload),
      sizeText: _sizeLine(payload),
      tags: <String>[if (scope.isNotEmpty) scope, ..._extraTags(payload)],
      budgetText: budget > 0 ? _formatPkr(budget) : 'PKR —',
      customerBudgetPkr: budget,
      postedAgoText: _postedAgo(bidProjectsDateTime(projectData['createdAt'])),
    );
  }

  Future<Map<String, dynamic>> _projectData(String projectId) async {
    final snap = await _firestore
        .collection('bid_projects')
        .doc(projectId)
        .get();
    final data = snap.data();
    if (data == null) {
      throw StateError('Project not found.');
    }
    return data;
  }

  Future<Map<String, dynamic>> _userDoc(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    return snap.data() ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _fabricatorDoc(String uid) async {
    final snap = await _firestore.collection('fabricators').doc(uid).get();
    return snap.data() ?? const <String, dynamic>{};
  }

  Future<_FabricatorBidAccessProfile> _loadAccessProfile(String uid) async {
    final userData = await _userDoc(uid);
    final fabricatorData = await _fabricatorDoc(uid);
    final cityNormalized = _cityFromData(userData).isNotEmpty
        ? _cityFromData(userData)
        : _cityFromData(fabricatorData);
    return _FabricatorBidAccessProfile(
      userData: userData,
      fabricatorData: fabricatorData,
      cityNormalized: cityNormalized,
    );
  }

  Future<String> _projectCityNormalized(
    Map<String, dynamic> projectData, {
    Map<String, String>? cache,
  }) async {
    final projectCity = _cityFromData(projectData);
    if (projectCity.isNotEmpty) {
      return projectCity;
    }

    final homeownerId = (projectData['homeownerId'] ?? '').toString().trim();
    if (homeownerId.isEmpty) {
      return '';
    }

    if (cache != null && cache.containsKey(homeownerId)) {
      return cache[homeownerId] ?? '';
    }

    final homeownerData = await _userDoc(homeownerId);
    final cityNormalized = _cityFromData(homeownerData);
    cache?[homeownerId] = cityNormalized;
    return cityNormalized;
  }

  Future<bool> _vendorMatchesProjectCity({
    required String vendorCityNormalized,
    required Map<String, dynamic> projectData,
    Map<String, String>? cache,
  }) async {
    if (vendorCityNormalized.isEmpty) {
      return false;
    }
    final projectCityNormalized = await _projectCityNormalized(
      projectData,
      cache: cache,
    );
    if (projectCityNormalized.isEmpty) {
      return false;
    }
    return vendorCityNormalized == projectCityNormalized;
  }

  Future<void> _ensureVendorCanAccessProject({
    required String vendorUid,
    required Map<String, dynamic> projectData,
  }) async {
    final accessProfile = await _loadAccessProfile(vendorUid);
    if (!_vendorMatchesAllowedTaxonomy(
      userData: accessProfile.userData,
      projectData: projectData,
    )) {
      throw StateError('This project is not available for your trade.');
    }
    final matchesCity = await _vendorMatchesProjectCity(
      vendorCityNormalized: accessProfile.cityNormalized,
      projectData: projectData,
    );
    if (!matchesCity) {
      throw StateError('This project is only available in your city.');
    }
  }

  String _tradeTypeFromLegacyCategoryId(String categoryId) {
    final code = FabricatorCategoryMap.workCategoryCodeForEstimateContext(
      scope: categoryId,
      categoryId: categoryId,
    );
    return FabricatorCategoryMap.tradeTypeForWorkCategoryCode(code);
  }

  String _normalizedTradeTypeFromData(Map<String, dynamic> data) {
    final fabricatedWorkCategoryCode =
        (data['fabricatedWorkCategoryCode'] ?? data['workCategoryCode'] ?? '')
            .toString()
            .trim();
    final fabricatedCategoryTrade =
        FabricatorCategoryMap.tradeTypeForWorkCategoryCode(
          fabricatedWorkCategoryCode,
        );
    if (fabricatedCategoryTrade.isNotEmpty) {
      return fabricatedCategoryTrade;
    }
    final fabricatorType = (data['fabricatorType'] ?? '').toString().trim();
    if (fabricatorType == 'iron_steel' ||
        fabricatorType == 'aluminum_upvc' ||
        fabricatorType == 'wood' ||
        fabricatorType == 'ceilings') {
      return fabricatorType;
    }
    final categoryId = (data['categoryId'] ?? '').toString().trim();
    final scope = (data['scope'] ?? '').toString().trim();
    final estimatePayload = Map<String, dynamic>.from(
      (data['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final flowLabel = (estimatePayload['flowLabel'] ?? '').toString().trim();
    final resolvedCode =
        FabricatorCategoryMap.workCategoryCodeForEstimateContext(
          scope: scope,
          flowLabel: flowLabel,
          categoryId: categoryId,
        );
    final resolvedTradeType =
        FabricatorCategoryMap.tradeTypeForWorkCategoryCode(resolvedCode);
    if (resolvedTradeType.isNotEmpty) {
      return resolvedTradeType;
    }
    return _tradeTypeFromLegacyCategoryId(
      categoryId.isNotEmpty ? categoryId : scope,
    );
  }

  bool _vendorMatchesAllowedTaxonomy({
    required Map<String, dynamic> userData,
    required Map<String, dynamic> projectData,
  }) {
    final vendorTrade = _normalizedTradeTypeFromData(userData);
    final projectTrade = _normalizedTradeTypeFromData(projectData);
    if (vendorTrade.isEmpty || projectTrade.isEmpty) {
      return false;
    }
    return vendorTrade == projectTrade;
  }

  Future<FabricatorBidProjectResponse?> _loadExistingResponse({
    required String projectId,
    required String vendorUid,
  }) async {
    final direct = await _firestore
        .collection('bid_projects')
        .doc(projectId)
        .collection('responses')
        .doc(vendorUid)
        .get();
    if (direct.exists) {
      final data = direct.data();
      if (data != null) {
        return _mapResponse(direct.id, data);
      }
    }
    final query = await _firestore
        .collection('bid_projects')
        .doc(projectId)
        .collection('responses')
        .where('vendorId', isEqualTo: vendorUid)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    final doc = query.docs.first;
    return _mapResponse(doc.id, doc.data());
  }

  FabricatorBidProjectResponse _mapResponse(
    String responseDocId,
    Map<String, dynamic> data,
  ) {
    return FabricatorBidProjectResponse(
      responseDocId: responseDocId,
      vendorId: (data['vendorId'] ?? '').toString().trim(),
      vendorName: (data['vendorName'] ?? 'Fabricator').toString().trim(),
      companyName:
          (data['companyName'] ??
                  data['businessName'] ??
                  data['vendorCompany'] ??
                  '—')
              .toString()
              .trim(),
      quotationAmount: bidProjectsInt(data['quotationAmount']),
      customerBudget: bidProjectsInt(data['customerBudget']),
      differenceValue: bidProjectsInt(data['differenceValue']),
      differencePercent: (data['differencePercent'] is num)
          ? (data['differencePercent'] as num).toDouble()
          : 0,
      proposalText: (data['proposalText'] ?? '').toString().trim(),
      status: (data['status'] ?? 'Submitted').toString().trim(),
      createdAt: bidProjectsDateTime(data['createdAt']),
      updatedAt: bidProjectsDateTime(data['updatedAt']),
      homeownerDecision: (data['homeownerDecision'] ?? '').toString().trim(),
    );
  }

  Future<void> _upsertVendorChatSummary({
    required String bidProjectId,
    required String vendorId,
    required String lastMessage,
    required String lastMessageType,
    required String lastSenderId,
  }) async {
    final project = await _projectData(bidProjectId);
    final title = (project['projectTitle'] ?? project['scope'] ?? 'Project')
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
          'homeownerName': homeownerName.isEmpty ? 'Customer' : homeownerName,
          'vendorId': vendorId,
          'projectTitle': title.isEmpty ? 'Project' : title,
          'lastMessage': lastMessage,
          'lastMessageType': lastMessageType,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': lastSenderId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  @override
  Stream<List<FabricatorBidProjectListing>> watchOpenBidListings() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorBidProjectListing>[]);
      }
      return Stream.fromFuture(_loadAccessProfile(user.uid)).asyncExpand((
        accessProfile,
      ) {
        if (accessProfile.cityNormalized.isEmpty) {
          return Stream.value(const <FabricatorBidProjectListing>[]);
        }
        return _firestore
            .collection('bid_projects')
            .where(
              'homeownerCityNormalized',
              isEqualTo: accessProfile.cityNormalized,
            )
            .orderBy('createdAt', descending: true)
            .limit(40)
            .snapshots()
            .asyncMap((snapshot) async {
              final now = DateTime.now();
              final listings = <FabricatorBidProjectListing>[];
              final homeownerCityCache = <String, String>{};
              for (final doc in snapshot.docs) {
                final data = doc.data();
                if ((data['source'] ?? '').toString().trim() ==
                    'fabricator_app') {
                  continue;
                }
                final homeownerId = (data['homeownerId'] ?? '')
                    .toString()
                    .trim();
                if (homeownerId == user.uid) continue;
                if (!isFabricatorBidProjectOpen(data, now)) continue;
                if (!_vendorMatchesAllowedTaxonomy(
                  userData: accessProfile.userData,
                  projectData: data,
                )) {
                  continue;
                }
                if (!await _vendorMatchesProjectCity(
                  vendorCityNormalized: accessProfile.cityNormalized,
                  projectData: data,
                  cache: homeownerCityCache,
                )) {
                  continue;
                }
                if (await _loadExistingResponse(
                      projectId: doc.id,
                      vendorUid: user.uid,
                    ) !=
                    null) {
                  continue;
                }
                listings.add(
                  _mapListingRecord(
                    projectId: doc.id,
                    vendorId: user.uid,
                    projectData: data,
                  ).toDomain(),
                );
              }
              return listings;
            });
      });
    });
  }

  @override
  Future<FabricatorBidProjectContext> loadBidProjectContext(
    String projectId,
  ) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Please sign in first.');
    }
    final data = await _projectData(projectId);
    await _ensureVendorCanAccessProject(vendorUid: uid, projectData: data);
    final scope = (data['scope'] ?? '').toString().trim();
    final payload = Map<String, dynamic>.from(
      (data['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final title = ((data['projectTitle'] ?? '').toString().trim()).isNotEmpty
        ? (data['projectTitle'] ?? '').toString().trim()
        : (scope.isNotEmpty ? scope : 'Project');
    final material = (payload['material'] ?? payload['materialLabel'])
        ?.toString()
        .trim();
    return FabricatorBidProjectContext(
      projectId: projectId,
      projectTitle: title,
      customerName: ((data['homeownerName'] ?? '').toString().trim()).isEmpty
          ? '—'
          : (data['homeownerName'] ?? '').toString().trim(),
      windowsText: _windowsLine(scope, payload),
      sizeText: _sizeLine(payload),
      quantityText: _quantityLine(scope, payload),
      frameSpec: (payload['frameColor'] ?? payload['frame'] ?? '—').toString(),
      openableSpec: (payload['openableType'] ?? payload['openable'] ?? '—')
          .toString(),
      materialSpec: material == null || material.isEmpty
          ? '—'
          : material.toString(),
      customerBudgetPkr: fabricatorProjectCustomerBudget(data),
      projectData: data,
      existingResponse: await _loadExistingResponse(
        projectId: projectId,
        vendorUid: uid,
      ),
    );
  }

  @override
  Future<void> submitBid({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Please sign in first.');
    }
    if (quotationAmount <= 0) {
      throw StateError('Please enter a valid quoted price.');
    }
    if (proposalText.trim().isEmpty) {
      throw StateError('Proposal description is required.');
    }
    final existing = await _loadExistingResponse(
      projectId: projectId,
      vendorUid: uid,
    );
    if (existing != null) {
      throw StateError('You already submitted a bid for this project.');
    }
    final projectData = await _projectData(projectId);
    await _ensureVendorCanAccessProject(
      vendorUid: uid,
      projectData: projectData,
    );
    final userData = await _userDoc(uid);
    final fabricatorData = await _fabricatorDoc(uid);
    final vendorName =
        ((userData['fullName'] ??
                    userData['name'] ??
                    fabricatorData['fullName'] ??
                    fabricatorData['name'] ??
                    'Fabricator')
                .toString()
                .trim())
            .isEmpty
        ? 'Fabricator'
        : (userData['fullName'] ??
                  userData['name'] ??
                  fabricatorData['fullName'] ??
                  fabricatorData['name'] ??
                  'Fabricator')
              .toString()
              .trim();
    final companyName =
        (fabricatorData['companyName'] ??
                fabricatorData['businessName'] ??
                fabricatorData['companyPersonName'] ??
                '')
            .toString()
            .trim();
    final differenceValue = quotationAmount - customerBudget;
    final differencePercent = customerBudget == 0
        ? 0
        : (differenceValue / customerBudget) * 100;
    await _firestore
        .collection('bid_projects')
        .doc(projectId)
        .collection('responses')
        .doc(uid)
        .set({
          'vendorId': uid,
          'vendorName': vendorName,
          'companyName': companyName,
          'quotationAmount': quotationAmount,
          'customerBudget': customerBudget,
          'differenceValue': differenceValue,
          'differencePercent': differencePercent,
          'proposalText': proposalText.trim(),
          'status': 'Submitted',
          'homeownerDecision': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'source': 'fabricator_app',
        }, SetOptions(merge: false));
    await _upsertVendorChatSummary(
      bidProjectId: projectId,
      vendorId: uid,
      lastMessage: 'Bid submitted: ${_formatPkr(quotationAmount)}',
      lastMessageType: 'system_bid',
      lastSenderId: uid,
    );
  }

  @override
  Stream<List<FabricatorSubmittedBidProject>> watchMySubmittedBids() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorSubmittedBidProject>[]);
      }
      return _firestore
          .collectionGroup('responses')
          .where('vendorId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .asyncMap((snapshot) async {
            final latestByProject = <String, FabricatorBidProjectResponse>{};
            final projectById = <String, Map<String, dynamic>>{};
            final homeownerCityCache = <String, String>{};
            final accessProfile = await _loadAccessProfile(user.uid);
            for (final doc in snapshot.docs) {
              final projectRef = doc.reference.parent.parent;
              if (projectRef == null) {
                continue;
              }
              final projectId = projectRef.id;
              final response = _mapResponse(doc.id, doc.data());
              if (response.vendorId != user.uid) continue;
              final projectData = await _projectData(projectId);
              if ((projectData['source'] ?? '').toString().trim() ==
                  'fabricator_app') {
                continue;
              }
              if (!_vendorMatchesAllowedTaxonomy(
                userData: accessProfile.userData,
                projectData: projectData,
              )) {
                continue;
              }
              if (!await _vendorMatchesProjectCity(
                vendorCityNormalized: accessProfile.cityNormalized,
                projectData: projectData,
                cache: homeownerCityCache,
              )) {
                continue;
              }
              projectById[projectId] = projectData;
              final previous = latestByProject[projectId];
              if (previous == null) {
                latestByProject[projectId] = response;
                continue;
              }
              final currentDate = response.createdAt;
              final previousDate = previous.createdAt;
              if (currentDate != null &&
                  (previousDate == null || currentDate.isAfter(previousDate))) {
                latestByProject[projectId] = response;
              }
            }
            final cards = <FabricatorSubmittedBidProject>[];
            for (final entry in latestByProject.entries) {
              try {
                final project =
                    projectById[entry.key] ?? await _projectData(entry.key);
                final response = entry.value;
                final scope = (project['scope'] ?? '').toString().trim();
                final payload = Map<String, dynamic>.from(
                  (project['estimatePayload'] as Map?)
                          ?.cast<String, dynamic>() ??
                      const {},
                );
                final title =
                    ((project['projectTitle'] ?? '').toString().trim())
                        .isNotEmpty
                    ? (project['projectTitle'] ?? '').toString().trim()
                    : (scope.isNotEmpty ? scope : 'Project');
                final budget = fabricatorProjectCustomerBudget(project);
                final quotation = response.quotationAmount;
                cards.add(
                  FabricatorSubmittedBidProject(
                    bidProjectId: entry.key,
                    title: title,
                    status: fabricatorBidStatusFromProject(
                      project: project,
                      responseDocId: response.responseDocId,
                      response: {
                        'homeownerDecision': response.homeownerDecision,
                        'createdAt': response.createdAt == null
                            ? null
                            : Timestamp.fromDate(response.createdAt!),
                      },
                    ),
                    location:
                        ((project['homeownerName'] ?? '').toString().trim())
                            .isEmpty
                        ? 'Customer'
                        : (project['homeownerName'] ?? '').toString().trim(),
                    customerName:
                        ((project['homeownerName'] ?? '').toString().trim())
                            .isEmpty
                        ? 'Customer'
                        : (project['homeownerName'] ?? '').toString().trim(),
                    windowsText: _windowsLine(scope, payload),
                    sizeText: _sizeLine(payload),
                    tags: <String>[
                      if (scope.isNotEmpty) scope,
                      ..._extraTags(payload),
                    ],
                    budgetText: budget > 0 ? _formatPkr(budget) : 'PKR —',
                    estimatesText: quotation > 0
                        ? 'Your quote: ${_formatPkr(quotation)}'
                        : 'Bid submitted',
                    dateText: _postedAgo(
                      bidProjectsDateTime(project['createdAt']),
                    ),
                    postedAgoText: _postedAgo(response.createdAt),
                    customerBudgetPkr: budget,
                    submittedAt: response.createdAt,
                  ),
                );
              } catch (error) {
                debugPrint('[BidProjects] watchMySubmittedBids: $error');
              }
            }
            cards.sort((a, b) {
              final aTime =
                  a.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bTime =
                  b.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bTime.compareTo(aTime);
            });
            return cards;
          });
    });
  }

  @override
  Stream<List<FabricatorBidThreadSummary>> watchBidThreads() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorBidThreadSummary>[]);
      }
      return _firestore
          .collectionGroup('vendor_chats')
          .where('vendorId', isEqualTo: user.uid)
          .snapshots()
          .map((snapshot) {
            final threads =
                snapshot.docs
                    .map((doc) {
                      final data = doc.data();
                      final projectTitle = (data['projectTitle'] ?? 'Project')
                          .toString()
                          .trim();
                      final preview = (data['lastMessage'] ?? '')
                          .toString()
                          .trim();
                      return FabricatorBidThreadSummary(
                        bidProjectId: (data['bidProjectId'] ?? '')
                            .toString()
                            .trim(),
                        vendorId: (data['vendorId'] ?? '').toString().trim(),
                        homeownerId: (data['homeownerId'] ?? '')
                            .toString()
                            .trim(),
                        projectTitle: projectTitle.isEmpty
                            ? 'Project'
                            : projectTitle,
                        peerTitle: (data['homeownerName'] ?? 'Customer')
                            .toString()
                            .trim(),
                        preview: preview.isEmpty
                            ? 'Tap to open conversation'
                            : preview,
                        lastMessageType: (data['lastMessageType'] ?? 'text')
                            .toString()
                            .trim(),
                        lastMessageAt: bidProjectsDateTime(
                          data['lastMessageAt'] ?? data['updatedAt'],
                        ),
                        lastSenderId: (data['lastSenderId'] ?? '')
                            .toString()
                            .trim(),
                      );
                    })
                    .where((thread) => thread.bidProjectId.isNotEmpty)
                    .toList()
                  ..sort((a, b) {
                    final aTime =
                        a.lastMessageAt ??
                        DateTime.fromMillisecondsSinceEpoch(0);
                    final bTime =
                        b.lastMessageAt ??
                        DateTime.fromMillisecondsSinceEpoch(0);
                    return bTime.compareTo(aTime);
                  });
            return threads;
          });
    });
  }

  @override
  Future<FabricatorBidChatAccess> loadBidChatAccess({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    final normalizedVendorId = vendorId.trim();
    final normalizedProjectId = bidProjectId.trim();

    if (uid.isEmpty ||
        normalizedProjectId.isEmpty ||
        normalizedVendorId.isEmpty ||
        normalizedVendorId != uid) {
      return resolveBidChatAccess(
        currentUserId: uid,
        bidProjectId: bidProjectId,
        vendorId: vendorId,
        peerTitle: peerTitle,
      );
    }

    final userData = await _userDoc(uid);
    return resolveBidChatAccess(
      currentUserId: uid,
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      peerTitle: peerTitle,
      userData: userData,
    );
  }

  @override
  Stream<List<BidChatMessage>> watchBidChatMessages({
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
                (doc) => BidChatMessage(
                  id: doc.id,
                  senderId: (doc.data()['senderId'] ?? '').toString().trim(),
                  text: (doc.data()['text'] ?? '').toString(),
                  messageType: (doc.data()['messageType'] ?? 'text')
                      .toString()
                      .trim(),
                  imageBase64: (doc.data()['imageBase64'] ?? '')
                      .toString()
                      .trim(),
                  createdAt: bidProjectsDateTime(doc.data()['createdAt']),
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

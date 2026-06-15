import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/home_owner/user_purchased_assets_store.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/home_owner/saved_estimate_navigation.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Primary tab on [HomeOwnerEstimatesPage] (saved estimates, wishlist, assets).
enum _EstimatesPrimaryTab { estimates, designs, assets }

class HomeOwnerEstimatesPage extends StatefulWidget {
  const HomeOwnerEstimatesPage({super.key, this.highlightEstimateId});

  /// Firestore doc id, `designId`, or `{uid}_{designId}` from notification routing.
  final String? highlightEstimateId;

  @override
  State<HomeOwnerEstimatesPage> createState() => _HomeOwnerEstimatesPageState();
}

Map<String, dynamic> _savedEstimateEntryToDetailDoc(SavedEstimateEntry e) {
  final id = e.designId.toLowerCase();
  final flow = (e.flowLabel ?? '').toLowerCase();
  if (id.contains('main-gate') ||
      flow.contains('main gate') ||
      flow.contains('main-gate')) {
    return {
      'title': e.title,
      'type': e.flowLabel ?? 'Main Gate',
      'lengthText': e.lengthText ?? '0',
      'heightText': e.heightText ?? '0',
      'pillarOption': e.pillarOption ?? 'Without MS Pillar',
      'designId': e.designId,
      'folderIconId': e.folderIconId ?? EstimateFolderIcons.defaultId,
      if (e.previewImageAsset != null && e.previewImageAsset!.trim().isNotEmpty)
        'previewImageAsset': e.previewImageAsset,
      if (e.productId != null && e.productId!.trim().isNotEmpty)
        'productId': e.productId,
      if (e.materialPricePerSqft != null)
        'materialPricePerSqft': e.materialPricePerSqft,
    };
  }
  if (id.contains('ceilings-estimate') || flow.contains('ceiling')) {
    return {
      'title': e.title,
      'type': e.flowLabel ?? 'Ceilings',
      'lengthText': e.lengthText ?? '0',
      'heightText': e.heightText ?? '0',
      'designId': e.designId,
      'folderIconId': e.folderIconId ?? EstimateFolderIcons.defaultId,
      if (e.previewImageAsset != null && e.previewImageAsset!.trim().isNotEmpty)
        'previewImageAsset': e.previewImageAsset,
      if (e.productId != null && e.productId!.trim().isNotEmpty)
        'productId': e.productId,
      if (e.materialPricePerSqft != null)
        'materialPricePerSqft': e.materialPricePerSqft,
    };
  }
  return {
    'title': e.title,
    'type': e.flowLabel ?? 'Railings & Grills',
    'lengthText': e.lengthText ?? '0',
    'heightText': e.heightText ?? '0',
    'designId': e.designId,
    'folderIconId': e.folderIconId ?? EstimateFolderIcons.defaultId,
    if (e.previewImageAsset != null && e.previewImageAsset!.trim().isNotEmpty)
      'previewImageAsset': e.previewImageAsset,
    if (e.productId != null && e.productId!.trim().isNotEmpty)
      'productId': e.productId,
    if (e.materialPricePerSqft != null)
      'materialPricePerSqft': e.materialPricePerSqft,
  };
}

class _HomeOwnerEstimatesPageState extends State<HomeOwnerEstimatesPage> {
  _EstimatesPrimaryTab _tab = _EstimatesPrimaryTab.estimates;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final ScrollController _estimatesScrollController = ScrollController();
  int? _pulseRowIndex;
  String? _scheduledHighlightScrollFor;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  /// Survives tab switches within the same app session (see [HomeOwnerMainShell]
  /// [IndexedStack]) so the list does not flash a spinner while Firestore catches up.
  static List<QueryDocumentSnapshot<Object?>>? _sessionFirestoreCache;
  static String? _sessionFirestoreCacheUid;

  /// One-shot [.get] runs in parallel with [snapshots] so we do not sit forever on
  /// a stalled listener (Android/FlutterFire edge cases).
  String? _savedEstOneShotUid;
  QuerySnapshot? _savedEstOneShot;
  Object? _savedEstOneShotError;
  bool _savedEstOneShotComplete = false;

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  void _onPurchasedAssetsChanged() {
    if (mounted) setState(() {});
  }

  bool _rowMatchesHighlight(
    String highlightRaw,
    String designId,
    String? firestoreDocId,
    String? uid,
  ) {
    final h = highlightRaw.trim();
    if (h.isEmpty) return false;
    if (firestoreDocId != null && firestoreDocId == h) return true;
    if (designId == h) return true;
    if (uid != null && '${uid}_$designId' == h) return true;
    return false;
  }

  void _scheduleHighlightScrollForList({
    required ResponsivePageData data,
    required int matchingIndex,
    required int itemCount,
    required String highlightKey,
  }) {
    if (matchingIndex < 0 || itemCount <= 0) return;
    if (_scheduledHighlightScrollFor == highlightKey) return;
    _scheduledHighlightScrollFor = highlightKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void scrollAndPulse() {
        if (!_estimatesScrollController.hasClients) return;
        final sep = data.sy(12);
        final itemExtent = data.sy(92).clamp(82.0, 108.0) + sep;
        final clampedIndex = matchingIndex.clamp(0, itemCount - 1);
        final target = (clampedIndex * itemExtent).clamp(
          0.0,
          _estimatesScrollController.position.maxScrollExtent,
        );
        _estimatesScrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
        setState(() => _pulseRowIndex = clampedIndex);
      }

      if (_estimatesScrollController.hasClients) {
        scrollAndPulse();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) scrollAndPulse();
        });
      }
    });
  }

  void _rememberFirestoreDocs(
    String uid,
    List<QueryDocumentSnapshot<Object?>> docs,
  ) {
    _sessionFirestoreCacheUid = uid;
    _sessionFirestoreCache = List<QueryDocumentSnapshot<Object?>>.from(docs);
  }

  @override
  void initState() {
    super.initState();
    DesignWishlist.instance.savedDesignsListenable.addListener(
      _onWishlistChanged,
    );
    PurchasedAssetsStore.instance.assetsListenable.addListener(
      _onPurchasedAssetsChanged,
    );
    SavedEstimatesStore.instance.clearGlow();
  }

  @override
  void didUpdateWidget(covariant HomeOwnerEstimatesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightEstimateId != oldWidget.highlightEstimateId) {
      _scheduledHighlightScrollFor = null;
      _pulseRowIndex = null;
    }
  }

  @override
  void dispose() {
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _onWishlistChanged,
    );
    PurchasedAssetsStore.instance.assetsListenable.removeListener(
      _onPurchasedAssetsChanged,
    );
    _searchController.dispose();
    _estimatesScrollController.dispose();
    super.dispose();
  }

  void _selectTab(_EstimatesPrimaryTab tab) {
    setState(() {
      _tab = tab;
      if (tab != _EstimatesPrimaryTab.estimates) {
        _pulseRowIndex = null;
        _scheduledHighlightScrollFor = null;
      }
    });
  }

  String get _topBarTitle => switch (_tab) {
    _EstimatesPrimaryTab.estimates => 'My Estimates',
    _EstimatesPrimaryTab.designs => 'My Designs',
    _EstimatesPrimaryTab.assets => 'My Assets',
  };

  String get _searchFieldHint => switch (_tab) {
    _EstimatesPrimaryTab.estimates => 'Search estimates...',
    _EstimatesPrimaryTab.designs => 'Search designs...',
    _EstimatesPrimaryTab.assets => 'Search assets...',
  };

  Widget _segmentTab(
    ResponsivePageData data,
    String label,
    _EstimatesPrimaryTab value,
  ) {
    final selected = _tab == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        height: data.sy(42).clamp(38.0, 44.0),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(12)),
          onTap: () => _selectTab(value),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(4)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : (isDark
                              ? AppColors.darkText
                              : const Color(0xFF0A0A0A)),
                    fontSize: data.sp(13).clamp(11.0, 13.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        final contentWidth = (data.width * 0.92).clamp(320.0, 860.0);
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );
        final shellNavPad = data.homeOwnerShellNavOverlayHeight(context);
        final cardSurface = isDark ? AppColors.darkSurface : Colors.white;
        final elevatedSurface = isDark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFE8E8E8);
        final fieldBorder = isDark
            ? AppColors.darkBorder
            : const Color(0xFFD7D7D7);
        final bodyText = isDark ? AppColors.darkText : const Color(0xFF3E3E3E);
        final mutedText = isDark
            ? AppColors.darkMutedText
            : const Color(0xFF8C95A3);
        final normalizedQuery = _searchQuery.trim().toLowerCase();
        final wishlistDesigns = DesignWishlist
            .instance
            .savedDesignsListenable
            .value
            .entries
            .map(
              (e) => _DesignData(
                designId: e.key,
                title: e.value.title,
                previewImageUrl: e.value.previewImageUrl,
                productId: e.value.productId,
              ),
            )
            .toList();
        final filteredDesigns = wishlistDesigns
            .where((item) => item.title.toLowerCase().contains(normalizedQuery))
            .toList();
        final purchasedAssets = PurchasedAssetsStore
            .instance
            .assetsListenable
            .value
            .values
            .map(
              (asset) => _AssetData(
                productId: asset.productId,
                title: asset.title,
                subtitle: asset.subtitle,
                previewImageUrl: asset.previewImageUrl,
                purchasedAtMs: asset.purchasedAtMs ?? 0,
                remainingLabel: purchasedAssetTerm2RemainingLabel(asset),
              ),
            )
            .toList()
          ..sort((a, b) => b.purchasedAtMs.compareTo(a.purchasedAtMs));
        final filteredAssets = purchasedAssets
            .where(
              (item) =>
                  item.title.toLowerCase().contains(normalizedQuery) ||
                  item.subtitle.toLowerCase().contains(normalizedQuery) ||
                  (item.remainingLabel ?? '')
                      .toLowerCase()
                      .contains(normalizedQuery),
            )
            .toList();
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                0,
                data.sy(59),
                0,
                0,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                    child: _buildTopBar(context, data),
                  ),
                  SizedBox(height: data.sy(16)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                    child: Container(
                      decoration: BoxDecoration(
                        color: elevatedSurface,
                        borderRadius: BorderRadius.circular(data.sr(14)),
                      ),
                      padding: EdgeInsets.all(data.sr(3)),
                      child: Row(
                        children: [
                          _segmentTab(
                            data,
                            'My Estimates',
                            _EstimatesPrimaryTab.estimates,
                          ),
                          _segmentTab(
                            data,
                            'My Designs',
                            _EstimatesPrimaryTab.designs,
                          ),
                          _segmentTab(
                            data,
                            'My Assets',
                            _EstimatesPrimaryTab.assets,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(10)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                    child: Container(
                      height: data.sy(49).clamp(46.0, 52.0),
                      decoration: BoxDecoration(
                        color: cardSurface,
                        borderRadius: BorderRadius.circular(data.sr(41)),
                        border: Border.all(
                          color: isDark ? Colors.transparent : fieldBorder,
                        ),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: mutedText,
                            size: data.sr(20),
                          ),
                          SizedBox(width: data.sx(6)),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _searchQuery = value),
                              decoration: InputDecoration(
                                hintText: _searchFieldHint,
                                hintStyle: TextStyle(
                                  color: mutedText,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              style: TextStyle(
                                color: bodyText,
                                fontSize: data.sp(14).clamp(12.0, 14.0),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.tune_rounded,
                            color: mutedText,
                            size: data.sr(18),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(14)),
                  Expanded(
                    child: switch (_tab) {
                      _EstimatesPrimaryTab.assets =>
                        filteredAssets.isEmpty
                            ? _EmptyState(
                                data: data,
                                message: normalizedQuery.isEmpty
                                    ? 'No saved assets yet'
                                    : 'No matching results',
                              )
                            : _AssetsGrid(
                                data: data,
                                items: filteredAssets,
                                bottomInset: shellNavPad,
                              ),
                      _EstimatesPrimaryTab.designs =>
                        filteredDesigns.isEmpty
                            ? _EmptyState(data: data)
                            : _DesignsGrid(
                                data: data,
                                items: filteredDesigns,
                                bottomInset: shellNavPad,
                              ),
                      _EstimatesPrimaryTab.estimates => StreamBuilder<User?>(
                        stream: FirebaseAuth.instance.authStateChanges(),
                        initialData: FirebaseAuth.instance.currentUser,
                        builder: (context, authSnap) {
                          if (authSnap.hasError) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: data.sx(24),
                                ),
                                child: Text(
                                  'Could not verify sign-in.\n'
                                  '${kDebugMode ? authSnap.error : ''}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: mutedText,
                                    fontSize: data.sp(14).clamp(12.0, 14.0),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (authSnap.connectionState ==
                                  ConnectionState.waiting &&
                              authSnap.data == null &&
                              FirebaseAuth.instance.currentUser == null) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF4C8F70),
                              ),
                            );
                          }
                          final uid =
                              authSnap.data?.uid ??
                              FirebaseAuth.instance.currentUser?.uid;
                          if (uid == null) {
                            if (_savedEstOneShotUid != null) {
                              _savedEstOneShotUid = null;
                              _savedEstOneShot = null;
                              _savedEstOneShotError = null;
                              _savedEstOneShotComplete = false;
                            }
                            _sessionFirestoreCache = null;
                            _sessionFirestoreCacheUid = null;
                            return ValueListenableBuilder<
                              List<SavedEstimateEntry>
                            >(
                              valueListenable: SavedEstimatesStore
                                  .instance
                                  .estimatesListenable,
                              builder: (context, entries, _) {
                                final filtered = entries
                                    .where(
                                      (e) => e.title.toLowerCase().contains(
                                        normalizedQuery,
                                      ),
                                    )
                                    .toList();
                                if (filtered.isEmpty) {
                                  return _EmptyState(
                                    data: data,
                                    message: normalizedQuery.isEmpty
                                        ? 'No saved estimates on this device yet'
                                        : 'No matching results',
                                  );
                                }
                                final highlightRaw = widget.highlightEstimateId
                                    ?.trim();
                                if (highlightRaw != null &&
                                    highlightRaw.isNotEmpty) {
                                  final idx = filtered.indexWhere(
                                    (e) => _rowMatchesHighlight(
                                      highlightRaw,
                                      e.designId,
                                      null,
                                      null,
                                    ),
                                  );
                                  if (idx >= 0) {
                                    _scheduleHighlightScrollForList(
                                      data: data,
                                      matchingIndex: idx,
                                      itemCount: filtered.length,
                                      highlightKey: '${highlightRaw}_offline',
                                    );
                                  }
                                }
                                return ListView.separated(
                                  controller: _estimatesScrollController,
                                  physics: const ClampingScrollPhysics(),
                                  clipBehavior: Clip.hardEdge,
                                  padding: EdgeInsets.fromLTRB(
                                    homeOwnerTabletInset(data),
                                    data.sy(2),
                                    homeOwnerTabletInset(data),
                                    shellNavPad + data.sy(10),
                                  ),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      SizedBox(height: data.sy(12)),
                                  itemBuilder: (context, index) {
                                    final e = filtered[index];
                                    final doc = _savedEstimateEntryToDetailDoc(
                                      e,
                                    );
                                    return _EstimateCard(
                                      data: data,
                                      shouldPulseHighlight:
                                          _pulseRowIndex == index,
                                      item: _EstimateData(
                                        designId: e.designId,
                                        title: e.title,
                                        dateText: e.dateText,
                                        folderIconId:
                                            e.folderIconId ??
                                            EstimateFolderIcons.defaultId,
                                      ),
                                      onView: () =>
                                          Navigator.of(context).pushNamed(
                                            savedEstimateDetailRoute(doc),
                                            arguments: savedEstimateOpenArguments(
                                              doc,
                                            ),
                                          ),
                                    );
                                  },
                                );
                              },
                            );
                          }
                          if (_savedEstOneShotUid != uid) {
                            _savedEstOneShotUid = uid;
                            _savedEstOneShot = null;
                            _savedEstOneShotError = null;
                            _savedEstOneShotComplete = false;
                            FirebaseFirestore.instance
                                .collection('saved_estimates')
                                .where('userId', isEqualTo: uid)
                                .get()
                                .then((s) {
                                  if (mounted && _savedEstOneShotUid == uid) {
                                    setState(() {
                                      _savedEstOneShot = s;
                                      _savedEstOneShotComplete = true;
                                      _savedEstOneShotError = null;
                                    });
                                  }
                                })
                                .catchError((e) {
                                  if (mounted && _savedEstOneShotUid == uid) {
                                    setState(() {
                                      _savedEstOneShotError = e;
                                      _savedEstOneShotComplete = true;
                                    });
                                  }
                                });
                          }
                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('saved_estimates')
                                .where('userId', isEqualTo: uid)
                                .snapshots(),
                            builder: (context, snap) {
                              Widget buildErr(Object? err) {
                                final extra = (kDebugMode && err != null)
                                    ? (err is FirebaseException
                                          ? '\n$err\n(${err.code})'
                                          : '\n$err')
                                    : '';
                                return Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: data.sx(24),
                                    ),
                                    child: Text(
                                      'Could not load saved estimates. '
                                      'Check your connection and try again.$extra',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: mutedText,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final oneShot = _savedEstOneShot;
                              final List<QueryDocumentSnapshot<Object?>>
                              rawDocs;
                              if (snap.hasData) {
                                rawDocs = snap.data!.docs;
                                _rememberFirestoreDocs(uid, rawDocs);
                              } else if (oneShot != null) {
                                rawDocs = oneShot.docs;
                                _rememberFirestoreDocs(uid, rawDocs);
                              } else if (_sessionFirestoreCacheUid == uid &&
                                  _sessionFirestoreCache != null) {
                                rawDocs = _sessionFirestoreCache!;
                              } else {
                                if (snap.hasError) {
                                  return buildErr(snap.error);
                                }
                                if (snap.connectionState ==
                                        ConnectionState.waiting &&
                                    !_savedEstOneShotComplete) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF4C8F70),
                                    ),
                                  );
                                }
                                if (_savedEstOneShotError != null) {
                                  return buildErr(_savedEstOneShotError);
                                }
                                rawDocs = <QueryDocumentSnapshot<Object?>>[];
                              }
                              final sorted = [...rawDocs]
                                ..sort((a, b) {
                                  final aTs =
                                      (a.data()
                                              as Map<
                                                String,
                                                dynamic
                                              >)['updatedAt']
                                          as Timestamp?;
                                  final bTs =
                                      (b.data()
                                              as Map<
                                                String,
                                                dynamic
                                              >)['updatedAt']
                                          as Timestamp?;
                                  if (aTs == null && bTs == null) return 0;
                                  if (aTs == null) return 1;
                                  if (bTs == null) return -1;
                                  return bTs.compareTo(aTs);
                                });
                              final filtered = sorted.where((doc) {
                                final d = doc.data() as Map<String, dynamic>;
                                final t = (d['title'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                return t.contains(normalizedQuery);
                              }).toList();

                              if (filtered.isEmpty) {
                                return _EmptyState(
                                  data: data,
                                  message: normalizedQuery.isEmpty
                                      ? 'No saved estimates yet'
                                      : 'No matching results',
                                );
                              }

                              final highlightRaw = widget.highlightEstimateId
                                  ?.trim();
                              if (highlightRaw != null &&
                                  highlightRaw.isNotEmpty) {
                                final idx = filtered.indexWhere((doc) {
                                  final d = doc.data() as Map<String, dynamic>;
                                  final designId = (d['designId'] ?? doc.id)
                                      .toString();
                                  return _rowMatchesHighlight(
                                    highlightRaw,
                                    designId,
                                    doc.id,
                                    uid,
                                  );
                                });
                                if (idx >= 0) {
                                  _scheduleHighlightScrollForList(
                                    data: data,
                                    matchingIndex: idx,
                                    itemCount: filtered.length,
                                    highlightKey: '${highlightRaw}_$uid',
                                  );
                                }
                              }

                              return ListView.separated(
                                controller: _estimatesScrollController,
                                physics: const ClampingScrollPhysics(),
                                clipBehavior: Clip.hardEdge,
                                padding: EdgeInsets.fromLTRB(
                                  homeOwnerTabletInset(data),
                                  data.sy(2),
                                  homeOwnerTabletInset(data),
                                  shellNavPad + data.sy(10),
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(height: data.sy(12)),
                                itemBuilder: (context, index) {
                                  final doc = filtered[index];
                                  final d = doc.data() as Map<String, dynamic>;
                                  final ts = d['updatedAt'] as Timestamp?;
                                  final date = formatSavedEstimateListDate(ts);
                                  return _EstimateCard(
                                    data: data,
                                    shouldPulseHighlight:
                                        _pulseRowIndex == index,
                                    item: _EstimateData(
                                      designId:
                                          d['designId']?.toString() ?? doc.id,
                                      title:
                                          d['title']?.toString() ?? 'Estimate',
                                      dateText: date,
                                      folderIconId:
                                          EstimateFolderIcons.resolvedIdFromFirestoreMap(
                                            d,
                                          ),
                                    ),
                                    onView: () =>
                                        Navigator.of(context).pushNamed(
                                          savedEstimateDetailRoute(d),
                                          arguments: savedEstimateOpenArguments(
                                            d,
                                            firestoreDocId: doc.id,
                                          ),
                                        ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: _topBarTitle,
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        final shell = tryReadHomeOwnerDashboardShellHost(context);
        if (shell != null) {
          shell.selectHomeOwnerMainTab(0);
          return;
        }
        Navigator.of(context).pushReplacementNamed(AppRouter.homeOwnerInterface);
      },
    );
  }
}

class _DesignsGrid extends StatelessWidget {
  const _DesignsGrid({
    required this.data,
    required this.items,
    required this.bottomInset,
  });

  final ResponsivePageData data;
  final List<_DesignData> items;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final leftItems = <_DesignData>[];
    final rightItems = <_DesignData>[];
    for (int i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      clipBehavior: Clip.none,
      padding: EdgeInsets.fromLTRB(
        homeOwnerTabletInset(data),
        data.sy(4),
        homeOwnerTabletInset(data),
        bottomInset + data.sy(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: List.generate(leftItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == leftItems.length - 1 ? 0 : data.sy(12),
                  ),
                  child: _DesignCard(
                    data: data,
                    item: leftItems[index],
                  ),
                );
              }),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              children: List.generate(rightItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == rightItems.length - 1 ? 0 : data.sy(12),
                  ),
                  child: _DesignCard(
                    data: data,
                    item: rightItems[index],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetsGrid extends StatelessWidget {
  const _AssetsGrid({
    required this.data,
    required this.items,
    required this.bottomInset,
  });

  final ResponsivePageData data;
  final List<_AssetData> items;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final leftItems = <_AssetData>[];
    final rightItems = <_AssetData>[];
    for (int i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      clipBehavior: Clip.none,
      padding: EdgeInsets.fromLTRB(
        homeOwnerTabletInset(data),
        data.sy(4),
        homeOwnerTabletInset(data),
        bottomInset + data.sy(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: List.generate(leftItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == leftItems.length - 1 ? 0 : data.sy(12),
                  ),
                  child: _AssetCard(
                    data: data,
                    item: leftItems[index],
                  ),
                );
              }),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              children: List.generate(rightItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == rightItems.length - 1 ? 0 : data.sy(12),
                  ),
                  child: _AssetCard(
                    data: data,
                    item: rightItems[index],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({
    required this.data,
    required this.item,
  });

  final ResponsivePageData data;
  final _AssetData item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final url = item.previewImageUrl.trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed(
            AppRouter.homeOwnerInspirationProductDetails,
            arguments: {
              'designId': item.productId,
              'title': item.title,
              'previewImageUrl': url.isEmpty ? null : url,
              'productId': item.productId,
              'hideProductActions': true,
            },
          );
        },
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AspectRatio(
          aspectRatio: 1,
          child: Ink(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(data.sr(12)),
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE5E7EB),
            ),
            child: ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (url.isNotEmpty)
                  FirestoreImage(
                    uri: url,
                    fit: BoxFit.cover,
                    placeholder: ColoredBox(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : const Color(0xFFE5E7EB),
                    ),
                  )
                else
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(
                          'assets/images/home_owner_estimate_slide_a.png',
                        ),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x0022141E), Color(0x6612141E)],
                      stops: [0.55, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: data.sx(8),
                  right: data.sx(8),
                  bottom: data.sy(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(12).clamp(11.0, 13.0),
                          height: 1.2,
                          shadows: const [
                            Shadow(
                              color: Color(0x99000000),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      if (item.remainingLabel != null) ...[
                        SizedBox(height: data.sy(2)),
                        Text(
                          item.remainingLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFF86EFAC),
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(10).clamp(9.0, 11.0),
                            height: 1.2,
                            shadows: const [
                              Shadow(
                                color: Color(0x99000000),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ] else if (item.subtitle.trim().isNotEmpty) ...[
                        SizedBox(height: data.sy(2)),
                        Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFFE5E7EB),
                            fontSize: data.sp(10).clamp(9.0, 11.0),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  top: data.sy(6),
                  right: data.sx(6),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(8),
                      vertical: data.sy(3),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGrStart.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(data.sr(999)),
                    ),
                    child: Text(
                      'Owned',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(10).clamp(9.0, 11.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.data, this.message = 'No matching results'});

  final ResponsivePageData data;
  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Text(
        message,
        style: TextStyle(
          color: isDark ? AppColors.darkMutedText : const Color(0xFF8C95A3),
          fontSize: data.sp(14).clamp(12.0, 14.0),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({
    required this.data,
    required this.item,
  });

  final ResponsivePageData data;
  final _DesignData item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final url = item.previewImageUrl.trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed(
            AppRouter.homeOwnerInspirationProductDetails,
            arguments: {
              'designId': item.designId,
              'title': item.title,
              'previewImageUrl': url.isEmpty ? null : url,
              if (item.productId != null && item.productId!.trim().isNotEmpty)
                'productId': item.productId,
              'hideProductActions': true,
            },
          );
        },
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AspectRatio(
          aspectRatio: 1,
          child: Ink(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(data.sr(12)),
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE5E7EB),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(data.sr(12)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (url.isNotEmpty)
                    FirestoreImage(
                      uri: url,
                      fit: BoxFit.cover,
                      placeholder: ColoredBox(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : const Color(0xFFE5E7EB),
                      ),
                    )
                  else
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(
                            'assets/images/home_owner_estimate_slide_a.png',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0022141E), Color(0x4D22141E)],
                        stops: [0.65, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    top: data.sy(6),
                    right: data.sx(6),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          DesignWishlist.instance.toggle(
                            designId: item.designId,
                            title: item.title,
                            previewImageUrl: url,
                            productId: item.productId,
                          );
                        },
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: EdgeInsets.all(data.sr(4)),
                          child: Icon(
                            Icons.favorite,
                            color: const Color(0xFFE74C5B),
                            size: data.sr(22).clamp(20.0, 24.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EstimateCard extends StatefulWidget {
  const _EstimateCard({
    required this.data,
    required this.item,
    required this.onView,
    this.shouldPulseHighlight = false,
  });

  final ResponsivePageData data;
  final _EstimateData item;
  final VoidCallback onView;
  final bool shouldPulseHighlight;

  @override
  State<_EstimateCard> createState() => _EstimateCardState();
}

class _EstimateCardState extends State<_EstimateCard>
    with SingleTickerProviderStateMixin {
  AnimationController? _pulseController;
  Animation<double>? _pulse;

  static const _pulseDuration = Duration(milliseconds: 1800);

  void _ensurePulseRunning() {
    if (!widget.shouldPulseHighlight) return;
    if (_pulseController != null) return;
    _pulseController = AnimationController(
      vsync: this,
      duration: _pulseDuration,
    );
    _pulse = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
    ]).animate(_pulseController!);
    _pulseController!.forward();
  }

  @override
  void initState() {
    super.initState();
    _ensurePulseRunning();
  }

  @override
  void didUpdateWidget(covariant _EstimateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shouldPulseHighlight && !oldWidget.shouldPulseHighlight) {
      _ensurePulseRunning();
    }
  }

  @override
  void dispose() {
    _pulseController?.dispose();
    super.dispose();
  }

  List<BoxShadow> _pulseShadows(double t) {
    const c = Color(0xFF6B7280);
    final blur = 10.0 + 8.0 * t;
    final spread = 1.0 + t;
    final alpha = 0.14 + 0.32 * t;
    return [
      BoxShadow(
        color: c.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: spread,
        offset: const Offset(3, 3),
      ),
      BoxShadow(
        color: c.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: spread,
        offset: const Offset(-3, 3),
      ),
      BoxShadow(
        color: c.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: spread,
        offset: const Offset(3, -3),
      ),
      BoxShadow(
        color: c.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: spread,
        offset: const Offset(-3, -3),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final item = widget.item;
    final c = _pulseController;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = isDark ? AppColors.darkSurface : Colors.white;
    final cardBorder = isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB);
    final titleColor = isDark ? AppColors.darkText : const Color(0xFF4A5565);
    final dateColor = isDark ? AppColors.darkMutedText : const Color(0xFF6A7282);

    Widget cardBody() {
      return Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Center(
              child: EstimateFolderIcons.iconWidgetForId(
                item.folderIconId,
                size: data.sr(22),
                color: AppColors.primaryGrStart,
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  item.dateText,
                  style: TextStyle(
                    color: dateColor,
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: widget.onView,
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
              height: data.sy(30).clamp(28.0, 32.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(8)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white,
                    size: data.sr(14),
                  ),
                  SizedBox(width: data.sx(4)),
                  Text(
                    'View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (c == null) {
      return Container(
        padding: EdgeInsets.all(data.sr(13)),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(data.sr(14)),
          border: Border.all(color: cardBorder),
        ),
        child: cardBody(),
      );
    }

    return AnimatedBuilder(
      animation: c,
      builder: (context, child) {
        final t = _pulse?.value ?? 0.0;
        final extra = t > 0 ? _pulseShadows(t) : const <BoxShadow>[];
        return Container(
          padding: EdgeInsets.all(data.sr(13)),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: cardBorder),
            boxShadow: extra,
          ),
          child: child,
        );
      },
      child: cardBody(),
    );
  }
}

class _EstimateData {
  const _EstimateData({
    required this.designId,
    required this.title,
    required this.dateText,
    required this.folderIconId,
  });

  final String designId;
  final String title;
  final String dateText;
  final String folderIconId;
}

class _DesignData {
  const _DesignData({
    required this.designId,
    required this.title,
    this.previewImageUrl = '',
    this.productId,
  });

  final String designId;
  final String title;
  final String previewImageUrl;
  final String? productId;
}

class _AssetData {
  const _AssetData({
    required this.productId,
    required this.title,
    this.subtitle = '',
    this.previewImageUrl = '',
    this.purchasedAtMs = 0,
    this.remainingLabel,
  });

  final String productId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final int purchasedAtMs;
  final String? remainingLabel;
}

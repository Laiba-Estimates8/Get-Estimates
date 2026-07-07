import 'dart:io' show File;

import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';
import 'package:app/features/checkout/presentation/support/homeowner_checkout_feature_access.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// After placing a bank-transfer order, collect a screenshot of the transaction.
///
/// For now submission is UI-only (no upload). Cart is not cleared here.
class HomeOwnerCheckoutPaymentProofPage extends StatefulWidget {
  const HomeOwnerCheckoutPaymentProofPage({
    super.key,
    required this.totalFormatted,
    required this.itemCount,
    this.cartProductIds = const [],
    this.cartItems = const [],
    this.architecturePaymentTermIndex,
  });

  final String totalFormatted;
  final int itemCount;

  /// Firestore [`products`] ids in the cart line items (unlocks gated previews after proof).
  final List<String> cartProductIds;

  /// Full cart snapshot for persisting purchased assets on the user profile.
  final List<CartItem> cartItems;

  /// Architecture milestone paid in this checkout (1 or 2), when applicable.
  final int? architecturePaymentTermIndex;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  /// Built from [RouteArgs] when opened via [Navigator.pushNamed].
  factory HomeOwnerCheckoutPaymentProofPage.fromRouteArgs(
    Map<String, dynamic> args,
  ) {
    return HomeOwnerCheckoutPaymentProofPage(
      totalFormatted: RouteArgs.string(args, 'totalFormatted') ?? 'PKR 0',
      itemCount: RouteArgs.intValue(args, 'itemCount') ?? 0,
      cartProductIds: _cartProductIdsFromRoute(args),
      cartItems: _cartItemsFromRoute(args),
      architecturePaymentTermIndex: RouteArgs.intValue(
        args,
        'architecturePaymentTermIndex',
      ),
    );
  }

  static List<CartItem> _cartItemsFromRoute(Map<String, dynamic> args) {
    final raw = args['cartItems'];
    if (raw is! List) return const [];
    final out = <CartItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final m = Map<String, dynamic>.from(entry);
      final id = m['id']?.toString().trim() ?? '';
      if (id.isEmpty) continue;
      final imageAsset = m['imageAsset']?.toString().trim();
      final previewImageUrl = m['previewImageUrl']?.toString().trim();
      out.add(
        CartItem(
          id: id,
          title: m['title']?.toString() ?? '',
          subtitle: m['subtitle']?.toString() ?? '',
          unitPricePkr: int.tryParse(m['unitPricePkr']?.toString() ?? '') ?? 0,
          quantity: int.tryParse(m['quantity']?.toString() ?? '') ?? 1,
          imageAsset: imageAsset == null || imageAsset.isEmpty
              ? null
              : imageAsset,
          previewImageUrl: previewImageUrl == null || previewImageUrl.isEmpty
              ? null
              : previewImageUrl,
          categoryId: m['categoryId']?.toString(),
        ),
      );
    }
    return out;
  }

  static List<String> _cartProductIdsFromRoute(Map<String, dynamic> args) {
    final raw = args['cartProductIds'];
    if (raw is! List) return const [];
    final out = <String>[];
    for (final e in raw) {
      final t = e.toString().trim();
      if (t.isNotEmpty) {
        out.add(t);
      }
    }
    return out;
  }

  @override
  State<HomeOwnerCheckoutPaymentProofPage> createState() =>
      _HomeOwnerCheckoutPaymentProofPageState();
}

class _HomeOwnerCheckoutPaymentProofPageState
    extends State<HomeOwnerCheckoutPaymentProofPage> {
  final ImagePicker _picker = ImagePicker();
  String? _imagePath;
  bool _picking = false;
  bool _submitting = false;

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final x = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2048,
      );
      if (!mounted) return;
      if (x != null && x.path.isNotEmpty) {
        setState(() => _imagePath = x.path);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_imagePath == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      // Simulated upload until Storage + order attachment API is available.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final checkoutLines = widget.cartItems.isNotEmpty
          ? widget.cartItems
          : widget.cartProductIds
                .map(
                  (id) => CartItem(
                    id: id,
                    title: 'Purchased design',
                    subtitle: '',
                    unitPricePkr: 0,
                    quantity: 1,
                  ),
                )
                .toList(growable: false);
      await HomeownerCheckoutFeatureAccess.completeCheckoutOrder(
        checkoutLines,
        architectureTermPaid: ArchitecturePaymentTerm.fromIndex(
          widget.architecturePaymentTermIndex,
        ),
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Receipt received. We will verify your payment and confirm your order.',
          ),
          duration: Duration(seconds: 3),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerCheckoutPaymentProofPage',
        operation: 'submitPaymentProof',
        errorCategory: 'PaymentProofSubmissionError',
        message: 'Payment proof submission failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        context: {
          'hasSelectedProof': _imagePath != null,
          'itemCount': widget.itemCount,
        },
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit payment proof. Please try again.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerCheckoutPaymentProofPage._designWidth,
      designHeight: HomeOwnerCheckoutPaymentProofPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      builder: (context, data) {
        final previewRadius = data.sr(16).clamp(12.0, 18.0);
        return HomeOwnerFullBleedRouteBody(
          backdrop: HomeOwnerMintSheetColors.mintBackground,
          child: HomeOwnerMintSheetBody(
            data: data,
            sheetHorizontalPadding: 16,
            sheetTopPadding: 16,
            sheetBottomPadding: data.sy(24),
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: 'Payment proof',
              onBack: () => Navigator.of(context).pop(),
            ),
            sheetChild: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: _checkoutSafeBottom(data) + data.sy(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Order total · ${widget.itemCount} item'
                    '${widget.itemCount == 1 ? '' : 's'} · ${widget.totalFormatted}',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: data.sp(12).clamp(11.0, 13.0),
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: data.sy(16)),
                  Text(
                    'Upload a clear screenshot of your bank transfer from your '
                    'banking app or receipt. This helps us match your payment '
                    'to your order.',
                    style: TextStyle(
                      color: const Color(0xFF0A0A0A),
                      fontSize: data.sp(13).clamp(12.0, 14.0),
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: data.sy(16)),
                  Row(
                    children: [
                      Expanded(
                        child: _SecondaryPickButton(
                          data: data,
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          busy: _picking,
                          onTap: () => _pick(ImageSource.gallery),
                        ),
                      ),
                      SizedBox(width: data.sx(10)),
                      Expanded(
                        child: _SecondaryPickButton(
                          data: data,
                          icon: Icons.photo_camera_outlined,
                          label: 'Camera',
                          busy: _picking,
                          onTap: () => _pick(ImageSource.camera),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: data.sy(16)),
                  if (_imagePath != null) ...[
                    Text(
                      'Preview',
                      style: TextStyle(
                        color: const Color(0xFF0A0A0A),
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                      ),
                    ),
                    SizedBox(height: data.sy(8)),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(previewRadius),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Image.file(File(_imagePath!), fit: BoxFit.cover),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _picking
                            ? null
                            : () => setState(() => _imagePath = null),
                        child: Text(
                          'Remove',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: data.sp(12).clamp(11.0, 13.0),
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: data.sy(8)),
                  _PrimaryGradientButton(
                    data: data,
                    label: _submitting ? 'Submitting…' : 'Submit proof',
                    onTap: _imagePath == null || _submitting ? null : _submit,
                    loading: _submitting,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Same safe-bottom helper semantics as checkout (no shell bottom nav).
double _checkoutSafeBottom(ResponsivePageData data) => data.bottomOffset;

class _SecondaryPickButton extends StatelessWidget {
  const _SecondaryPickButton({
    required this.data,
    required this.icon,
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final ResponsivePageData data;
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(14).clamp(12.0, 16.0);
    return Opacity(
      opacity: busy ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            height: data.sy(48).clamp(44.0, 52.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: AppColors.primaryGrStart, width: 1.4),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: AppColors.primaryGrStart, size: data.sr(20)),
                SizedBox(width: data.sx(8)),
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.primaryGrStart,
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(13).clamp(12.0, 14.0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryGradientButton extends StatelessWidget {
  const _PrimaryGradientButton({
    required this.data,
    required this.label,
    required this.onTap,
    this.loading = false,
  });

  final ResponsivePageData data;
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final radius = data.sr(14).clamp(12.0, 18.0);
    return Opacity(
      opacity: disabled && !loading ? 0.55 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            height: data.sy(48).clamp(44.0, 52.0),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGrGradient,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33214E3B),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: loading
                ? SizedBox(
                    width: data.sr(20).clamp(18.0, 22.0),
                    height: data.sr(20).clamp(18.0, 22.0),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(14).clamp(12.5, 15.5),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

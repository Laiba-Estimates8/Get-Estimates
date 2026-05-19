import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/architecture_payment_terms.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Inset above the home indicator on checkout only — no shell bottom nav.
double _checkoutSafeBottom(ResponsivePageData data) => data.bottomOffset;

enum _CheckoutPaymentMethod {
  bankTransfer,
  creditDebitCard,
}

/// Reads the cart from [CartStore.instance], lets the user adjust line
/// quantities, pick a delivery address + payment method, then place an order.
///
/// View-only: it never mutates [CartStore._items] directly — every quantity
/// change is dispatched through [CartStore.increment] / [CartStore.decrement]
/// / [CartStore.remove], keeping data flow unidirectional (UI → repo → UI).
class HomeOwnerCheckoutPage extends StatefulWidget {
  const HomeOwnerCheckoutPage({super.key});

  @override
  State<HomeOwnerCheckoutPage> createState() => _HomeOwnerCheckoutPageState();
}

class _HomeOwnerCheckoutPageState extends State<HomeOwnerCheckoutPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _deliveryFeePkr = 1500;
  static const _freeDeliveryThresholdPkr = 100000;
  static const _cardTaxRate = 0.05;
  static const _bankTransferTaxRate = 0.13;

  static final _pkrFormatter = NumberFormat('#,##0');

  static String _formatPkr(int amount) => 'PKR ${_pkrFormatter.format(amount)}';

  bool _placingOrder = false;
  _CheckoutPaymentMethod? _selectedPaymentMethod;
  ArchitecturePaymentTerm _selectedArchitectureTerm =
      ArchitecturePaymentTerm.term1;

  CartStore get _store => CartStore.instance;

  int get _architectureSubtotalPkr => _store.items
      .where((item) => item.isArchitecture)
      .fold(0, (sum, item) => sum + item.linePricePkr);

  int get _nonArchitectureSubtotalPkr =>
      _store.subtotalPkr - _architectureSubtotalPkr;

  bool get _hasArchitectureItems => _architectureSubtotalPkr > 0;

  bool get _hasPhysicalItems => _nonArchitectureSubtotalPkr > 0;

  int get _architectureTermDuePkr => _hasArchitectureItems
      ? architecturePaymentTermAmount(
          _architectureSubtotalPkr,
          _selectedArchitectureTerm,
        )
      : 0;

  int get _checkoutSubtotalDuePkr =>
      _architectureTermDuePkr + _nonArchitectureSubtotalPkr;

  int get _deliveryFee {
    if (_store.isEmpty || !_hasPhysicalItems) return 0;
    if (_nonArchitectureSubtotalPkr >= _freeDeliveryThresholdPkr) return 0;
    return _deliveryFeePkr;
  }

  int get _preTaxTotalPkr => _checkoutSubtotalDuePkr + _deliveryFee;

  double get _taxRate => switch (_selectedPaymentMethod) {
    _CheckoutPaymentMethod.creditDebitCard => _cardTaxRate,
    _CheckoutPaymentMethod.bankTransfer => _bankTransferTaxRate,
    null => 0,
  };

  int get _taxPkr => (_preTaxTotalPkr * _taxRate).round();

  int get _grandTotal => _preTaxTotalPkr + _taxPkr;

  String get _taxSummaryLabel => switch (_selectedPaymentMethod) {
    _CheckoutPaymentMethod.creditDebitCard => 'VAT (5%)',
    _CheckoutPaymentMethod.bankTransfer => 'VAT (13%)',
    null => 'VAT',
  };

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      builder: (context, data) {
        return AnimatedBuilder(
          animation: _store,
          builder: (context, _) {
            return HomeOwnerFullBleedRouteBody(
              backdrop: HomeOwnerMintSheetColors.mintBackground,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: HomeOwnerMintSheetBody(
                      data: data,
                      sheetHorizontalPadding: 16,
                      sheetTopPadding: 16,
                      sheetBottomPadding: 0,
                      header: HomeOwnerMintMessagesHeaderRow(
                        data: data,
                        title: 'Checkout',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      sheetChild: _store.isEmpty
                          ? _CheckoutEmptyState(data: data)
                          : _CheckoutBody(
                              data: data,
                              items: _store.items,
                              subtotalPkr: _store.subtotalPkr,
                              architectureSubtotalPkr: _architectureSubtotalPkr,
                              architectureTermDuePkr: _architectureTermDuePkr,
                              hasArchitectureItems: _hasArchitectureItems,
                              hasPhysicalItems: _hasPhysicalItems,
                              nonArchitectureSubtotalPkr: _nonArchitectureSubtotalPkr,
                              architectureTermAmounts:
                                  architecturePaymentTermAmounts(
                                    _architectureSubtotalPkr,
                                  ),
                              selectedArchitectureTerm:
                                  _selectedArchitectureTerm,
                              onArchitectureTermSelected: (term) => setState(
                                () => _selectedArchitectureTerm = term,
                              ),
                              deliveryFeePkr: _deliveryFee,
                              preTaxTotalPkr: _preTaxTotalPkr,
                              taxPkr: _taxPkr,
                              taxSummaryLabel: _taxSummaryLabel,
                              selectedPaymentMethod: _selectedPaymentMethod,
                              grandTotalPkr: _grandTotal,
                              onPaymentMethodSelected: (method) => setState(
                                () => _selectedPaymentMethod = method,
                              ),
                              onIncrement: (id) => _store.increment(id),
                              onDecrement: (id) => _store.decrement(id),
                              onRemove: _confirmRemove,
                              formatPkr: _formatPkr,
                            ),
                    ),
                  ),
                  if (_store.isNotEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _PlaceOrderBar(
                        data: data,
                        totalLabel: _formatPkr(_grandTotal),
                        itemCount: _store.totalQuantity,
                        placing: _placingOrder,
                        onPlace: _placeOrder,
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

  Future<void> _confirmRemove(CartItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Remove item?'),
          content: Text('Remove "${item.title}" from your cart?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: Color(0xFFE6452F),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed ?? false) {
      _store.remove(item.id);
    }
  }

  Future<void> _placeOrder() async {
    if (_placingOrder || _store.isEmpty) return;
    if (_selectedPaymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a payment method to continue.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (_selectedPaymentMethod == _CheckoutPaymentMethod.creditDebitCard) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credit/Debit card checkout will be available soon.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    setState(() => _placingOrder = true);
    // Simulated order handoff until backend pending-order API is available.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _placingOrder = false);
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerCheckoutPaymentProof,
      arguments: <String, dynamic>{
        'totalFormatted': _formatPkr(_grandTotal),
        'itemCount': _store.totalQuantity,
        if (_hasArchitectureItems) ...{
          'architecturePaymentTermIndex': _selectedArchitectureTerm.termIndex,
          'architecturePaymentTermLabel': _selectedArchitectureTerm.label,
          'architecturePaymentTermPercent': _selectedArchitectureTerm.percent,
          'architectureFullSubtotalPkr': _architectureSubtotalPkr,
          'architectureTermDuePkr': _architectureTermDuePkr,
          'preTaxTotalPkr': _preTaxTotalPkr,
          'taxPkr': _taxPkr,
          'taxRatePercent': (_taxRate * 100).round(),
        },
        'cartProductIds': _store.items.map((e) => e.id).toList(),
        'cartItems': _store.items
            .map(
              (e) => {
                'id': e.id,
                'title': e.title,
                'subtitle': e.subtitle,
                'unitPricePkr': e.unitPricePkr,
                'quantity': e.quantity,
                if (e.imageAsset != null && e.imageAsset!.trim().isNotEmpty)
                  'imageAsset': e.imageAsset,
                if (e.previewImageUrl != null &&
                    e.previewImageUrl!.trim().isNotEmpty)
                  'previewImageUrl': e.previewImageUrl,
                if (e.categoryId != null && e.categoryId!.trim().isNotEmpty)
                  'categoryId': e.categoryId,
              },
            )
            .toList(),
      },
    );
  }
}

class _CheckoutBody extends StatelessWidget {
  const _CheckoutBody({
    required this.data,
    required this.items,
    required this.subtotalPkr,
    required this.architectureSubtotalPkr,
    required this.architectureTermDuePkr,
    required this.hasArchitectureItems,
    required this.hasPhysicalItems,
    required this.nonArchitectureSubtotalPkr,
    required this.architectureTermAmounts,
    required this.selectedArchitectureTerm,
    required this.onArchitectureTermSelected,
    required this.deliveryFeePkr,
    required this.preTaxTotalPkr,
    required this.taxPkr,
    required this.taxSummaryLabel,
    required this.grandTotalPkr,
    required this.selectedPaymentMethod,
    required this.onPaymentMethodSelected,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.formatPkr,
  });

  final ResponsivePageData data;
  final List<CartItem> items;
  final int subtotalPkr;
  final int architectureSubtotalPkr;
  final int architectureTermDuePkr;
  final bool hasArchitectureItems;
  final bool hasPhysicalItems;
  final int nonArchitectureSubtotalPkr;
  final List<int> architectureTermAmounts;
  final ArchitecturePaymentTerm selectedArchitectureTerm;
  final ValueChanged<ArchitecturePaymentTerm> onArchitectureTermSelected;
  final int deliveryFeePkr;
  final int preTaxTotalPkr;
  final int taxPkr;
  final String taxSummaryLabel;
  final int grandTotalPkr;
  final _CheckoutPaymentMethod? selectedPaymentMethod;
  final ValueChanged<_CheckoutPaymentMethod> onPaymentMethodSelected;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<CartItem> onRemove;
  final String Function(int) formatPkr;

  @override
  Widget build(BuildContext context) {
    final rowTall = data.sy(48).clamp(44.0, 52.0);
    final placeOrderBarTotalHeight =
        data.sy(12) + rowTall + data.sy(12) + _checkoutSafeBottom(data);
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: placeOrderBarTotalHeight + data.sy(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(data: data, label: 'Items (${items.length})'),
          SizedBox(height: data.sy(8)),
          for (var i = 0; i < items.length; i++) ...[
            _CartItemCard(
              data: data,
              item: items[i],
              onIncrement: () => onIncrement(items[i].id),
              onDecrement: () => onDecrement(items[i].id),
              onRemove: () => onRemove(items[i]),
              formatPkr: formatPkr,
            ),
            if (i != items.length - 1) SizedBox(height: data.sy(10)),
          ],
          SizedBox(height: data.sy(20)),
          _SectionTitle(data: data, label: 'Delivery address'),
          SizedBox(height: data.sy(8)),
          _DeliveryAddressCard(data: data),
          SizedBox(height: data.sy(20)),
          if (hasArchitectureItems) ...[
            _SectionTitle(data: data, label: 'Payment terms'),
            SizedBox(height: data.sy(8)),
            Text(
              'Payments are done in two milestones. Customization revisions are '
              'up to 3 times.\n'
              "Select the term you're paying now.",
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: data.sp(12).clamp(11.0, 13.0),
                height: 1.4,
              ),
            ),
            SizedBox(height: data.sy(10)),
            _ArchitecturePaymentTermsCard(
              data: data,
              fullSubtotalPkr: architectureSubtotalPkr,
              termAmounts: architectureTermAmounts,
              selectedTerm: selectedArchitectureTerm,
              onTermSelected: onArchitectureTermSelected,
              formatPkr: formatPkr,
            ),
            SizedBox(height: data.sy(20)),
          ],
          _SectionTitle(data: data, label: 'Payment method'),
          SizedBox(height: data.sy(8)),
          _PaymentMethodTile(
            data: data,
            title: 'Bank Transfer',
            subtitle: 'Transfer to our company account (details below)',
            icon: Icons.account_balance_outlined,
            selected:
                selectedPaymentMethod == _CheckoutPaymentMethod.bankTransfer,
            onTap: () =>
                onPaymentMethodSelected(_CheckoutPaymentMethod.bankTransfer),
          ),
          SizedBox(height: data.sy(10)),
          _PaymentMethodTile(
            data: data,
            title: 'Credit/Debit card',
            subtitle: 'Pay securely with your card',
            icon: Icons.credit_card_outlined,
            selected: selectedPaymentMethod ==
                _CheckoutPaymentMethod.creditDebitCard,
            onTap: () => onPaymentMethodSelected(
              _CheckoutPaymentMethod.creditDebitCard,
            ),
          ),
          if (selectedPaymentMethod == _CheckoutPaymentMethod.bankTransfer) ...[
            SizedBox(height: data.sy(10)),
            _CompanyBankDetailsCard(data: data),
          ],
          SizedBox(height: data.sy(20)),
          _SectionTitle(data: data, label: 'Order summary'),
          SizedBox(height: data.sy(8)),
          _SummaryCard(
            data: data,
            leadItem: items.isNotEmpty ? items.first : null,
            hasArchitectureItems: hasArchitectureItems,
            selectedArchitectureTerm: selectedArchitectureTerm,
            termAmountLabel: formatPkr(
              hasArchitectureItems ? architectureTermDuePkr : preTaxTotalPkr,
            ),
            taxSummaryLabel: taxSummaryLabel,
            taxAmountLabel: formatPkr(taxPkr),
            totalLabel: formatPkr(grandTotalPkr),
            paymentMethodSelected: selectedPaymentMethod != null,
          ),
        ],
      ),
    );
  }
}

class _CheckoutEmptyState extends StatelessWidget {
  const _CheckoutEmptyState({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: _checkoutSafeBottom(data) + data.sy(24),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(24),
                  vertical: data.sy(40),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: data.sr(112).clamp(96.0, 128.0),
                      height: data.sr(112).clamp(96.0, 128.0),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGrGradient,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: data.sr(48).clamp(40.0, 56.0),
                          height: data.sr(48).clamp(40.0, 56.0),
                          child: const EmbeddedSvgPicture.asset(
                            'assets/images/home_owner_cart_icon.svg',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(20)),
                    Text(
                      'Your cart is empty',
                      style: TextStyle(
                        color: const Color(0xFF0A0A0A),
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(20).clamp(16.0, 22.0),
                      ),
                    ),
                    SizedBox(height: data.sy(8)),
                    Text(
                      'Browse your Architecture and Furnishing designs to give soul '
                      'to your dream house',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: data.sy(20)),
                    SizedBox(
                      width: data.sx(220).clamp(200.0, 260.0),
                      child: _PrimaryGradientButton(
                        data: data,
                        label: 'Browse Now',
                        onTap: () => Navigator.of(
                          context,
                        ).pushReplacementNamed(AppRouter.homeOwnerInterface),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.data, required this.label});

  final ResponsivePageData data;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: const Color(0xFF0A0A0A),
        fontWeight: FontWeight.w600,
        fontSize: data.sp(14).clamp(12.0, 15.0),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.data,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.formatPkr,
  });

  final ResponsivePageData data;
  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;
  final String Function(int) formatPkr;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(16).clamp(12.0, 18.0);
    final imageSide = data.sr(72).clamp(60.0, 84.0);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HomeOwnerMintSheetColors.innerCardBorder),
      ),
      padding: EdgeInsets.all(data.sx(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(radius - 4),
            child: Container(
              width: imageSide,
              height: imageSide,
              color: const Color(0xFFEDF1EE),
              child: item.imageAsset != null
                  ? Image.asset(
                      item.imageAsset!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _CartItemImageFallback(),
                    )
                  : (item.previewImageUrl != null &&
                        item.previewImageUrl!.trim().isNotEmpty)
                  ? FirestoreImage(
                      uri: item.previewImageUrl!.trim(),
                      fit: BoxFit.cover,
                      placeholder: const _CartItemImageFallback(),
                    )
                  : const _CartItemImageFallback(),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFF0A0A0A),
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(14).clamp(12.0, 15.0),
                          height: 1.25,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onRemove,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: data.sr(18).clamp(16.0, 20.0),
                          color: AppColors.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(4)),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: data.sp(12).clamp(11.0, 13.0),
                    height: 1.3,
                  ),
                ),
                SizedBox(height: data.sy(10)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        formatPkr(item.linePricePkr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryGrStart,
                          fontWeight: FontWeight.w700,
                          fontSize: data.sp(14).clamp(12.5, 15.0),
                        ),
                      ),
                    ),
                    _QuantityStepper(
                      data: data,
                      quantity: item.quantity,
                      onIncrement: onIncrement,
                      onDecrement: onDecrement,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemImageFallback extends StatelessWidget {
  const _CartItemImageFallback();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.image_outlined, color: AppColors.mutedText, size: 28),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.data,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final ResponsivePageData data;
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final btnSide = data.sr(28).clamp(26.0, 32.0);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F2),
        borderRadius: BorderRadius.circular(btnSide / 2),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            side: btnSide,
            icon: Icons.remove_rounded,
            onTap: onDecrement,
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: data.sx(28)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF0A0A0A),
                  fontWeight: FontWeight.w700,
                  fontSize: data.sp(13).clamp(11.0, 14.0),
                ),
              ),
            ),
          ),
          _StepperButton(
            side: btnSide,
            icon: Icons.add_rounded,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.side,
    required this.icon,
    required this.onTap,
  });

  final double side;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: side,
          height: side,
          child: Icon(icon, size: side * 0.55, color: AppColors.primaryGrStart),
        ),
      ),
    );
  }
}

class _ArchitecturePaymentTermsCard extends StatelessWidget {
  const _ArchitecturePaymentTermsCard({
    required this.data,
    required this.fullSubtotalPkr,
    required this.termAmounts,
    required this.selectedTerm,
    required this.onTermSelected,
    required this.formatPkr,
  });

  final ResponsivePageData data;
  final int fullSubtotalPkr;
  final List<int> termAmounts;
  final ArchitecturePaymentTerm selectedTerm;
  final ValueChanged<ArchitecturePaymentTerm> onTermSelected;
  final String Function(int) formatPkr;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(16).clamp(12.0, 18.0);
    final terms = ArchitecturePaymentTerm.values;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HomeOwnerMintSheetColors.innerCardBorder),
      ),
      padding: EdgeInsets.all(data.sx(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Full architecture price · ${formatPkr(fullSubtotalPkr)}',
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: data.sp(12).clamp(11.0, 13.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(10)),
          for (var i = 0; i < terms.length; i++) ...[
            if (i > 0) SizedBox(height: data.sy(8)),
            _ArchitecturePaymentTermTile(
              data: data,
              term: terms[i],
              amountLabel: formatPkr(termAmounts[i]),
              selected: selectedTerm == terms[i],
              onTap: () => onTermSelected(terms[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArchitecturePaymentTermTile extends StatelessWidget {
  const _ArchitecturePaymentTermTile({
    required this.data,
    required this.term,
    required this.amountLabel,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final ArchitecturePaymentTerm term;
  final String amountLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(12).clamp(10.0, 14.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(12),
          vertical: data.sy(12),
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryGrStart.withValues(alpha: 0.06)
              : const Color(0xFFF7FAF8),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: selected
                ? AppColors.primaryGrStart
                : HomeOwnerMintSheetColors.innerCardBorder,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    term.label,
                    style: TextStyle(
                      color: const Color(0xFF0A0A0A),
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(13).clamp(12.0, 14.0),
                    ),
                  ),
                  SizedBox(height: data.sy(2)),
                  Text(
                    term.description,
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: data.sp(11.5).clamp(10.5, 12.5),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              amountLabel,
              style: TextStyle(
                color: AppColors.primaryGrStart,
                fontWeight: FontWeight.w700,
                fontSize: data.sp(13).clamp(12.0, 14.0),
              ),
            ),
            SizedBox(width: data.sx(10)),
            _RadioDot(selected: selected),
          ],
        ),
      ),
    );
  }
}

class _DeliveryAddressCard extends StatelessWidget {
  const _DeliveryAddressCard({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(16).clamp(12.0, 18.0);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HomeOwnerMintSheetColors.innerCardBorder),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(14),
        vertical: data.sy(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: data.sr(38).clamp(32.0, 44.0),
            height: data.sr(38).clamp(32.0, 44.0),
            decoration: BoxDecoration(
              color: AppColors.primaryGrStart.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.place_outlined,
              color: AppColors.primaryGrStart,
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Home',
                  style: TextStyle(
                    color: const Color(0xFF0A0A0A),
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(13).clamp(12.0, 14.0),
                  ),
                ),
                SizedBox(height: data.sy(3)),
                Text(
                  'House 12, Street 4, DHA Phase 5\nLahore, Pakistan',
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: data.sp(12).clamp(11.0, 13.0),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Address editing coming soon.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Change',
              style: TextStyle(
                color: AppColors.primaryGrStart,
                fontWeight: FontWeight.w600,
                fontSize: data.sp(12).clamp(11.0, 13.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.data,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(14).clamp(10.0, 16.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(14),
          vertical: data.sy(12),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: selected
                ? AppColors.primaryGrStart
                : HomeOwnerMintSheetColors.innerCardBorder,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: data.sr(36).clamp(30.0, 40.0),
              height: data.sr(36).clamp(30.0, 40.0),
              decoration: BoxDecoration(
                color: AppColors.primaryGrStart.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppColors.primaryGrStart,
                size: data.sr(20).clamp(18.0, 22.0),
              ),
            ),
            SizedBox(width: data.sx(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: const Color(0xFF0A0A0A),
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(13).clamp(12.0, 14.0),
                    ),
                  ),
                  SizedBox(height: data.sy(2)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: data.sp(11.5).clamp(10.5, 12.5),
                    ),
                  ),
                ],
              ),
            ),
            _RadioDot(selected: selected),
          ],
        ),
      ),
    );
  }
}

/// Dummy company account for checkout — replace with CMS / remote config later.
class _CompanyBankDetailsCard extends StatelessWidget {
  const _CompanyBankDetailsCard({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(14).clamp(12.0, 16.0);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(14)),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAF8),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HomeOwnerMintSheetColors.innerCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: data.sr(18).clamp(16.0, 20.0),
                color: AppColors.primaryGrStart.withValues(alpha: 0.9),
              ),
              SizedBox(width: data.sx(8)),
              Text(
                'Company account',
                style: TextStyle(
                  color: const Color(0xFF0A0A0A),
                  fontWeight: FontWeight.w700,
                  fontSize: data.sp(13).clamp(12.0, 14.0),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          _BankDetailRow(
            data: data,
            label: 'Account title',
            value: 'GetEstimates PK (Pvt) Ltd.',
          ),
          SizedBox(height: data.sy(8)),
          _BankDetailRow(
            data: data,
            label: 'Bank name',
            value: 'Meezan Bank Limited',
          ),
          SizedBox(height: data.sy(8)),
          _BankDetailRow(
            data: data,
            label: 'Account number',
            value: '0123-4567890-001',
          ),
          SizedBox(height: data.sy(8)),
          _BankDetailRow(
            data: data,
            label: 'IBAN',
            value: 'PK36MEZN0001234567890123',
          ),
          SizedBox(height: data.sy(8)),
          _BankDetailRow(
            data: data,
            label: 'Branch',
            value: 'DHA Phase 5, Lahore',
          ),
          SizedBox(height: data.sy(10)),
          Text(
            'Use your order reference in the transfer narration when available. '
            'These details are sample data for development.',
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: data.sp(11).clamp(10.0, 12.5),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _BankDetailRow extends StatelessWidget {
  const _BankDetailRow({
    required this.data,
    required this.label,
    required this.value,
  });

  final ResponsivePageData data;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: AppColors.mutedText,
      fontSize: data.sp(11.5).clamp(10.5, 12.5),
      fontWeight: FontWeight.w500,
    );
    final valueStyle = TextStyle(
      color: const Color(0xFF0A0A0A),
      fontSize: data.sp(12.5).clamp(11.5, 14.0),
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: data.sx(112).clamp(100.0, 120.0),
          child: Text(label, style: labelStyle),
        ),
        Expanded(child: Text(value, style: valueStyle)),
      ],
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? AppColors.primaryGrStart
              : HomeOwnerMintSheetColors.innerCardBorder,
          width: 1.6,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppColors.primaryGrStart,
                shape: BoxShape.circle,
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.data,
    required this.leadItem,
    required this.hasArchitectureItems,
    required this.selectedArchitectureTerm,
    required this.termAmountLabel,
    required this.taxSummaryLabel,
    required this.taxAmountLabel,
    required this.totalLabel,
    required this.paymentMethodSelected,
  });

  final ResponsivePageData data;
  final CartItem? leadItem;
  final bool hasArchitectureItems;
  final ArchitecturePaymentTerm selectedArchitectureTerm;
  final String termAmountLabel;
  final String taxSummaryLabel;
  final String taxAmountLabel;
  final String totalLabel;
  final bool paymentMethodSelected;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(16).clamp(12.0, 18.0);
    final imageSide = data.sr(72).clamp(64.0, 80.0);
    final item = leadItem;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HomeOwnerMintSheetColors.innerCardBorder),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(14),
        vertical: data.sy(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Order summary',
            style: TextStyle(
              color: const Color(0xFF0A0A0A),
              fontWeight: FontWeight.w600,
              fontSize: data.sp(13).clamp(12.0, 14.0),
            ),
          ),
          if (item != null) ...[
            SizedBox(height: data.sy(12)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  child: SizedBox(
                    width: imageSide,
                    height: imageSide,
                    child: item.imageAsset != null
                        ? Image.asset(
                            item.imageAsset!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _CartItemImageFallback(),
                          )
                        : (item.previewImageUrl != null &&
                              item.previewImageUrl!.trim().isNotEmpty)
                        ? FirestoreImage(
                            uri: item.previewImageUrl!.trim(),
                            fit: BoxFit.cover,
                            placeholder: const _CartItemImageFallback(),
                          )
                        : const _CartItemImageFallback(),
                  ),
                ),
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: data.sy(2)),
                    child: Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFF0A0A0A),
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(14).clamp(12.0, 15.0),
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: data.sy(12)),
          if (hasArchitectureItems) ...[
            _SummaryRow(
              data: data,
              label: selectedArchitectureTerm.label,
              value: termAmountLabel,
            ),
            SizedBox(height: data.sy(4)),
            Text(
              selectedArchitectureTerm.description,
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: data.sp(11.5).clamp(10.5, 12.5),
                height: 1.35,
              ),
            ),
          ] else
            _SummaryRow(
              data: data,
              label: 'Subtotal',
              value: termAmountLabel,
            ),
          SizedBox(height: data.sy(10)),
          _SummaryRow(
            data: data,
            label: taxSummaryLabel,
            value: taxAmountLabel,
          ),
          if (!paymentMethodSelected) ...[
            SizedBox(height: data.sy(4)),
            Text(
              '5% on card · 13% on bank transfer',
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: data.sp(11).clamp(10.0, 12.0),
              ),
            ),
          ],
          SizedBox(height: data.sy(10)),
          Container(height: 1, color: HomeOwnerMintSheetColors.innerCardBorder),
          SizedBox(height: data.sy(10)),
          _SummaryRow(
            data: data,
            label: 'Total',
            value: totalLabel,
            isTotal: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.data,
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  final ResponsivePageData data;
  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: isTotal ? const Color(0xFF0A0A0A) : AppColors.mutedText,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
              fontSize: data.sp(isTotal ? 14 : 13).clamp(11.5, 15.0),
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isTotal
                ? AppColors.primaryGrStart
                : const Color(0xFF0A0A0A),
            fontWeight: FontWeight.w700,
            fontSize: data.sp(isTotal ? 16 : 13).clamp(11.5, 17.0),
          ),
        ),
      ],
    );
  }
}

class _PlaceOrderBar extends StatelessWidget {
  const _PlaceOrderBar({
    required this.data,
    required this.totalLabel,
    required this.itemCount,
    required this.placing,
    required this.onPlace,
  });

  final ResponsivePageData data;
  final String totalLabel;
  final int itemCount;
  final bool placing;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final safeBottom = _checkoutSafeBottom(data);
    return Container(
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(12),
        data.sx(16),
        data.sy(12) + safeBottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 18,
            offset: Offset(0, -6),
          ),
        ],
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total',
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: data.sp(11).clamp(10.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    totalLabel,
                    style: TextStyle(
                      color: const Color(0xFF0A0A0A),
                      fontWeight: FontWeight.w700,
                      fontSize: data.sp(18).clamp(15.0, 20.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: data.sx(10)),
          _PrimaryGradientButton(
            data: data,
            shrinkWrap: true,
            label: placing
                ? 'Placing order…'
                : 'Place order ($itemCount item${itemCount == 1 ? '' : 's'})',
            onTap: placing ? null : onPlace,
            loading: placing,
          ),
        ],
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
    this.shrinkWrap = false,
  });

  final ResponsivePageData data;
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final radius = data.sr(14).clamp(12.0, 18.0);
    return Opacity(
      opacity: disabled && !loading ? 0.6 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            height: data.sy(shrinkWrap ? 44 : 48).clamp(40.0, 52.0),
            padding: shrinkWrap
                ? EdgeInsets.symmetric(horizontal: data.sx(12).clamp(10.0, 14.0))
                : null,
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
                      fontSize: data
                          .sp(shrinkWrap ? 12.5 : 14)
                          .clamp(11.5, 15.5),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

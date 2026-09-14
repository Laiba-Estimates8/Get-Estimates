import 'dart:async';
import 'dart:convert';
import 'package:app/features/estimates/shared/data/repositories/firestore_product_pricing_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/product_pricing_repository.dart';
import 'package:app/features/estimates/shared/presentation/cubit/product_pricing_cubit.dart';
import 'package:app/features/estimates/shared/data/repositories/pdf_estimate_export_repository.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';

class _Prices implements ProductPricingRepository {
  final stream = StreamController<double?>.broadcast();
  String? productId;
  @override
  Stream<double?> watchRate(String id, {String? pillarLabel}) {
    productId = id;
    return stream.stream;
  }
}

void main() {
  test(
    'product rates honor pillar variants and reject missing or withdrawn prices',
    () {
      final row = <String, dynamic>{
        'status': 'active',
        'materialPricePerSqft': 150,
        'materialPricesByPillar': {
          'with_ms_pillar': 250,
          'without_ms_pillar': 200,
        },
      };
      expect(FirestoreProductPricingRepository.rateFromData(row), 150);
      expect(
        FirestoreProductPricingRepository.rateFromData(
          row,
          pillarLabel: 'With MS Pillar',
        ),
        250,
      );
      expect(
        FirestoreProductPricingRepository.rateFromData(
          row,
          pillarLabel: 'Without MS Pillar',
        ),
        200,
      );
      expect(
        FirestoreProductPricingRepository.rateFromData({
          'materialPricePerSqft': 150,
        }, pillarLabel: 'With MS Pillar'),
        isNull,
      );
      expect(
        FirestoreProductPricingRepository.rateFromData({
          ...row,
          'status': 'deleted',
        }),
        isNull,
      );
      expect(
        FirestoreProductPricingRepository.rateFromData({
          ...row,
          'materialPricePerSqft': double.infinity,
        }),
        isNull,
      );
    },
  );
  test(
    'panel selection retains product, dimensions, quantity and remote image',
    () {
      final action = const BuildInspirationProductSelectionActionUseCase()(
        const InspirationProductDetails(
          designId: 'gallery_item',
          title: 'Panel',
          productId: 'product',
          flowKind: 'aluminumPanel',
          aluminumLengthText: '10ft 6in',
          aluminumHeightText: '9ft',
          aluminumPanelCount: 2,
          previewImageUrl: 'https://example.test/panel.jpg',
        ),
      );
      expect(action.arguments['productId'], 'product');
      expect(action.arguments['length'], '10ft 6in');
      expect(action.arguments['height'], '9ft');
      expect(action.arguments['panelCount'], 2);
      expect(
        action.arguments['previewImageAsset'],
        'https://example.test/panel.jpg',
      );
      expect(
        WardrobePanelProductEstimate.totalPkr(
          widthFt: FeetInchesConverter.parseFeet('10ft 6in'),
          heightFt: 9,
          pricePerSqft: 150,
        ),
        14175,
      );
    },
  );

  test(
    'panel rate follows canonical product and clears on read failure',
    () async {
      final repository = _Prices();
      final cubit = ProductPricingCubit(WatchProductPriceUseCase(repository));
      await cubit.load('product');
      expect(repository.productId, 'product');
      expect(cubit.state, isNull);
      repository.stream.add(150);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, 150);
      repository.stream.addError(StateError('permission denied'));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, isNull);
      await cubit.close();
      await repository.stream.close();
    },
  );

  test('estimate exporter generates a real PDF', () async {
    final bytes = await PdfEstimateExportRepository.buildPdf(
      title: 'Panel estimate',
      rows: {'Total': 'PKR 14175.00'},
    );
    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    expect(bytes.length, greaterThan(500));
  });
}

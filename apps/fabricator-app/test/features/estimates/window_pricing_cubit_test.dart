import 'dart:async';
import 'package:app/features/estimates/windows/domain/window_pricing_repository.dart';
import 'package:app/features/estimates/windows/presentation/cubit/window_pricing_cubit.dart';
import 'package:app/features/estimates/shared/domain/entities/window_estimate_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';

class _Pricing implements WindowPricingRepository {
  final events = StreamController<MaterialPricingDoc>.broadcast();
  @override
  Stream<MaterialPricingDoc> watch() => events.stream;
}

void main() {
  test(
    'Fabricator prices use the shared Homeowner formula and react to Admin rates',
    () async {
      final repo = _Pricing();
      final cubit = WindowPricingCubit(WatchWindowPricingUseCase(repo));
      final window = {
        'width': '10.5ft',
        'height': '9ft',
        'gauge': '1.2mm',
        'glass_type': 'Non Tempered',
        'glazing_index': 0,
        'glass_thickness': '6mm',
        'frame_color_index': 1,
        'glass_color_index': 0,
        'window_type_id': 'sliding',
        'window_panel_count': 3,
        'has_mesh': true,
      };
      cubit.load('Aluminum', [window, window]);
      expect(cubit.state.ready, false);
      final doc = MaterialPricingDoc.fromFirestore({});
      repo.events.add(doc);
      await Future<void>.delayed(Duration.zero);
      final expected =
          WindowEstimateMaterialPricing.allBrandTotalsAcrossWindows(
            doc: doc,
            materialType: 'Aluminum',
            windowEstimates: [window, window],
          );
      expect(cubit.state.rows, expected);
      expect(cubit.state.total, expected.first.total);
      expect(cubit.state.ready, true);
      repo.events.addError(StateError('unavailable'));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.ready, false);
      expect(cubit.state.total, 0);
      cubit.load('Aluminum', [
        {'width': '0ft', 'height': '9ft'},
      ]);
      repo.events.add(doc);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.ready, false);
      await cubit.close();
      await repo.events.close();
    },
  );

  test(
    'saved window mapping retains opening, mesh, origin and panel pricing inputs',
    () {
      final raw = {
        'width': '10.5ft',
        'height': '9ft',
        'has_mesh': true,
        'window_type_id': 'hinged',
        'panel_configuration': '2 Panels',
        'material_origin': 'Pakistan',
      };
      final restored = WindowEstimateDraft.fromJson(
        raw,
      ).copyWith(windowName: 'Edited').toJson();
      for (final entry in raw.entries) {
        expect(restored[entry.key], entry.value);
      }
      expect(restored['window_name'], 'Edited');
    },
  );

  test('correct and legacy tempered labels select the same pricing branch', () {
    for (final value in ['Tempered', 'Tampered', ' TEMPERED ']) {
      expect(WindowEstimateMaterialPricing.isGlassTempered(value), true);
    }
    for (final value in [
      'Non-Tempered',
      'Non Tampered',
      'Non Tempered',
      null,
    ]) {
      expect(WindowEstimateMaterialPricing.isGlassTempered(value), false);
    }
    final doc = MaterialPricingDoc.fromFirestore({});
    final estimate = {
      'width': '10ft',
      'height': '9ft',
      'glass_thickness': '6mm',
      'glass_color_index': 0,
    };
    expect(
      WindowEstimateMaterialPricing.glassTotalV2(
        doc,
        {...estimate, 'glass_type': 'Tempered'},
        90,
        'Aluminum',
      ),
      WindowEstimateMaterialPricing.glassTotalV2(
        doc,
        {...estimate, 'glass_type': 'Tampered'},
        90,
        'Aluminum',
      ),
    );
  });
}

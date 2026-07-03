import 'package:app/features/estimates/shared/domain/entities/estimate_route_payloads.dart';
import 'package:app/features/estimates/shared/domain/entities/window_estimate_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('estimate preview payload round-trips from route object', () {
    const payload = EstimatePreviewRoutePayload(
      designId: 'window-1',
      title: 'Kitchen Window',
      previewImageAsset: 'assets/images/window.png',
      dateText: 'Jul 03, 2026',
    );

    final restored = EstimatePreviewRoutePayload.fromObject(payload);

    expect(restored.designId, 'window-1');
    expect(restored.title, 'Kitchen Window');
    expect(restored.previewImageAsset, 'assets/images/window.png');
    expect(restored.dateText, 'Jul 03, 2026');
  });

  test('window details payload preserves typed drafts and selection', () {
    final payload = WindowEstimateDetailsRoutePayload(
      windowDrafts: <WindowEstimateDraft>[
        const WindowEstimateDraft(
          windowName: 'Bedroom',
          width: '4ft',
          height: '5ft',
          glazingIndex: 1,
          isGeorgianBarEnabled: false,
          georgianBarDesignIndex: null,
          frameWidth: '70mm',
          frameColorIndex: 2,
          glassType: 'Tampered',
          glassColorIndex: 1,
          glassThickness: '50mm',
          gauge: '1.6mm',
        ),
      ],
      selectedWindowIndex: 0,
      materialType: 'Aluminum',
      folderIconId: 'folder_open_rounded',
    );

    final restored = WindowEstimateDetailsRoutePayload.fromObject(payload);

    expect(restored.windowCount, 1);
    expect(restored.selectedWindowIndex, 0);
    expect(restored.materialType, 'Aluminum');
    expect(restored.folderIconId, 'folder_open_rounded');
    expect(restored.windowDrafts.single.windowName, 'Bedroom');
    expect(restored.windowDrafts.single.glassType, 'Tampered');
  });

  test('window type payload restores typed drafts for next estimate step', () {
    final payload = WindowEstimateTypeRoutePayload(
      windowDrafts: <WindowEstimateDraft>[
        WindowEstimateDraft.defaults().copyWith(windowName: 'Window A'),
        WindowEstimateDraft.defaults().copyWith(windowName: 'Window B'),
      ],
      materialType: 'UPVC',
    );

    final restored = WindowEstimateTypeRoutePayload.fromObject(payload);

    expect(restored.materialType, 'UPVC');
    expect(restored.windowDrafts, hasLength(2));
    expect(restored.windowDrafts.first.displayLabel(0), 'Window A');
    expect(restored.windowDrafts.last.displayLabel(1), 'Window B');
  });
}

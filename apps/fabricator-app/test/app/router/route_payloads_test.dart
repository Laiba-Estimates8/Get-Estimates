import 'package:app/core/router/route_payloads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('submit bid payload parses typed extras', () {
    const payload = SubmitBidRoutePayload(
      projectId: 'project-1',
      customerBudget: 420000,
      projectTitle: 'Kitchen Windows',
      readOnly: true,
    );

    final parsed = SubmitBidRoutePayload.fromObject(payload);

    expect(parsed.projectId, 'project-1');
    expect(parsed.customerBudget, 420000);
    expect(parsed.projectTitle, 'Kitchen Windows');
    expect(parsed.readOnly, isTrue);
  });

  test('bid chat payload falls back to legacy map extras', () {
    final parsed = BidChatRoutePayload.fromObject(const <String, dynamic>{
      'bidProjectId': 'bid-7',
      'vendorId': 'vendor-3',
      'peerTitle': 'Customer',
    });

    expect(parsed.bidProjectId, 'bid-7');
    expect(parsed.vendorId, 'vendor-3');
    expect(parsed.peerTitle, 'Customer');
  });

  test('fabricator origin payload parses typed extras', () {
    const payload = FabricatorOriginRoutePayload(
      popRoute: '/role/fabricator/interface',
    );

    final parsed = FabricatorOriginRoutePayload.fromObject(payload);

    expect(parsed.popRoute, '/role/fabricator/interface');
  });

  test('window estimate details payload serializes route arguments', () {
    const payload = WindowEstimateDetailsRoutePayload(
      windowCount: 3,
      materialType: 'UPVC',
      materialOrigin: 'Belgium',
      estimateName: 'Front Windows',
      folderIconId: 'folder-default',
    );

    expect(payload.toArgumentsMap(), <String, dynamic>{
      'windowCount': 3,
      'materialType': 'UPVC',
      'materialOrigin': 'Belgium',
      'estimateName': 'Front Windows',
      'folderIconId': 'folder-default',
    });
  });

  test('inspiration gallery payload parses legacy map extras', () {
<<<<<<< HEAD
    final parsed = InspirationGalleryRoutePayload.fromObject(
      const <String, dynamic>{
        'flowKind': 'windowEstimate',
        'windowTypeId': 'sliding_window',
        'materialType': 'UPVC',
        'selectedWindowIndex': 2,
      },
    );
=======
    final parsed =
        InspirationGalleryRoutePayload.fromObject(const <String, dynamic>{
          'flowKind': 'windowEstimate',
          'windowTypeId': 'sliding_window',
          'materialType': 'UPVC',
          'selectedWindowIndex': 2,
        });
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

    expect(parsed.flowKind, 'windowEstimate');
    expect(parsed.windowTypeId, 'sliding_window');
    expect(parsed.materialType, 'UPVC');
    expect(parsed.selectedWindowIndex, 2);
  });

  test('inspiration product details payload preserves typed extras', () {
    const payload = InspirationProductDetailsRoutePayload(
      designId: 'design-1',
      title: 'Pattern',
      flowKind: 'aluminumPanel',
      panelCount: 2,
      selectedPanelIndex: 1,
      galleryImageUrls: ['https://example.com/a.jpg'],
    );

    final parsed = InspirationProductDetailsRoutePayload.fromObject(payload);

    expect(parsed.designId, 'design-1');
    expect(parsed.title, 'Pattern');
    expect(parsed.flowKind, 'aluminumPanel');
    expect(parsed.panelCount, 2);
    expect(parsed.selectedPanelIndex, 1);
    expect(parsed.galleryImageUrls, ['https://example.com/a.jpg']);
  });
}

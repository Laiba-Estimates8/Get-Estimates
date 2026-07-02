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
}


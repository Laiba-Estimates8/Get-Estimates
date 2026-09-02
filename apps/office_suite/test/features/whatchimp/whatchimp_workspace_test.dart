import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/repositories/whatchimp_repository.dart';
import 'package:office_suite/features/whatchimp/presentation/pages/whatchimp_workspace_page.dart';

class _FakeRepository implements WhatChimpRepository {
  @override
  Future<WhatChimpProviderSnapshot> loadProviderSnapshot() async =>
      const WhatChimpProviderSnapshot(
        connected: true,
        subscribers: [
          {'id': 1, 'name': 'Customer'},
        ],
      );

  @override
  Stream<WhatChimpOverview> watchOverview() => Stream.value(
    const WhatChimpOverview(
      totalConversations: 12,
      unread: 3,
      uniqueAudience: 9,
      channelCounts: {'WhatsApp': 7, 'Website': 5},
    ),
  );
}

void main() {
  test('workspace exposes every management section', () {
    expect(
      WhatChimpSection.values.map((section) => section.label),
      containsAll(<String>[
        'Overview',
        'Inbox',
        'Audience',
        'Campaigns',
        'Automation',
        'AI Studio',
        'Channels',
        'Analytics',
      ]),
    );
  });

  test('channel catalog distinguishes live and credential-gated sources', () {
    final byId = {
      for (final channel in whatChimpChannelCatalog) channel.id: channel,
    };

    for (final id in ['website', 'homeowner', 'fabricator', 'whatsapp']) {
      expect(byId[id]?.state, WhatChimpConnectionState.live, reason: id);
    }
    for (final id in [
      'facebook',
      'instagram',
      'telegram',
      'linkedin',
      'tiktok',
      'x',
      'email',
      'sms',
    ]) {
      expect(
        byId[id]?.state,
        WhatChimpConnectionState.configurationRequired,
        reason: id,
      );
    }
  });

  testWidgets('workspace renders live overview and all section controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: WhatChimpWorkspacePage(repository: _FakeRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('WhatChimp Operations'), findsOneWidget);
    expect(find.text('12 conversations'), findsOneWidget);
    expect(find.text('3 unread'), findsOneWidget);
    expect(find.text('AI Studio'), findsWidgets);

    await tester.drag(find.byType(ListView).first, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Channels'), findsWidgets);
  });
}

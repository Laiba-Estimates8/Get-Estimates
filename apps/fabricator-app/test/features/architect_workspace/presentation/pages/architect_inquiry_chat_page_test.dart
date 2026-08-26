import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_inquiry_chat_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('architect conversation opens as a full-screen page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const inquiry = ArchitectInquiry(
      id: 'inquiry-1',
      homeownerName: 'Homeowner',
      projectTitle: 'House design',
      projectType: 'Architecture',
      location: 'Lahore',
      status: 'new',
      description: '',
      homeownerUid: 'homeowner-1',
      architectUid: 'architect-1',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: ArchitectInquiryChatPage(
          inquiry: inquiry,
          messageSnapshots: Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Homeowner'), findsOneWidget);
    expect(find.text('House design · online conversation'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

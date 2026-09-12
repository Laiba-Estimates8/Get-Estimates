import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_catalog/get_estimates_catalog.dart';

class FakeRepository implements ProductCreatorRepository {
  final rows = <String, StreamController<ProductCreator>>{};
  @override
  Stream<ProductCreator> watch(String id) => rows
      .putIfAbsent(id, () => StreamController<ProductCreator>.broadcast())
      .stream;
}

void main() {
  testWidgets('platform branding never verifies an unverified designer', (
    tester,
  ) async {
    final repository = FakeRepository();
    final cubit = ProductCreatorCubit(WatchProductCreator(repository));
    await cubit.load('design');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductCreatorView(
            cubit: cubit,
            platformVerified: true,
            platformAvatar: const SizedBox(key: ValueKey('platform-logo')),
          ),
        ),
      ),
    );
    repository.rows['design']!.add(const ProductCreator());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('platform-logo')), findsOneWidget);
    expect(find.byTooltip('Verified Get Estimates'), findsOneWidget);
    repository.rows['design']!.add(
      const ProductCreator(uid: 'd', designer: true, name: 'Designer'),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('platform-logo')), findsNothing);
    expect(find.byIcon(Icons.verified), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await cubit.close();
      await repository.rows['design']!.close();
    });
  });
  test(
    'transient source error retains the last creator instead of a blank footer',
    () async {
      final repository = FakeRepository();
      final cubit = ProductCreatorCubit(WatchProductCreator(repository));
      await cubit.load('design');
      repository.rows['design']!.add(
        const ProductCreator(uid: 'owner', designer: true, name: 'Designer'),
      );
      await Future<void>.delayed(Duration.zero);
      repository.rows['design']!.addError(StateError('offline'));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state?.uid, 'owner');
      await cubit.close();
      await repository.rows['design']!.close();
    },
  );
  test(
    'resolves both old designer uploads and canonical published ownership',
    () {
      expect(ProductCreator.owner({'uid': 'd1', 'role': 'architect'}), 'd1');
      expect(
        ProductCreator.owner({'creatorUid': 'd2', 'creatorRole': 'designer'}),
        'd2',
      );
      expect(ProductCreator.owner({'uid': 'admin', 'role': 'admin'}), '');
    },
  );
  test(
    'badge requires approved account, verification and complete profile',
    () {
      final data = {
        'profileName': 'Designer One',
        'profilePhotoUrl': 'https://example.com/avatar.jpg',
        'verificationStatus': 'approved',
        'accountStatus': 'approved',
        'profileComplete': true,
      };
      final creator = ProductCreator.profile('d', data);
      expect(creator.name, 'Designer One');
      expect(creator.avatar, 'https://example.com/avatar.jpg');
      expect(creator.verified, true);
      expect(
        ProductCreator.profile('d', {
          ...data,
          'accountStatus': 'suspended',
        }).verified,
        false,
      );
      expect(
        ProductCreator.profile('d', {
          ...data,
          'verificationStatus': 'rejected',
        }).verified,
        false,
      );
      expect(ProductCreator.profile('d', {}).name, 'Designer');
    },
  );
  testWidgets(
    'shared footer follows verification updates and replaces platform identity',
    (tester) async {
      final repository = FakeRepository();
      final cubit = ProductCreatorCubit(WatchProductCreator(repository));
      await cubit.load('design');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 230, child: ProductCreatorView(cubit: cubit)),
          ),
        ),
      );
      repository.rows['design']!.add(
        const ProductCreator(
          uid: 'd',
          designer: true,
          name: 'Designer One',
          verified: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Designer One'), findsOneWidget);
      expect(find.text('Get Estimates'), findsNothing);
      expect(find.byTooltip('Verified Designer'), findsOneWidget);
      repository.rows['design']!.add(
        const ProductCreator(uid: 'd', designer: true, name: 'Designer One'),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Verified Designer'), findsNothing);
      repository.rows['design']!.add(const ProductCreator(available: false));
      await tester.pumpAndSettle();
      expect(find.text('This listing is no longer available.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await cubit.close();
        await repository.rows['design']!.close();
      });
    },
  );
}

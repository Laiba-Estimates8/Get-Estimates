import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'product_creator.dart';
import 'product_creator_cubit.dart';

ProductCreatorCubit createProductCreatorCubit() => ProductCreatorCubit(
  WatchProductCreator(
    FirestoreProductCreatorRepository(FirebaseFirestore.instance),
  ),
);

class FirestoreProductCreatorRepository implements ProductCreatorRepository {
  FirestoreProductCreatorRepository(this.firestore);
  final FirebaseFirestore firestore;
  @override
  Stream<ProductCreator> watch(String designId) {
    var collection = 'inspiration_gallery';
    var id = designId;
    for (final entry in {
      'gallery_': 'inspiration_gallery',
      'product:': 'products',
      'product_': 'products',
    }.entries) {
      if (id.startsWith(entry.key)) {
        collection = entry.value;
        id = id.substring(entry.key.length);
        break;
      }
    }
    if (id.isEmpty || id.contains('/'))
      return Stream.value(const ProductCreator(available: false));
    late StreamController<ProductCreator> controller;
    StreamSubscription? sourceSubscription, profileSubscription;
    var generation = 0;
    controller = StreamController(
      onListen: () {
        sourceSubscription = firestore
            .collection(collection)
            .doc(id)
            .snapshots()
            .listen((snapshot) async {
              final current = ++generation;
              await profileSubscription?.cancel();
              if (controller.isClosed || current != generation) return;
              final data = snapshot.data();
              if (data == null ||
                  ![
                    '',
                    'active',
                    'published',
                  ].contains('${data['status'] ?? ''}'.toLowerCase())) {
                controller.add(const ProductCreator(available: false));
                return;
              }
              final uid = ProductCreator.owner(data);
              if (uid.isEmpty) {
                controller.add(const ProductCreator());
                return;
              }
              controller.add(
                ProductCreator(uid: uid, designer: true, name: 'Designer'),
              );
              profileSubscription = firestore
                  .collection('architect_public_profiles')
                  .doc(uid)
                  .snapshots()
                  .listen(
                    (profile) {
                      if (!controller.isClosed && current == generation) {
                        controller.add(
                          ProductCreator.profile(uid, profile.data() ?? {}),
                        );
                      }
                    },
                    onError: (Object _) {
                      if (!controller.isClosed && current == generation) {
                        controller.add(
                          ProductCreator(
                            uid: uid,
                            designer: true,
                            name: 'Designer',
                          ),
                        );
                      }
                    },
                  );
            }, onError: controller.addError);
      },
      onCancel: () async {
        generation++;
        await sourceSubscription?.cancel();
        await profileSubscription?.cancel();
      },
    );
    return controller.stream;
  }
}

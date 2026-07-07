import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/features/estimates/shared/data/services/home_owner_category_backend_service.dart';
import 'package:app/features/space_designer/data/repositories/space_designer_repository_impl.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:flutter/material.dart';

final SpaceDesignerRepositoryImpl _spaceDesignerRepository =
    SpaceDesignerRepositoryImpl(HomeOwnerCategoryBackendService());

Future<List<SpaceRoom>> loadSpaceDesignerRooms() {
  return _spaceDesignerRepository.loadRooms();
}

Future<void> warmSpaceDesignerRoomImages(
  BuildContext context,
  Iterable<SpaceRoom> rooms,
) {
  return FirestoreImagePrecache.warmUris(
    context,
    rooms.map((room) => room.imageUrl ?? ''),
    limit: 16,
    logicalTileSize: 120,
  );
}

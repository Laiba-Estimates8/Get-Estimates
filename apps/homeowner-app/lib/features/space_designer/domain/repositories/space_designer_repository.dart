import 'package:app/features/space_designer/domain/entities/space_room.dart';

abstract class SpaceDesignerRepository {
  Future<List<SpaceRoom>> loadRooms();
}

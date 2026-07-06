import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:app/features/space_designer/domain/repositories/space_designer_repository.dart';

class LoadSpaceRoomsUseCase {
  LoadSpaceRoomsUseCase(this._repository);

  final SpaceDesignerRepository _repository;

  Future<List<SpaceRoom>> call() => _repository.loadRooms();
}

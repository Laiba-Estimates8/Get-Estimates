import 'package:app/core/fabricator/fabricator_user_state_repository.dart';

class ResolvePostAuthRouteUseCase {
  ResolvePostAuthRouteUseCase(this._repository);

  final FabricatorUserStateRepository _repository;

  Future<String> call({String? uid}) {
    return _repository.routeForCurrentUser(uid: uid);
  }
}

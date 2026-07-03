import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';

class ResolvePostAuthRouteUseCase {
  ResolvePostAuthRouteUseCase(this._repository);

  final AuthRouteRepository _repository;

  Future<String> call({String? uid}) {
    return _repository.routeForCurrentUser(uid: uid);
  }
}

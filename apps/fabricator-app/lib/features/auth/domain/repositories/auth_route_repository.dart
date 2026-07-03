import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';

abstract class AuthRouteRepository {
  Future<String> routeForCurrentUser({String? uid});

  Future<FabricatorAuthAccessState> accessStateForCurrentUser({String? uid});
}

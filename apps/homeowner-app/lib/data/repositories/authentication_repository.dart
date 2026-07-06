import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';

class AuthenticationRepository extends HomeownerAuthRepositoryImpl {
  AuthenticationRepository({super.auth});

  static final AuthenticationRepository instance = AuthenticationRepository();
}

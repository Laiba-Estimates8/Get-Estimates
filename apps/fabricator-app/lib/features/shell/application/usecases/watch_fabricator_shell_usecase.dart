import 'package:app/core/result/result.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';

class WatchFabricatorShellUseCase {
  WatchFabricatorShellUseCase(this._repository);

  final FabricatorShellRepository _repository;

  Stream<Result<FabricatorShellSnapshot>> call() {
    return _repository.watchShellSnapshot();
  }
}

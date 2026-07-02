import 'package:app/core/result/result.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';

abstract class FabricatorShellRepository {
  Stream<Result<FabricatorShellSnapshot>> watchShellSnapshot();
}

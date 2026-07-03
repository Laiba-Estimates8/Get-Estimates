import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';

class ShellLocalDataSource {
  FabricatorShellSnapshot? _snapshot;

  FabricatorShellSnapshot? loadSnapshot() => _snapshot;

  Future<void> saveSnapshot(FabricatorShellSnapshot snapshot) async {
    _snapshot = snapshot;
  }

  Future<void> clear() async {
    _snapshot = null;
  }
}

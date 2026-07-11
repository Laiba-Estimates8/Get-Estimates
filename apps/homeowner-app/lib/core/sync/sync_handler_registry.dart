import 'package:app/core/sync/sync_handler.dart';

class SyncHandlerRegistry {
  final Map<String, SyncHandler> _handlersByEntityType =
      <String, SyncHandler>{};

  void register(SyncHandler handler) {
    _handlersByEntityType[handler.entityType] = handler;
  }

  SyncHandler? handlerFor(String entityType) {
    return _handlersByEntityType[entityType];
  }
}

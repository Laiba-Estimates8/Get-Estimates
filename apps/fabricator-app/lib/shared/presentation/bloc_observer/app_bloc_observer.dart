import 'package:app/core/logging/fabricator_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    FabricatorLogger.info('bloc_state_change', <String, Object?>{
      'stateOwner': bloc.runtimeType.toString(),
      'currentState': change.currentState.runtimeType.toString(),
      'nextState': change.nextState.runtimeType.toString(),
    });
    super.onChange(bloc, change);
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    FabricatorLogger.info('bloc_event_transition', <String, Object?>{
      'stateOwner': bloc.runtimeType.toString(),
      'event': transition.event.runtimeType.toString(),
      'currentState': transition.currentState.runtimeType.toString(),
      'nextState': transition.nextState.runtimeType.toString(),
    });
    super.onTransition(bloc, transition);
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    FabricatorLogger.error('bloc_state_error', <String, Object?>{
      'stateOwner': bloc.runtimeType.toString(),
      'errorType': error.runtimeType.toString(),
      'error': error.toString(),
    });
    if (kDebugMode) {
      debugPrint('[BlocError] ${bloc.runtimeType}: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    super.onError(bloc, error, stackTrace);
  }
}

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    FabricatorLogger.info('bloc_state_change', <String, Object?>{
      'owner': bloc.runtimeType.toString(),
      'fromState': change.currentState.runtimeType.toString(),
      'toState': change.nextState.runtimeType.toString(),
      'feature': _featureForBloc(bloc),
      'traceId': FabricatorLogger.activeTraceId,
    });
    super.onChange(bloc, change);
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    FabricatorLogger.info('bloc_event_transition', <String, Object?>{
      'owner': bloc.runtimeType.toString(),
      'event': transition.event.runtimeType.toString(),
      'fromState': transition.currentState.runtimeType.toString(),
      'toState': transition.nextState.runtimeType.toString(),
      'feature': _featureForBloc(bloc),
      'traceId': FabricatorLogger.activeTraceId,
    });
    super.onTransition(bloc, transition);
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    FabricatorLogger.error(
      'bloc_state_error',
      <String, Object?>{
        'owner': bloc.runtimeType.toString(),
        'feature': _featureForBloc(bloc),
        'traceId': FabricatorLogger.activeTraceId,
        'errorType': error.runtimeType.toString(),
        'error': error.toString(),
      },
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }

  String _featureForBloc(BlocBase<dynamic> bloc) {
    final owner = bloc.runtimeType.toString().toLowerCase();
    if (owner.contains('shell') || owner.contains('project')) {
      return 'shell';
    }
    if (owner.contains('notification')) {
      return 'notifications';
    }
    if (owner.contains('auth') || owner.contains('otp')) {
      return 'auth';
    }
    if (owner.contains('profile')) {
      return 'profile';
    }
    if (owner.contains('message') || owner.contains('chat')) {
      return 'messaging';
    }
    return 'state';
  }
}

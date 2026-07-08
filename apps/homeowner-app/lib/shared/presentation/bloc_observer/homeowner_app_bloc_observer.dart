import 'package:app/core/logging/homeowner_logger.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeownerAppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    HomeownerLogger.info('bloc_state_change', <String, Object?>{
      'owner': bloc.runtimeType.toString(),
      'ownerType': bloc.runtimeType.toString(),
      'fromState': change.currentState.runtimeType.toString(),
      'toState': change.nextState.runtimeType.toString(),
      'feature': _featureForBloc(bloc),
      'traceId': HomeownerLogger.activeTraceId,
    });
    super.onChange(bloc, change);
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    HomeownerLogger.error(
      'bloc_state_error',
      <String, Object?>{
        'owner': bloc.runtimeType.toString(),
        'feature': _featureForBloc(bloc),
        'traceId': HomeownerLogger.activeTraceId,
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
    if (owner.contains('auth') ||
        owner.contains('otp') ||
        owner.contains('phone')) {
      return 'auth';
    }
    if (owner.contains('notification')) {
      return 'notifications';
    }
    if (owner.contains('profile')) {
      return 'profile';
    }
    if (owner.contains('project') || owner.contains('bid')) {
      return 'projects';
    }
    if (owner.contains('chat') || owner.contains('message')) {
      return 'messaging';
    }
    if (owner.contains('designer')) {
      return 'space_designer';
    }
    return 'state';
  }
}

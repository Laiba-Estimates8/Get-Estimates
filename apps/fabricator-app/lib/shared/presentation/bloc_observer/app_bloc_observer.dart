import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppBlocObserver extends BlocObserver {
  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[BlocError] ${bloc.runtimeType}: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    super.onError(bloc, error, stackTrace);
  }
}

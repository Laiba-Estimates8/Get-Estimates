import 'package:flutter_bloc/flutter_bloc.dart';

/// In-memory launch state: dismissal never persists across app opens.
class LaunchPromotionCubit extends Cubit<bool> {
  LaunchPromotionCubit() : super(true);

  void appOpened() => emit(true);
  void presented() => emit(false);
}

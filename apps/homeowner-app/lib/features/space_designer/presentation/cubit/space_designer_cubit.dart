import 'package:app/features/space_designer/application/usecases/load_space_rooms_usecase.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class SpaceDesignerState {
  const SpaceDesignerState({
    this.loading = true,
    this.rooms = const <SpaceRoom>[],
    this.error = '',
  });

  final bool loading;
  final List<SpaceRoom> rooms;
  final String error;

  SpaceDesignerState copyWith({
    bool? loading,
    List<SpaceRoom>? rooms,
    String? error,
  }) {
    return SpaceDesignerState(
      loading: loading ?? this.loading,
      rooms: rooms ?? this.rooms,
      error: error ?? this.error,
    );
  }
}

class SpaceDesignerCubit extends Cubit<SpaceDesignerState> {
  SpaceDesignerCubit(this._loadRooms) : super(const SpaceDesignerState());

  final LoadSpaceRoomsUseCase _loadRooms;

  Future<void> load() async {
    emit(state.copyWith(loading: true, error: ''));
    try {
      final rooms = await _loadRooms();
      emit(state.copyWith(loading: false, rooms: rooms, error: ''));
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error'));
    }
  }
}

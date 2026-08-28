import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/resolve_professional_access_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfessionalAccessState {
  const ProfessionalAccessState({this.loading = false, this.resolution});

  final bool loading;
  final ProfessionalAccessResolution? resolution;
}

class ProfessionalAccessCubit extends Cubit<ProfessionalAccessState> {
  ProfessionalAccessCubit(this._resolve)
    : super(const ProfessionalAccessState());

  final ResolveProfessionalAccessUseCase _resolve;

  Future<ProfessionalAccessResolution> check({
    required ProfessionalRole role,
    required ProfessionalAccessPolicy policy,
    bool forceRefresh = false,
  }) async {
    emit(ProfessionalAccessState(loading: true, resolution: state.resolution));
    final resolution = await _resolve(
      role: role,
      policy: policy,
      forceRefresh: forceRefresh,
    );
    emit(ProfessionalAccessState(resolution: resolution));
    return resolution;
  }

  void reset() => emit(const ProfessionalAccessState());
}

import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/resolve_designer_access_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DesignerAccessState {
  const DesignerAccessState({
    this.loading = false,
    this.resolution,
    this.errorMessage,
  });

  final bool loading;
  final ProfessionalAccessResolution? resolution;
  final String? errorMessage;
}

class DesignerAccessCubit extends Cubit<DesignerAccessState> {
  DesignerAccessCubit(this._resolve) : super(const DesignerAccessState());

  final ResolveDesignerAccessUseCase _resolve;

  Future<ProfessionalAccessResolution?> check(
    ProfessionalAccessPolicy policy, {
    bool forceRefresh = false,
  }) async {
    emit(const DesignerAccessState(loading: true));
    try {
      final resolution = await _resolve(policy, forceRefresh: forceRefresh);
      emit(DesignerAccessState(resolution: resolution));
      return resolution;
    } catch (error) {
      emit(
        DesignerAccessState(
          errorMessage:
              'Could not check your account access. Please try again.',
        ),
      );
      return null;
    }
  }
}

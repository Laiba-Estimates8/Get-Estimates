import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/design_image_analysis.dart';

class DesignImageAnalysisState {
  const DesignImageAnalysisState({
    this.loading = false,
    this.result,
    this.error,
  });
  final bool loading;
  final DesignImageAnalysis? result;
  final String? error;
}

class DesignImageAnalysisCubit extends Cubit<DesignImageAnalysisState> {
  DesignImageAnalysisCubit(this.analyze)
    : super(const DesignImageAnalysisState());
  final AnalyzeDesignPictures analyze;
  Future<void> generate(List<String> pictures, String context) async {
    if (state.loading) return;
    emit(const DesignImageAnalysisState(loading: true));
    try {
      final result = await analyze(pictures, context);
      if (!isClosed) emit(DesignImageAnalysisState(result: result));
    } catch (e) {
      if (!isClosed) {
        emit(
          DesignImageAnalysisState(
            error: e is FormatException
                ? e.message
                : 'AI is taking too long or is unavailable. Your description has not changed. Please retry.',
          ),
        );
      }
    }
  }
}

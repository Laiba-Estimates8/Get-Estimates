import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/usecases/watch_whatchimp_overview.dart';
import 'package:office_suite/features/whatchimp/domain/usecases/load_whatchimp_provider_snapshot.dart';

class WhatChimpState {
  const WhatChimpState({
    this.section = WhatChimpSection.overview,
    this.overview = const WhatChimpOverview(),
    this.loading = true,
    this.providerLoading = true,
    this.provider = const WhatChimpProviderSnapshot(),
    this.error,
    this.providerError,
  });

  final WhatChimpSection section;
  final WhatChimpOverview overview;
  final bool loading;
  final bool providerLoading;
  final WhatChimpProviderSnapshot provider;
  final String? error;
  final String? providerError;

  WhatChimpState copyWith({
    WhatChimpSection? section,
    WhatChimpOverview? overview,
    bool? loading,
    bool? providerLoading,
    WhatChimpProviderSnapshot? provider,
    String? error,
    String? providerError,
    bool clearError = false,
    bool clearProviderError = false,
  }) => WhatChimpState(
    section: section ?? this.section,
    overview: overview ?? this.overview,
    loading: loading ?? this.loading,
    providerLoading: providerLoading ?? this.providerLoading,
    provider: provider ?? this.provider,
    error: clearError ? null : error ?? this.error,
    providerError: clearProviderError
        ? null
        : providerError ?? this.providerError,
  );
}

class WhatChimpCubit extends Cubit<WhatChimpState> {
  WhatChimpCubit(this._watchOverview, this._loadProvider)
    : super(const WhatChimpState());

  final WatchWhatChimpOverviewUseCase _watchOverview;
  final LoadWhatChimpProviderSnapshotUseCase _loadProvider;
  StreamSubscription<WhatChimpOverview>? _subscription;

  void start() {
    _subscription?.cancel();
    _subscription = _watchOverview().listen(
      (overview) => emit(
        state.copyWith(overview: overview, loading: false, clearError: true),
      ),
      onError: (Object error) =>
          emit(state.copyWith(loading: false, error: error.toString())),
    );
    refreshProvider();
  }

  Future<void> refreshProvider() async {
    emit(state.copyWith(providerLoading: true, clearProviderError: true));
    try {
      final provider = await _loadProvider();
      emit(
        state.copyWith(
          provider: provider,
          providerLoading: false,
          clearProviderError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(providerLoading: false, providerError: error.toString()),
      );
    }
  }

  void selectSection(WhatChimpSection section) =>
      emit(state.copyWith(section: section));

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

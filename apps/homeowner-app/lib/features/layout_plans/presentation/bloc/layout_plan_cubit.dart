import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/layout_plan.dart';
import '../../domain/layout_plan_repository.dart';
import '../../domain/layout_plan_use_cases.dart';

class LayoutPlanState {
  const LayoutPlanState({
    this.draft,
    this.requests = const [],
    this.versions = const [],
    this.loading = true,
    this.busy = false,
    this.editing = true,
    this.selectedId,
    this.error,
    this.saved = false,
    this.signedIn = false,
    this.versionsLoading = false,
    this.generating = false,
    this.generationError,
  });
  final LayoutDraft? draft;
  final List<LayoutPlanRequest> requests;
  final List<LayoutPlanVersion> versions;
  final bool loading, busy, editing, saved, signedIn, versionsLoading;
  final bool generating;
  final String? selectedId, error, generationError;
  LayoutPlanRequest? get selected {
    for (final request in requests) {
      if (request.id == selectedId) return request;
    }
    return null;
  }

  LayoutPlanState copy({
    LayoutDraft? draft,
    List<LayoutPlanRequest>? requests,
    List<LayoutPlanVersion>? versions,
    bool? loading,
    bool? busy,
    bool? editing,
    String? selectedId,
    bool clearSelection = false,
    String? error,
    bool? saved,
    bool? signedIn,
    bool? versionsLoading,
    bool? generating,
    String? generationError,
    bool clearGenerationError = false,
  }) => LayoutPlanState(
    draft: draft ?? this.draft,
    requests: requests ?? this.requests,
    versions: versions ?? this.versions,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    editing: editing ?? this.editing,
    selectedId: clearSelection ? null : selectedId ?? this.selectedId,
    error: error,
    saved: saved ?? this.saved,
    signedIn: signedIn ?? this.signedIn,
    versionsLoading: versionsLoading ?? this.versionsLoading,
    generating: generating ?? this.generating,
    generationError: clearGenerationError ? null : generationError ?? this.generationError,
  );
}

class LayoutPlanCubit extends Cubit<LayoutPlanState> {
  LayoutPlanCubit(this.repository) : super(const LayoutPlanState());
  final LayoutPlanRepository repository;
  StreamSubscription<List<LayoutPlanRequest>>? _requests;
  StreamSubscription<List<LayoutPlanVersion>>? _versions;
  StreamSubscription<String?>? _auth;
  int _generation = 0;
  int _saveRevision = 0;
  String? _owner;
  final Set<String> _generationAttempts = {};
  bool _active(int generation) => !isClosed && generation == _generation;
  String _message(Object e) => e is FormatException
      ? e.message
      : e is StateError
      ? e.message
      : 'Could not complete this action. Check your connection and try again. Your draft is kept on this device.';

  Future<void> initialize({bool claimGuestDraft = false}) async {
    final generation = ++_generation;
    _owner = repository.ownerUid;
    _generationAttempts.clear();
    await _requests?.cancel();
    await _versions?.cancel();
    if (!_active(generation)) return;
    emit(LayoutPlanState(signedIn: _owner != null));
    _auth ??= repository.ownerChanges.listen((owner) {
      if (owner != _owner) {
        unawaited(initialize());
      }
    });
    try {
      final draft = await LoadLayoutDraft(repository)(
        claimGuestDraft: claimGuestDraft,
      );
      if (!_active(generation)) return;
      emit(state.copy(draft: draft, loading: false, saved: false));
      _watchRequests(generation);
    } catch (e) {
      if (_active(generation)) {
        emit(state.copy(loading: false, error: _message(e)));
      }
    }
  }

  void _watchRequests(int generation) {
    _requests = WatchLayoutPlans(repository)().listen(
      (requests) {
        if (_active(generation)) {
          emit(state.copy(requests: requests, error: state.error));
        }
      },
      onError: (Object e) {
        if (_active(generation)) {
          emit(
            state.copy(
              error:
                  'Could not refresh your requests. Check your connection and retry.',
            ),
          );
        }
      },
    );
  }

  Future<void> retry() async {
    if (state.draft == null) return initialize();
    await _requests?.cancel();
    if (isClosed) return;
    _watchRequests(_generation);
    if (state.selectedId != null) select(state.selectedId!);
    if (state.editing) await save();
  }

  void change(String key, String value) {
    if (state.busy || state.draft == null) return;
    emit(
      state.copy(
        draft: state.draft!.copy(brief: state.draft!.brief.change(key, value)),
        saved: false,
      ),
    );
    unawaited(save());
  }

  Future<bool> save() async {
    final draft = state.draft;
    if (draft == null) return false;
    final revision = ++_saveRevision;
    final generation = _generation;
    try {
      await SaveLayoutDraft(repository)(draft);
      if (_active(generation) && revision == _saveRevision) {
        emit(state.copy(saved: true));
      }
      return true;
    } catch (_) {
      if (_active(generation) && revision == _saveRevision) {
        emit(
          state.copy(
            saved: false,
            error:
                'Could not save your draft. Keep this screen open and retry.',
          ),
        );
      }
      return false;
    }
  }

  Future<void> next() async {
    final draft = state.draft;
    if (draft == null || state.busy) return;
    final error = draft.brief.validate(draft.step);
    if (error != null) {
      emit(state.copy(error: error));
      return;
    }
    emit(
      state.copy(
        draft: draft.copy(step: (draft.step + 1).clamp(0, 3)),
        saved: false,
      ),
    );
    await save();
  }

  void back() {
    if (state.busy) return;
    if (!state.editing && state.selectedId != null) {
      showRequests();
      return;
    }
    if (state.editing && state.draft != null && state.draft!.step > 0) {
      emit(state.copy(draft: state.draft!.copy(step: state.draft!.step - 1)));
      unawaited(save());
    }
  }

  void showRequests() {
    if (state.busy) return;
    _versions?.cancel();
    emit(
      state.copy(
        editing: false,
        clearSelection: true,
        versions: [],
        versionsLoading: false,
      ),
    );
  }

  void edit() {
    if (state.busy) return;
    emit(state.copy(editing: true, clearSelection: true));
  }

  Future<void> attach() async {
    if (state.busy || state.draft == null) return;
    if (state.draft!.references.length >= 5) {
      emit(state.copy(error: 'You can attach up to five reference images.'));
      return;
    }
    final generation = _generation;
    emit(state.copy(busy: true));
    try {
      final reference = await AttachLayoutReference(repository)();
      if (!_active(generation)) return;
      if (reference != null) {
        emit(
          state.copy(
            draft: state.draft!.copy(
              references: [...state.draft!.references, reference],
            ),
            saved: false,
          ),
        );
        await save();
      }
    } catch (e) {
      if (_active(generation)) emit(state.copy(error: _message(e)));
    } finally {
      if (_active(generation)) {
        emit(state.copy(busy: false, error: state.error));
      }
    }
  }

  void removeReference(int index) {
    if (state.busy) return;
    final references = [...state.draft!.references]..removeAt(index);
    emit(
      state.copy(
        draft: state.draft!.copy(references: references),
        saved: false,
      ),
    );
    unawaited(save());
  }

  Future<void> submit() async {
    if (state.busy || state.draft == null) return;
    final generation = _generation;
    emit(state.copy(busy: true));
    try {
      final id = await SubmitLayoutPlan(repository)(state.draft!);
      if (!_active(generation)) return;
      emit(state.copy(busy: false, editing: false, selectedId: id));
      select(id);
      unawaited(_generateConcept(id));
      final next = await LoadLayoutDraft(repository)();
      if (_active(generation)) emit(state.copy(draft: next, saved: false));
    } catch (e) {
      if (_active(generation)) {
        emit(state.copy(busy: false, error: _message(e)));
      }
    }
  }

  void select(String id) {
    if (state.busy) return;
    _versions?.cancel();
    final generation = _generation;
    emit(
      state.copy(
        editing: false,
        selectedId: id,
        versions: [],
        versionsLoading: true,
        generating: false,
        clearGenerationError: true,
      ),
    );
    _versions = WatchLayoutPlans(repository)
        .versions(id)
        .listen(
          (versions) {
            if (_active(generation) && state.selectedId == id) {
              emit(
                state.copy(
                  versions: versions,
                  versionsLoading: false,
                  error: state.error,
                ),
              );
              _maybeGenerate(id, versions);
            }
          },
          onError: (Object e) {
            if (_active(generation) && state.selectedId == id) {
              emit(
                state.copy(
                  versionsLoading: false,
                  error: 'Could not load plan versions. Please retry.',
                ),
              );
            }
          },
        );
  }

  void _maybeGenerate(String id, List<LayoutPlanVersion> versions) {
    if (versions.isNotEmpty) return;
    final request = state.selected;
    if (request == null || request.id != id) return;
    if (request.status != 'submitted' && request.status != 'in_design') return;
    unawaited(_generateConcept(id));
  }

  Future<void> _generateConcept(String id) async {
    if (!_generationAttempts.add(id)) return;
    final generation = _generation;
    if (_active(generation) && state.selectedId == id) {
      emit(state.copy(generating: true, clearGenerationError: true));
    }
    try {
      await GenerateLayoutConcept(repository)(id);
    } catch (_) {
      _generationAttempts.remove(id);
      if (_active(generation) && state.selectedId == id) {
        emit(state.copy(
          generating: false,
          generationError: 'We could not generate your concept. Check your connection and retry.',
        ));
      }
      return;
    }
    if (_active(generation) && state.selectedId == id) {
      emit(state.copy(generating: false));
    }
  }

  Future<void> retryGeneration() async {
    final id = state.selectedId;
    if (id == null || state.generating) return;
    await _generateConcept(id);
  }

  Future<void> respond({required bool accept, String note = ''}) async {
    final request = state.selected;
    if (request == null || state.busy) return;
    final generation = _generation;
    emit(state.copy(busy: true));
    try {
      await RespondToLayoutPlan(repository)(
        request,
        accept: accept,
        note: note,
      );
    } catch (e) {
      if (_active(generation)) emit(state.copy(error: _message(e)));
    } finally {
      if (_active(generation)) {
        emit(state.copy(busy: false, error: state.error));
      }
    }
  }

  Future<Uint8List?> readPdf(LayoutPlanVersion version) async {
    if (state.busy) return null;
    final generation = _generation;
    emit(state.copy(busy: true));
    try {
      final data = await ReadLayoutPdf(repository)(version.pdfPath);
      return _active(generation) ? data : null;
    } catch (e) {
      if (_active(generation)) emit(state.copy(error: _message(e)));
      return null;
    } finally {
      if (_active(generation)) {
        emit(state.copy(busy: false, error: state.error));
      }
    }
  }

  @override
  Future<void> close() async {
    ++_generation;
    await _requests?.cancel();
    await _versions?.cancel();
    await _auth?.cancel();
    return super.close();
  }
}

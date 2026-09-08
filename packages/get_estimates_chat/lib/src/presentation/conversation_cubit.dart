import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/conversation.dart';

class ConversationCubit extends Cubit<ConversationState> {
  ConversationCubit(this._actions) : super(ConversationState(loading: true)) {
    _subscription = _actions.watch().listen(
      (value) {
        if (!isClosed) emit(value);
      },
      onError: (Object error) {
        if (!isClosed) emit(ConversationState(error: error));
      },
    );
  }
  final ConversationActions _actions;
  StreamSubscription<ConversationState>? _subscription;
  bool _sending = false;
  String get ownerId => _actions.repository.ownerId;
  Future<void> loadEarlier() => _actions.loadEarlier();
  Future<bool> markRead(DateTime seenAt) => _actions.markRead(seenAt);
  Future<void> send({required String text, String? imageBase64}) async {
    if (_sending || isClosed) throw StateError('A message is already sending.');
    _sending = true;
    try {
      await _actions.send(text: text, imageBase64: imageBase64);
    } finally {
      _sending = false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _actions.repository.dispose();
    return super.close();
  }
}

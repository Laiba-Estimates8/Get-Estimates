import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/errors/failures.dart';
import '../../domain/entities/messaging_models.dart';
import '../../domain/repositories/public_lead_conversation.dart';

class PublicLeadChatCubit extends Cubit<Result<PublicLeadChatSnapshot>?> {
  PublicLeadChatCubit(this.actions) : super(null);
  final PublicLeadConversationActions actions;
  StreamSubscription<Result<PublicLeadChatSnapshot>>? _subscription;
  String _threadId = '';
  int limit = 50;
  int _generation = 0;
  Future<void> open(String threadId) async {
    _threadId = threadId;
    limit = 50;
    await _listen();
  }

  Future<void> loadEarlier() async {
    limit += 50;
    await _listen();
  }

  Future<void> _listen() async {
    final generation = ++_generation;
    await _subscription?.cancel();
    if (isClosed || generation != _generation) return;
    _subscription = actions
        .watch(_threadId, limit)
        .listen(
          (result) {
            if (!isClosed && generation == _generation) emit(result);
          },
          onError: (Object _) {
            if (!isClosed && generation == _generation) {
              emit(
                const ResultFailure(
                  PersistenceFailure(
                    'Conversation could not be loaded. Try again.',
                  ),
                ),
              );
            }
          },
        );
  }

  Future<Result<void>> send(String text, {String? imageBase64}) =>
      actions.send(threadId: _threadId, text: text, imageBase64: imageBase64);
  @override
  Future<void> close() async {
    _generation++;
    await _subscription?.cancel();
    return super.close();
  }
}

import 'dart:async';

import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_chat_access_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/send_bid_chat_message_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_chat_messages_usecase.dart';
import 'package:app/features/bid_projects/presentation/cubit/bid_chat_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidProjectsRepository extends Mock
    implements FabricatorBidProjectsRepositoryContract {}

void main() {
  late _MockBidProjectsRepository repository;
  late StreamController<List<BidChatMessage>> messagesController;

  setUp(() {
    repository = _MockBidProjectsRepository();
    messagesController = StreamController<List<BidChatMessage>>();
  });

  tearDown(() async {
    await messagesController.close();
  });

  BidChatCubit buildCubit() {
    return BidChatCubit(
      LoadBidChatAccessUseCase(repository),
      WatchBidChatMessagesUseCase(repository),
      SendBidChatMessageUseCase(repository),
    );
  }

  blocTest<BidChatCubit, BidChatState>(
    'loads access and subscribes to bid chat messages',
    build: () {
      when(
        () => repository.loadBidChatAccess(
          bidProjectId: any(named: 'bidProjectId'),
          vendorId: any(named: 'vendorId'),
          peerTitle: any(named: 'peerTitle'),
        ),
      ).thenAnswer(
        (_) async => const FabricatorBidChatAccess(
          availability: BidChatAvailability.available,
          currentUserId: 'vendor-1',
          bidProjectId: 'bid-1',
          vendorId: 'vendor-1',
          peerTitle: 'Customer',
          homeownerId: 'homeowner-1',
        ),
      );
      when(
        () => repository.watchBidChatMessages(
          bidProjectId: any(named: 'bidProjectId'),
          vendorId: any(named: 'vendorId'),
        ),
      ).thenAnswer((_) => messagesController.stream);
      return buildCubit();
    },
    act: (cubit) async {
      unawaited(
        cubit.initialize(
          bidProjectId: 'bid-1',
          vendorId: 'vendor-1',
          peerTitle: 'Customer',
        ),
      );
      messagesController.add(const [
        BidChatMessage(
          id: 'msg-1',
          senderId: 'vendor-1',
          text: 'Hello',
          messageType: 'text',
          imageBase64: '',
          createdAt: null,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [
      isA<BidChatState>()
          .having((state) => state.loading, 'loading', true)
          .having((state) => state.access, 'access', isNull),
      isA<BidChatState>()
          .having((state) => state.loading, 'loading', false)
          .having(
            (state) => state.access?.availability,
            'availability',
            BidChatAvailability.available,
          )
          .having((state) => state.messages.length, 'message count', 0),
      isA<BidChatState>()
          .having((state) => state.loading, 'loading', false)
          .having((state) => state.messages.length, 'message count', 1)
          .having(
            (state) => state.messages.first.text,
            'message text',
            'Hello',
          ),
    ],
  );
}

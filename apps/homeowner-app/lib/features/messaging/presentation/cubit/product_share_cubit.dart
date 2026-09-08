import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/product_share.dart';
import '../../domain/usecases/share_product_use_case.dart';

class ProductShareState {
  const ProductShareState({
    this.chats = const [],
    this.loading = false,
    this.sending = false,
    this.sent = false,
    this.error,
  });
  final List<ProductShareChat> chats;
  final bool loading;
  final bool sending;
  final bool sent;
  final String? error;
}

class ProductShareCubit extends Cubit<ProductShareState> {
  ProductShareCubit(this.useCase) : super(const ProductShareState());
  final ShareProductUseCase useCase;
  Future<void> load() async {
    emit(const ProductShareState(loading: true));
    try {
      final chats = await useCase.loadChats();
      if (!isClosed) emit(ProductShareState(chats: chats));
    } catch (_) {
      if (!isClosed) {
        emit(
          const ProductShareState(
            error:
                'Unable to load chats. Check your connection and sign-in, then retry.',
          ),
        );
      }
    }
  }

  Future<void> send(ProductShareChat chat, SharedProduct product) async {
    if (state.sending || state.sent) return;
    emit(ProductShareState(chats: state.chats, sending: true));
    try {
      await useCase.send(chat, product);
      if (!isClosed) emit(ProductShareState(chats: state.chats, sent: true));
    } catch (_) {
      if (!isClosed) {
        emit(
          ProductShareState(
            chats: state.chats,
            error: 'Delivery could not be confirmed. Reconnect and retry.',
          ),
        );
      }
    }
  }
}

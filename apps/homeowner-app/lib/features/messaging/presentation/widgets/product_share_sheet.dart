import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import '../../data/repositories/firestore_product_share_repository.dart';
import '../../domain/entities/product_share.dart';
import '../../domain/usecases/share_product_use_case.dart';
import '../cubit/product_share_cubit.dart';

Future<void> showProductShareSheet(
  BuildContext context,
  SharedProduct product, {
  ShareProductUseCase? useCase,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider(
      create: (_) => ProductShareCubit(
        useCase ?? ShareProductUseCase(FirestoreProductShareRepository()),
      )..load(),
      child: _ProductShareSheet(product: product),
    ),
  );
  if (context.mounted && sent == true) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Product sent')));
  }
}

class _ProductShareSheet extends StatefulWidget {
  const _ProductShareSheet({required this.product});
  final SharedProduct product;
  @override
  State<_ProductShareSheet> createState() => _ProductShareSheetState();
}

class _ProductShareSheetState extends State<_ProductShareSheet> {
  String query = '';
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ProductShareCubit, ProductShareState>(
    listener: (context, state) {
      if (state.sent) Navigator.pop(context, true);
    },
    builder: (context, state) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final chats = state.chats
          .where(
            (c) =>
                '${c.name} ${c.subtitle} ${c.designer ? 'designer architect interior designer' : 'fabricator'}'
                    .toLowerCase()
                    .contains(query),
          )
          .toList();
      return PopScope(
        canPop: true,
        child: SafeArea(
          child: SizedBox(
            height:
                MediaQuery.sizeOf(context).height *
                (MediaQuery.viewInsetsOf(context).bottom > 0 ? 1 : .65),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Send product to',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGrStart,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text(
                    widget.product.title,
                    style: TextStyle(
                      color: isDark ? AppColors.darkText : Colors.black,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 49,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3C3C3C) : Colors.white,
                      borderRadius: BorderRadius.circular(41),
                      border: Border.all(
                        color: isDark
                            ? Colors.transparent
                            : const Color(0xFFD7D7D7),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF9CA3AF),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            onChanged: (v) =>
                                setState(() => query = v.trim().toLowerCase()),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: isDark
                                  ? AppColors.darkText
                                  : const Color(0xFF3E3E3E),
                            ),
                            decoration: InputDecoration(
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              hintText: 'Search chats...',
                              isDense: true,
                              hintStyle: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF9CA3AF),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (state.sending) const LinearProgressIndicator(),
                  if (state.sending)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Sending product. Waiting for connection...'),
                    ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(state.error!),
                    ),
                  Expanded(
                    child: state.loading
                        ? const Center(child: CircularProgressIndicator())
                        : chats.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  state.error != null
                                      ? 'Chats unavailable'
                                      : query.isNotEmpty
                                      ? 'No matching chats'
                                      : 'No conversations yet. Start a chat from a professional profile.',
                                ),
                                if (state.error != null)
                                  TextButton(
                                    onPressed: () => context
                                        .read<ProductShareCubit>()
                                        .load(),
                                    child: const Text('Retry'),
                                  ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: chats.length,
                            itemBuilder: (context, i) {
                              final chat = chats[i];
                              return ListTile(
                                leading: ClipOval(
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: chat.avatarUrl.isNotEmpty
                                        ? FirestoreImage(
                                            uri: chat.avatarUrl,
                                            fit: BoxFit.cover,
                                            width: 44,
                                            height: 44,
                                            placeholder: _avatarFallback(
                                              chat.name,
                                            ),
                                          )
                                        : _avatarFallback(chat.name),
                                  ),
                                ),
                                title: Text(chat.name),
                                subtitle: Text(
                                  '${chat.designer ? 'Designer' : 'Fabricator'}${chat.subtitle.isEmpty ? '' : ' - ${chat.subtitle}'}',
                                ),
                                trailing: const Icon(
                                  Icons.send_outlined,
                                  size: 20,
                                  color: AppColors.primaryGrStart,
                                ),
                                enabled: !state.sending,
                                onTap: () => context
                                    .read<ProductShareCubit>()
                                    .send(chat, widget.product),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _avatarFallback(String name) => ColoredBox(
    color: AppColors.primaryGrStart.withValues(alpha: .12),
    child: Center(
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
        style: const TextStyle(
          color: AppColors.primaryGrStart,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

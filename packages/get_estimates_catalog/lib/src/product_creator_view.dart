import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'product_creator.dart';
import 'product_creator_cubit.dart';

class ProductCreatorView extends StatelessWidget {
  const ProductCreatorView({
    super.key,
    required this.cubit,
    this.onOpenProfile,
    this.platformAvatar,
    this.platformName,
    this.platformVerified = false,
  });
  final ProductCreatorCubit cubit;
  final ValueChanged<ProductCreator>? onOpenProfile;
  final Widget? platformAvatar;
  final String? platformName;
  final bool platformVerified;
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProductCreatorCubit, ProductCreator?>(
    bloc: cubit,
    builder: (context, creator) {
      if (creator == null) return const SizedBox(height: 40);
      if (!creator.available)
        return const Text('This listing is no longer available.');
      return InkWell(
        onTap:
            creator.designer && creator.uid.isNotEmpty && onOpenProfile != null
            ? () => onOpenProfile!(creator)
            : null,
        child: Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 40,
                height: 40,
                child: creator.avatar.isEmpty
                    ? _fallback(creator)
                    : Image.network(
                        creator.avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallback(creator),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                creator.designer ? creator.name : platformName ?? creator.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (creator.designer ? creator.verified : platformVerified) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: creator.designer
                    ? 'Verified Designer'
                    : 'Verified Get Estimates',
                child: const Icon(
                  Icons.verified,
                  color: Color(0xFF4F9672),
                  size: 20,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
  Widget _fallback(ProductCreator creator) =>
      !creator.designer && platformAvatar != null
      ? platformAvatar!
      : ColoredBox(
          color: const Color(0xFFE8EEEC),
          child: Icon(
            creator.designer ? Icons.person_outline : Icons.storefront_outlined,
            color: const Color(0xFF4F9672),
          ),
        );
}

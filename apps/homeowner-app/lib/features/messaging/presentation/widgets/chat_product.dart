import 'package:flutter/material.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';

class ChatProduct extends StatelessWidget {
  const ChatProduct({super.key, required this.product});
  final Map<String, dynamic> product;
  String _value(String key) => (product[key] ?? '').toString();
  void _open(BuildContext context) {
    final id = _value('id').trim();
    final designId = _value('designId').trim();
    if ((id.isEmpty && designId.isEmpty) ||
        id.contains('/') ||
        designId.contains('/')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is no longer available.')),
      );
      return;
    }
    final feedId = id.isNotEmpty
        ? 'product_$id'
        : designId.startsWith('gallery_') || designId.startsWith('product_')
        ? designId
        : 'gallery_$designId';
    AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: {
        'designId': feedId,
        'productId': id,
        'title': _value('title'),
        'previewImageUrl': _value('imageUrl'),
        'description': _value('description'),
        'loadSharedProduct': true,
        'hideActionButtons': true,
      },
    );
  }

  Widget _image() {
    final url = _value('imageUrl');
    if (!url.startsWith('https://')) {
      return const SizedBox(height: 80, child: Icon(Icons.image_outlined));
    }
    return Image.network(
      url,
      height: 160,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) =>
          const SizedBox(height: 80, child: Icon(Icons.broken_image_outlined)),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _image(),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _value('title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : Colors.black,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

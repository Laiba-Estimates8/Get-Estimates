class ProductCreator {
  const ProductCreator({
    this.uid = '',
    this.name = 'Get Estimates',
    this.avatar = '',
    this.designer = false,
    this.verified = false,
    this.available = true,
  });
  final String uid, name, avatar;
  final bool designer, verified, available;
  static String owner(Map<String, dynamic> data) {
    final role =
        '${data['creatorRole'] ?? data['ownerRole'] ?? data['role'] ?? ''}'
            .toLowerCase();
    if (!['designer', 'architect'].contains(role) &&
        data['type'] != 'architect_design')
      return '';
    return '${data['creatorUid'] ?? data['architectUid'] ?? data['architectId'] ?? data['uid'] ?? data['createdBy'] ?? ''}'
        .trim();
  }

  factory ProductCreator.profile(String uid, Map<String, dynamic> data) {
    String first(List<String> keys, String fallback) {
      for (final key in keys) {
        final value = '${data[key] ?? ''}'.trim();
        if (value.isNotEmpty) return value;
      }
      return fallback;
    }

    return ProductCreator(
      uid: uid,
      designer: true,
      name: first(['profileName', 'fullName', 'name'], 'Designer'),
      avatar: first(['profilePhotoUrl', 'avatarUrl', 'photoUrl'], ''),
      verified:
          data['verificationStatus'] == 'approved' &&
          data['accountStatus'] == 'approved' &&
          data['profileComplete'] == true,
    );
  }
}

abstract interface class ProductCreatorRepository {
  Stream<ProductCreator> watch(String designId);
}

class WatchProductCreator {
  const WatchProductCreator(this.repository);
  final ProductCreatorRepository repository;
  Stream<ProductCreator> call(String id) => repository.watch(id);
}

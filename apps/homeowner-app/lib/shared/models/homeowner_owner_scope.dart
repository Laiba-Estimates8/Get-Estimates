enum HomeownerOwnerScopeType { guest, user }

class HomeownerOwnerScope {
  const HomeownerOwnerScope({
    required this.type,
    required this.id,
  });

  final HomeownerOwnerScopeType type;
  final String id;

  bool get isGuest => type == HomeownerOwnerScopeType.guest;
  bool get isUser => type == HomeownerOwnerScopeType.user;

  String get scopeTypeValue => type.name;

  String idempotencyKey({
    required String entityType,
    required String localId,
  }) {
    if (isUser) {
      return '$id:$entityType:$localId';
    }
    return 'guest:$id:$entityType:$localId';
  }

  @override
  String toString() => 'HomeownerOwnerScope(type: ${type.name}, id: $id)';
}

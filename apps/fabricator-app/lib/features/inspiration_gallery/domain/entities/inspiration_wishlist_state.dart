class InspirationWishlistState {
  const InspirationWishlistState({
    this.savedDesigns = const <String, String>{},
  });

  final Map<String, String> savedDesigns;

  bool isSaved(String designId) => savedDesigns.containsKey(designId);

  InspirationWishlistState copyWith({Map<String, String>? savedDesigns}) {
    return InspirationWishlistState(
      savedDesigns: savedDesigns ?? this.savedDesigns,
    );
  }
}

class SpaceRoom {
  const SpaceRoom({
    required this.id,
    required this.label,
    required this.iconKey,
    required this.iconColorValue,
    required this.iconBackgroundValue,
    this.imageUrl,
    this.iconSvgBase64,
  });

  final String id;
  final String label;
  final String iconKey;
  final int iconColorValue;
  final int iconBackgroundValue;
  final String? imageUrl;
  final String? iconSvgBase64;
}

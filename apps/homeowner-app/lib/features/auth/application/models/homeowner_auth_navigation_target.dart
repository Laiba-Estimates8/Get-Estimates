class HomeownerAuthNavigationTarget {
  const HomeownerAuthNavigationTarget({
    required this.routeName,
    this.arguments = const <String, Object?>{},
  });

  final String routeName;
  final Map<String, Object?> arguments;
}

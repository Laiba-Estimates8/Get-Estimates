/// UPVC "Material Origin" / dropdown options (first screen + window estimate details).
const kUpvcMaterialOriginOptions = <String>[
  'Belgium (Decqunike)',
  'German (Veka)',
  'Turkey (Wintech)',
  'China',
  'Pakistan',
];

/// Maps labels from older app builds to current option strings.
String normalizeUpvcMaterialOrigin(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  const legacy = <String, String>{
    'Belgium': 'Belgium (Decqunike)',
    'Germany': 'German (Veka)',
    'Turkey': 'Turkey (Wintech)',
    'India': 'Pakistan',
  };
  if (legacy.containsKey(t)) return legacy[t]!;
  if (kUpvcMaterialOriginOptions.contains(t)) return t;
  return kUpvcMaterialOriginOptions.first;
}

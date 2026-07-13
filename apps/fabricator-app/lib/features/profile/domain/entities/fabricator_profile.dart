class FabricatorProfile {
  const FabricatorProfile({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.workCategoryCode,
    required this.workCategoryLabel,
    required this.hasPasswordProvider,
    this.city = '',
    this.profileImageUrl = '',
  });

  final String userId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final String workCategoryCode;
  final String workCategoryLabel;
  final bool hasPasswordProvider;
  final String city;
  final String profileImageUrl;

  String get displayName => fullName.trim().isEmpty ? 'User' : fullName.trim();

  String get displayPhoneNumber =>
      phoneNumber.trim().isEmpty ? '+00 000 0000000' : phoneNumber.trim();

  String get displayEmail {
    final trimmed = email.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final slug = displayName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    return '${slug.isEmpty ? 'user' : slug}@example.com';
  }

  String get displayAbout => about.trim().isEmpty
      ? 'Professional fabricator available for residential and commercial projects.'
      : about.trim();

  bool get hasWorkCategory =>
      workCategoryLabel.trim().isNotEmpty || workCategoryCode.trim().isNotEmpty;

  String get displayWorkCategory {
    final label = workCategoryLabel.trim();
    if (label.isNotEmpty) {
      return label;
    }
    final code = workCategoryCode.trim();
    return code.isEmpty ? 'Not selected' : code;
  }

  bool get hasCity => city.trim().isNotEmpty;

  String get displayCity => city.trim().isEmpty ? 'Not added' : city.trim();

  bool get hasProfileImage => profileImageUrl.trim().isNotEmpty;

  String get initials {
    final parts = displayName.split(RegExp(r'\s+'));
    var value = '';
    if (parts.isNotEmpty && parts.first.isNotEmpty) {
      value += parts.first[0].toUpperCase();
    }
    if (parts.length > 1 && parts.last.isNotEmpty) {
      value += parts.last[0].toUpperCase();
    }
    return value.isEmpty ? 'U' : value;
  }

  bool get hasFullName => fullName.trim().isNotEmpty;

  bool get hasPhoneNumber => phoneNumber.trim().isNotEmpty;

  bool get hasEmail => email.trim().isNotEmpty;

  bool get hasAbout => about.trim().isNotEmpty;

  int get profileCompletionTotalFields => 6;

  int get profileCompletionCompletedFields {
    var completed = 0;
    if (hasFullName) {
      completed += 1;
    }
    if (hasPhoneNumber) {
      completed += 1;
    }
    if (hasEmail) {
      completed += 1;
    }
    if (hasAbout) {
      completed += 1;
    }
    if (hasWorkCategory) {
      completed += 1;
    }
    if (hasCity) {
      completed += 1;
    }
    return completed;
  }

  double get profileCompletionRatio =>
      profileCompletionCompletedFields / profileCompletionTotalFields;

  int get profileCompletionPercentage => (profileCompletionRatio * 100).round();
}

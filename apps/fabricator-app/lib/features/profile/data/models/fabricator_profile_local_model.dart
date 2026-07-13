import 'dart:convert';

class FabricatorProfileLocalModel {
  const FabricatorProfileLocalModel({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.workCategoryCode,
    required this.workCategoryLabel,
    required this.hasPasswordProvider,
    required this.city,
    required this.profileImageUrl,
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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userId': userId,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'email': email,
      'about': about,
      'workCategoryCode': workCategoryCode,
      'workCategoryLabel': workCategoryLabel,
      'hasPasswordProvider': hasPasswordProvider,
      'city': city,
      'profileImageUrl': profileImageUrl,
    };
  }

  String encode() => jsonEncode(toJson());

  static FabricatorProfileLocalModel? decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return null;
    }
    return FabricatorProfileLocalModel(
      userId: decoded['userId']?.toString() ?? '',
      fullName: decoded['fullName']?.toString() ?? '',
      phoneNumber: decoded['phoneNumber']?.toString() ?? '',
      email: decoded['email']?.toString() ?? '',
      about: decoded['about']?.toString() ?? '',
      workCategoryCode: decoded['workCategoryCode']?.toString() ?? '',
      workCategoryLabel: decoded['workCategoryLabel']?.toString() ?? '',
      hasPasswordProvider: decoded['hasPasswordProvider'] == true,
      city: decoded['city']?.toString() ?? '',
      profileImageUrl: decoded['profileImageUrl']?.toString() ?? '',
    );
  }
}

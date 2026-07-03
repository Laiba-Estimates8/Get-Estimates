import 'dart:convert';

class FabricatorProfileLocalModel {
  const FabricatorProfileLocalModel({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.hasPasswordProvider,
  });

  final String userId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final bool hasPasswordProvider;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userId': userId,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'email': email,
      'about': about,
      'hasPasswordProvider': hasPasswordProvider,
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
      hasPasswordProvider: decoded['hasPasswordProvider'] == true,
    );
  }
}

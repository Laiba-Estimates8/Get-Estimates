import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';

class SavedProjectModel {
  const SavedProjectModel({
    required this.designId,
    required this.title,
    required this.status,
    required this.windowsText,
  });

  final String designId;
  final String title;
  final String status;
  final String windowsText;

  SavedProject toEntity() {
    return SavedProject(
      designId: designId,
      title: title,
      status: status,
      windowsText: windowsText,
    );
  }

  factory SavedProjectModel.fromEntity(SavedProject entity) {
    return SavedProjectModel(
      designId: entity.designId,
      title: entity.title,
      status: entity.status,
      windowsText: entity.windowsText,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'designId': designId,
      'title': title,
      'status': status,
      'windowsText': windowsText,
    };
  }

  factory SavedProjectModel.fromJson(Map<String, dynamic> json) {
    return SavedProjectModel(
      designId: (json['designId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      windowsText: (json['windowsText'] ?? '').toString(),
    );
  }
}

import 'package:app/shared/models/entity_sync_status.dart';

class SavedEstimate {
  const SavedEstimate({
    required this.designId,
    required this.title,
    required this.detailPayload,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.folderIconId,
    this.flowLabel,
  });

  final String designId;
  final String? remoteId;
  final String title;
  final String? folderIconId;
  final String? flowLabel;
  final Map<String, dynamic> detailPayload;
  final EntitySyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isBuildBoardOnly =>
      detailPayload['boardEstimateMode'] == true ||
      designId.startsWith('board-estimate-');

  String get dateText {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[updatedAt.month - 1]} ${updatedAt.day.toString().padLeft(2, '0')}, ${updatedAt.year}';
  }
}

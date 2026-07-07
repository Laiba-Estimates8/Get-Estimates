int homeownerBidInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('$value') ?? 0;
}

DateTime? homeownerBidDateTime(dynamic value) {
  if (value is DateTime) return value;
  try {
    final converted = (value as dynamic).toDate();
    if (converted is DateTime) return converted;
  } catch (_) {
    // Keep the domain contract free of Firestore-specific timestamp types.
  }
  return null;
}

class HomeownerBidProject {
  const HomeownerBidProject({
    required this.projectId,
    required this.homeownerId,
    required this.scope,
    required this.projectTitle,
    required this.designId,
    required this.estimatedAmountPkr,
    required this.status,
    required this.acceptedResponseId,
    required this.projectData,
  });

  final String projectId;
  final String homeownerId;
  final String scope;
  final String projectTitle;
  final String designId;
  final int estimatedAmountPkr;
  final String status;
  final String acceptedResponseId;
  final Map<String, dynamic> projectData;
}

class HomeownerBidResponse {
  const HomeownerBidResponse({
    required this.responseDocId,
    required this.quotationAmount,
    required this.vendorId,
    required this.bidderName,
    required this.companyName,
    required this.avatarUrl,
    required this.customerBudget,
    required this.quotedPriceLabel,
    required this.customerBudgetLabel,
    required this.differenceValue,
    required this.differencePercent,
    required this.differenceText,
    required this.differenceColorValue,
    required this.proposal,
    required this.submittedText,
    required this.submittedShortText,
    required this.showVerifiedBadge,
    required this.isRejected,
    required this.createdAt,
    required this.rawData,
  });

  final String responseDocId;
  final int quotationAmount;
  final String vendorId;
  final String bidderName;
  final String companyName;
  final String avatarUrl;
  final int customerBudget;
  final String quotedPriceLabel;
  final String customerBudgetLabel;
  final int differenceValue;
  final double differencePercent;
  final String differenceText;
  final int differenceColorValue;
  final String proposal;
  final String submittedText;
  final String submittedShortText;
  final bool showVerifiedBadge;
  final bool isRejected;
  final DateTime? createdAt;
  final Map<String, dynamic> rawData;
}

class HomeownerBidProjectView {
  const HomeownerBidProjectView({
    required this.project,
    required this.responses,
  });

  final HomeownerBidProject project;
  final List<HomeownerBidResponse> responses;
}

class HomeownerBidChatContext {
  const HomeownerBidChatContext({
    required this.projectData,
    required this.responseData,
  });

  final Map<String, dynamic> projectData;
  final Map<String, dynamic> responseData;
}

class HomeownerBidChatMessage {
  const HomeownerBidChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.messageType,
    required this.imageBase64,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;
  final String messageType;
  final String imageBase64;
  final DateTime? createdAt;
}

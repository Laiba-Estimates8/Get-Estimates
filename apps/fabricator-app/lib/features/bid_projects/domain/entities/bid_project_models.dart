import 'package:cloud_firestore/cloud_firestore.dart';

class FabricatorBidProjectListing {
  const FabricatorBidProjectListing({
    required this.bidProjectId,
    required this.vendorId,
    required this.title,
    required this.customerName,
    required this.daysLeftText,
    required this.windowsText,
    required this.sizeText,
    required this.tags,
    required this.budgetText,
    required this.customerBudgetPkr,
    required this.postedAgoText,
  });

  final String bidProjectId;
  final String vendorId;
  final String title;
  final String customerName;
  final String daysLeftText;
  final String windowsText;
  final String sizeText;
  final List<String> tags;
  final String budgetText;
  final int customerBudgetPkr;
  final String postedAgoText;
}

class FabricatorBidProjectResponse {
  const FabricatorBidProjectResponse({
    required this.responseDocId,
    required this.vendorId,
    required this.vendorName,
    required this.companyName,
    required this.quotationAmount,
    required this.customerBudget,
    required this.differenceValue,
    required this.differencePercent,
    required this.proposalText,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.homeownerDecision,
  });

  final String responseDocId;
  final String vendorId;
  final String vendorName;
  final String companyName;
  final int quotationAmount;
  final int customerBudget;
  final int differenceValue;
  final double differencePercent;
  final String proposalText;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String homeownerDecision;

  bool get isRejected => homeownerDecision.toLowerCase() == 'rejected';
}

class FabricatorBidProjectContext {
  const FabricatorBidProjectContext({
    required this.projectId,
    required this.projectTitle,
    required this.customerName,
    required this.windowsText,
    required this.sizeText,
    required this.quantityText,
    required this.frameSpec,
    required this.openableSpec,
    required this.materialSpec,
    required this.customerBudgetPkr,
    required this.projectData,
    this.existingResponse,
  });

  final String projectId;
  final String projectTitle;
  final String customerName;
  final String windowsText;
  final String sizeText;
  final String quantityText;
  final String frameSpec;
  final String openableSpec;
  final String materialSpec;
  final int customerBudgetPkr;
  final Map<String, dynamic> projectData;
  final FabricatorBidProjectResponse? existingResponse;

  bool get hasExistingResponse => existingResponse != null;
}

class FabricatorSubmittedBidProject {
  const FabricatorSubmittedBidProject({
    required this.bidProjectId,
    required this.title,
    required this.status,
    required this.location,
    required this.customerName,
    required this.windowsText,
    required this.sizeText,
    required this.tags,
    required this.budgetText,
    required this.estimatesText,
    required this.dateText,
    required this.postedAgoText,
    required this.customerBudgetPkr,
    required this.submittedAt,
  });

  final String bidProjectId;
  final String title;
  final String status;
  final String location;
  final String customerName;
  final String windowsText;
  final String sizeText;
  final List<String> tags;
  final String budgetText;
  final String estimatesText;
  final String dateText;
  final String postedAgoText;
  final int customerBudgetPkr;
  final DateTime? submittedAt;
}

class FabricatorBidThreadSummary {
  const FabricatorBidThreadSummary({
    required this.bidProjectId,
    required this.vendorId,
    required this.homeownerId,
    required this.projectTitle,
    required this.peerTitle,
    required this.preview,
    required this.lastMessageType,
    required this.lastMessageAt,
    required this.lastSenderId,
  });

  final String bidProjectId;
  final String vendorId;
  final String homeownerId;
  final String projectTitle;
  final String peerTitle;
  final String preview;
  final String lastMessageType;
  final DateTime? lastMessageAt;
  final String lastSenderId;
}

enum BidChatAvailability { available, requiresSignIn, invalidRoute, forbidden }

class FabricatorBidChatAccess {
  const FabricatorBidChatAccess({
    required this.availability,
    required this.currentUserId,
    required this.bidProjectId,
    required this.vendorId,
    required this.peerTitle,
  });

  final BidChatAvailability availability;
  final String currentUserId;
  final String bidProjectId;
  final String vendorId;
  final String peerTitle;

  bool get isAvailable => availability == BidChatAvailability.available;
}

class BidChatMessage {
  const BidChatMessage({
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

int bidProjectsInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('$value') ?? 0;
}

DateTime? bidProjectsDateTime(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

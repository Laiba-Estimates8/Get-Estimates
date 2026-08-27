import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ArchitectApprovalPendingPage extends StatefulWidget {
  const ArchitectApprovalPendingPage({super.key});

  @override
  State<ArchitectApprovalPendingPage> createState() =>
      _ArchitectApprovalPendingPageState();
}

class _ArchitectApprovalPendingPageState
    extends State<ArchitectApprovalPendingPage> {
  bool _navigated = false;

  void _openDashboard() {
    if (_navigated || !mounted) return;
    _navigated = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRouter.architectWorkspace);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final verificationStream = user == null
        ? null
        : FirebaseFirestore.instance
              .collection('architect_verification')
              .doc(user.uid)
              .snapshots();

    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: verificationStream == null
            ? _buildPendingContent(context)
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: verificationStream,
                builder: (context, snapshot) {
                  final status = snapshot.data
                      ?.data()?['status']
                      ?.toString()
                      .trim()
                      .toLowerCase();
                  final verificationStatus = snapshot.data
                      ?.data()?['verificationStatus']
                      ?.toString()
                      .trim()
                      .toLowerCase();
                  if (status == 'approved' ||
                      verificationStatus == 'approved') {
                    _openDashboard();
                  }
                  if (status == 'rejected' ||
                      verificationStatus == 'rejected') {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_navigated) {
                        _navigated = true;
                        context.goNamed(AppRouter.architectVerification);
                      }
                    });
                  }
                  return _buildPendingContent(context);
                },
              ),
      ),
    );
  }

  Widget _buildPendingContent(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: Color(0xFFEAF4EF),
              child: Icon(
                Icons.verified_user_outlined,
                size: 42,
                color: Color(0xFF3F7F62),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Architect verification pending',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your professional details and credential document were submitted securely. We will review your profile before it is shown to homeowners.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(height: 10),
            Text(
              'We will take you to your dashboard after approval.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

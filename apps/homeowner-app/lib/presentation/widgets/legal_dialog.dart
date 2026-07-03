import 'package:flutter/material.dart';

// ─── Content ────────────────────────────────────────────────────────────────

const _termsContent = '''
Last Updated: March 2026

Welcome to Estimates ("the App"), operated by Get Estimates PK. By accessing or using the App, you agree to be bound by these Terms and Conditions. Please read them carefully.

1. ACCEPTANCE OF TERMS

By creating an account or using any part of the App, you confirm that you are at least 18 years old, have read and understood these Terms, and agree to be bound by them. If you do not agree, please do not use the App.

2. ABOUT THE APP

Estimates is a home improvement estimation platform that connects home owners with fabricators across Pakistan. It enables users to generate detailed estimates for services including aluminum and UPVC windows, railings and grills, main gates, wardrobes, aluminum panels, and other fabrication work.

3. USER ACCOUNTS

You are responsible for maintaining the confidentiality of your account credentials. You agree to provide accurate, current, and complete information during registration. You must notify us immediately of any unauthorized use of your account. We reserve the right to suspend or terminate accounts that violate these Terms.

4. USE OF SERVICES

You agree to use the App only for its intended purpose — obtaining and sharing home improvement estimates. All estimate requests must be genuine and accurate. You must not submit false, misleading, or fraudulent information.

5. PROHIBITED ACTIVITIES

You must not:
• Use the App for any unlawful purpose
• Attempt to gain unauthorized access to other accounts or systems
• Upload malicious code or interfere with the App's operation
• Harass, abuse, or harm other users
• Use the App to distribute spam or unsolicited communications
• Misrepresent your identity or affiliation

6. FABRICATOR LISTINGS

Fabricators listed on the App are independent contractors. Get Estimates PK does not guarantee the quality, accuracy, or completeness of any estimate or service provided by listed fabricators. Users are encouraged to verify fabricator credentials independently.

7. INTELLECTUAL PROPERTY

All content within the App — including text, graphics, logos, icons, and software — is the property of Get Estimates PK or its licensors and is protected under applicable intellectual property laws. You may not reproduce, distribute, or create derivative works without our prior written consent.

8. DISCLAIMER OF WARRANTIES

The App is provided "as is" and "as available" without warranties of any kind. We do not warrant that the App will be uninterrupted, error-free, or free of viruses. Estimates generated through the App are indicative only and may vary from actual costs.

9. LIMITATION OF LIABILITY

To the maximum extent permitted by law, Get Estimates PK shall not be liable for any indirect, incidental, special, or consequential damages arising from your use of the App, including but not limited to loss of profits, data, or business opportunities.

10. GOVERNING LAW

These Terms shall be governed by and construed in accordance with the laws of the Islamic Republic of Pakistan. Any disputes shall be subject to the exclusive jurisdiction of the courts of Pakistan.

11. CHANGES TO TERMS

We reserve the right to modify these Terms at any time. Changes will be notified through the App or via email. Your continued use of the App after any changes constitutes acceptance of the updated Terms.

12. CONTACT US

If you have questions about these Terms, please contact us at:
Email: support@getestimates.pk
App: Get Estimates PK
''';

const _privacyContent = '''
Last Updated: March 2026

Get Estimates PK ("we", "our", or "us") is committed to protecting your personal information. This Privacy Policy explains how we collect, use, store, and protect your data when you use the Estimates app.

1. INFORMATION WE COLLECT

Personal Information:
• Full name and display name
• Phone number (used as your account identifier)
• City and location (Pakistan)
• One-time verification data used to confirm your phone number during sign-in

Usage Information:
• Estimate requests and history
• App usage patterns and feature interactions
• Device information (model, OS version)
• Crash reports and performance data

2. HOW WE USE YOUR INFORMATION

We use your information to:
• Create and manage your account
• Process and display estimate requests
• Connect home owners with suitable fabricators
• Send service-related notifications and updates
• Improve app performance and user experience
• Detect and prevent fraud or unauthorized access
• Comply with legal obligations

3. FIREBASE SERVICES

The App uses Google Firebase, which may collect certain data as part of its service delivery:

• Firebase Authentication: Manages secure sign-in using your phone number and one-time OTP verification.
• Cloud Firestore: Stores your profile, estimates, projects, and gallery data.
• Firebase Storage: Stores images uploaded through the App.
• Firebase Cloud Messaging (FCM): Delivers push notifications to your device.
• Firebase Analytics: Collects anonymized usage data to improve the App.
• Firebase Crashlytics: Collects crash logs to help us fix bugs.

Firebase data processing is governed by Google's Privacy Policy: https://policies.google.com/privacy

4. DATA SHARING

We do not sell, trade, or rent your personal information to third parties. We may share data with:
• Fabricators: Limited profile information to facilitate estimate communication
• Service providers: Only as necessary to operate the App (e.g., Firebase/Google)
• Legal authorities: When required by law or to protect our legal rights

5. DATA RETENTION

We retain your personal data for as long as your account is active or as needed to provide services. You may request account deletion at any time, after which your data will be removed within 30 days, except where retention is required by law.

6. SECURITY

We implement industry-standard security measures including:
• Encrypted data transmission (TLS/HTTPS)
• Firebase security rules for database access control
• Secure phone verification and account access controls via Firebase Authentication
• Regular security reviews and updates

While we take every precaution, no method of transmission over the internet is 100% secure. We cannot guarantee absolute security of your data.

7. YOUR RIGHTS

You have the right to:
• Access the personal data we hold about you
• Correct inaccurate or incomplete data
• Request deletion of your account and data
• Opt out of promotional communications
• Withdraw consent at any time

To exercise these rights, contact us at support@getestimates.pk.

8. CHILDREN'S PRIVACY

The App is not intended for users under 18 years of age. We do not knowingly collect personal information from children. If we discover that a child has provided us personal data, we will delete it promptly.

9. THIRD-PARTY LINKS

The App may contain links to third-party websites or services. We are not responsible for the privacy practices of those third parties and encourage you to review their privacy policies.

10. CHANGES TO THIS POLICY

We may update this Privacy Policy from time to time. We will notify you of material changes through the App or via push notification. Your continued use of the App after changes are posted constitutes your acceptance.

11. CONTACT US

For privacy-related questions or concerns:
Email: support@getestimates.pk
App: Get Estimates PK
Pakistan
''';

// ─── Shared Dialog ───────────────────────────────────────────────────────────

void showLegalDialog(BuildContext context, String title) {
  final isTerms = title.toLowerCase().contains('term');
  final content = isTerms ? _termsContent : _privacyContent;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (context) {
      final titleColor = isDark ? Colors.white : const Color(0xFF252233);
      final iconColor = isDark
          ? Colors.white.withValues(alpha: 0.82)
          : const Color(0xFF7B7B86);
      final dividerColor = isDark
          ? Colors.white.withValues(alpha: 0.16)
          : const Color(0xFFECEBF0);
      final bodyColor = isDark
          ? Colors.white.withValues(alpha: 0.92)
          : const Color(0xFF4A4A5A);

      return Dialog(
        backgroundColor: isDark ? const Color(0xFF3C3C3C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: titleColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close, size: 20, color: iconColor),
                      splashRadius: 18,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                color: dividerColor,
                height: 1,
                thickness: 1,
                indent: 20,
                endIndent: 20,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Text(
                    content,
                    style: TextStyle(
                      fontSize: 13,
                      color: bodyColor,
                      height: 1.65,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

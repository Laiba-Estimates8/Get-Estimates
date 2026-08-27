import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class FabricatorApprovalRejectedSheet extends StatelessWidget {
  const FabricatorApprovalRejectedSheet({
    super.key,
    required this.launchContext,
    this.roleLabel = 'fabricator',
    this.verificationRouteName = AppRouter.fabricatorVerification,
    this.allowResubmission = false,
  });

  static const _supportEmail = 'support@getestimates.pk';
  final BuildContext launchContext;
  final String roleLabel;
  final String verificationRouteName;
  final bool allowResubmission;

  static Future<void> show(
    BuildContext context, {
    String roleLabel = 'fabricator',
    String verificationRouteName = AppRouter.fabricatorVerification,
    bool allowResubmission = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FabricatorApprovalRejectedSheet(
        launchContext: context,
        roleLabel: roleLabel,
        verificationRouteName: verificationRouteName,
        allowResubmission: allowResubmission,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : const Color(0xFFD6DADF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDEEEE),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.report_gmailerrorred_rounded,
                      color: Color(0xFFC23A3A),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Approval was rejected',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkText
                                : const Color(0xFF252233),
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                allowResubmission
                    ? 'Your $roleLabel verification was rejected. Review your details and submit the verification form again.'
                    : 'Your fabricator account is signed in, but approval was rejected. Please contact support before using fabricator again.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF5B6472),
                  height: 1.35,
                ),
              ),

              // email box can be used in future if we want to show the support email in a box, but for now we are just copying it to clipboard
              // const SizedBox(height: 14),
              // Container(
              //   padding: const EdgeInsets.all(14),
              //   decoration: BoxDecoration(
              //     color: isDark ? AppColors.darkSurface : Colors.white,
              //     borderRadius: BorderRadius.circular(18),
              //     border: Border.all(
              //       color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
              //     ),
              //   ),
              //   child: const Column(
              //     crossAxisAlignment: CrossAxisAlignment.start,
              //     children: [
              //       Text(
              //         'Support contact',
              //         style: TextStyle(fontWeight: FontWeight.w700),
              //       ),
              //       SizedBox(height: 6),
              //       SelectableText(_supportEmail),
              //     ],
              //   ),
              // ),
              const SizedBox(height: 18),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      context.pop();
                      await Future<void>.delayed(Duration.zero);
                      if (!launchContext.mounted) return;
                      if (allowResubmission) {
                        GoRouter.of(
                          launchContext,
                        ).goNamed(verificationRouteName);
                        return;
                      }
                      GoRouter.of(launchContext).pushNamed(
                        AppRouter.fabricatorMessages,
                        extra: <String, dynamic>{
                          AppRouter.fabricatorPopRouteKey:
                              AppRouter.fabricatorInterface,
                          'mode': 'support',
                          'title': 'Support',
                        },
                      );
                    },
                    child: SizedBox(
                      height: 52,
                      child: Center(
                        child: Text(
                          allowResubmission
                              ? 'Review and resubmit'
                              : 'Contact support',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: _supportEmail),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Support email copied.'),
                          ),
                        );
                      },
                      child: const Text('Copy support email'),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

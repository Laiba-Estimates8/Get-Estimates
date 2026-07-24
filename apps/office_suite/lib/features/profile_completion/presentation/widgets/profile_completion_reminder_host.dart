import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:office_suite/features/profile_completion/data/repositories/firestore_profile_completion_repository.dart';
import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';
import 'package:office_suite/features/profile_completion/domain/usecases/check_profile_completion_reminder_use_case.dart';
import 'package:office_suite/features/profile_completion/presentation/cubit/profile_completion_reminder_cubit.dart';
import 'package:office_suite/screens/employee_profile_screen.dart';
import 'package:office_suite/theme/app_theme.dart';

class ProfileCompletionReminderHost extends StatelessWidget {
  const ProfileCompletionReminderHost({
    super.key,
    required this.userId,
    required this.role,
    required this.child,
  });

  final String userId;
  final String role;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCompletionReminderCubit(
        useCase: CheckProfileCompletionReminderUseCase(
          FirestoreProfileCompletionRepository(),
        ),
        userId: userId,
        role: role,
      )..start(),
      child:
          BlocListener<
            ProfileCompletionReminderCubit,
            ProfileCompletionReminderState
          >(
            listenWhen: (_, current) => current is ProfileCompletionReminderDue,
            listener: (context, state) async {
              if (state is! ProfileCompletionReminderDue) return;
              final cubit = context.read<ProfileCompletionReminderCubit>();
              await _showReminder(context, state.status);
              if (!cubit.isClosed) cubit.acknowledge();
            },
            child: child,
          ),
    );
  }

  Future<void> _showReminder(
    BuildContext context,
    ProfileCompletionStatus status,
  ) async {
    final openProfile = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0E4F39), Color(0xFF2B765A)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                backgroundColor: Color(0x26FFFFFF),
                child: Icon(
                  Icons.manage_accounts_outlined,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Complete your profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please add the missing details so HR can keep your employment and payroll records accurate.',
                style: AppText.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: status.missingFields
                    .map(
                      (field) => Chip(
                        avatar: const Icon(
                          Icons.error_outline_rounded,
                          size: 17,
                          color: Color(0xFFD97706),
                        ),
                        label: Text(field),
                        backgroundColor: const Color(0xFFFFF7E8),
                        side: const BorderSide(color: Color(0xFFF4D8A6)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'This reminder appears every 15 minutes while you are checked in and these details are missing.',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Remind me later'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Complete now'),
          ),
        ],
      ),
    );

    if (openProfile == true && context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EmployeeProfileScreen(
            userId: status.userId,
            name: status.name,
            role: status.role,
            employeeId: status.employeeId,
            overrideBaseSalary: status.baseSalary,
            isSelf: true,
            canEdit: false,
          ),
        ),
      );
    }
  }
}

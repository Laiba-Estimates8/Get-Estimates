import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/firebase_inquiry_repository.dart';
import '../domain/inquiry.dart';
import 'inquiry_cubit.dart';

class InquiryPanel extends StatelessWidget {
  const InquiryPanel({super.key, required this.leadId, required this.canEdit});
  final String leadId;
  final bool canEdit;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => InquiryCubit(leadId, FirebaseInquiryRepository()),
    child: BlocBuilder<InquiryCubit, InquiryState>(
      builder: (context, state) {
        final inquiry = state.inquiry;
        if (inquiry == null) {
          return state.error == null
              ? const SizedBox.shrink()
              : Text(state.error!);
        }
        final index = EstimationInquiry.stages.indexOf(inquiry.stage);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estimation inquiry',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SelectableText(
                  'Reference: $leadId\nService: ${inquiry.service}\nStage: ${inquiry.stage}\nApp installed: ${inquiry.appInstalled}\nPreferred time: ${inquiry.preferredTime}\nConversation: ${inquiry.conversationId}\nWhatsApp assignee: ${inquiry.providerAssignee.isEmpty ? "Pending" : inquiry.providerAssignee}',
                ),
                Text(
                  inquiry.visitAt == null
                      ? 'Visit not confirmed'
                      : 'Confirmed visit: ${inquiry.visitAt!.toLocal()}',
                ),
                if (inquiry.photos.isNotEmpty)
                  SelectableText(
                    'Reference attachments:\n${inquiry.photos.join("\n")}',
                  ),
                if (state.error != null)
                  Text(state.error!, style: const TextStyle(color: Colors.red)),
                if (canEdit &&
                    index >= 0 &&
                    index < EstimationInquiry.stages.length - 1)
                  FilledButton(
                    onPressed: state.saving
                        ? null
                        : () async {
                            final cubit = context.read<InquiryCubit>();
                            final next = EstimationInquiry.stages[index + 1];
                            DateTime? visit;
                            if (next == 'Visit Scheduled') {
                              if (inquiry.assignedTo.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Assign this lead to an Office Suite team member first.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final day = await showDatePicker(
                                context: context,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (day == null || !context.mounted) return;
                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.now(),
                              );
                              if (time == null || !context.mounted) return;
                              visit = DateTime(
                                day.year,
                                day.month,
                                day.day,
                                time.hour,
                                time.minute,
                              );
                            }
                            await cubit.save(next, visit);
                          },
                    child: Text(
                      state.saving
                          ? 'Saving…'
                          : 'Mark ${EstimationInquiry.stages[index + 1]}',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

import 'package:app/features/messaging/data/support/conversation_error_message.dart';
import 'package:flutter/material.dart';

class ConversationErrorState extends StatelessWidget {
  const ConversationErrorState({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              conversationErrorMessage(error),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry conversation'),
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';

class ProfessionalChatComposer extends StatelessWidget {
  const ProfessionalChatComposer({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onPhoto,
    this.sending = false,
    this.bottomInset = 0,
  });
  final TextEditingController controller;
  final VoidCallback? onSend;
  final VoidCallback? onPhoto;
  final bool sending;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 12),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurface : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurfaceElevated : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: dark ? AppColors.darkBorder : const Color(0xFFE6E6E6),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Send photo',
              onPressed: sending ? null : onPhoto,
              iconSize: 20,
              color: dark ? AppColors.darkMutedText : AppColors.primaryGrStart,
              icon: const Icon(Icons.attach_file_rounded),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) {
                  if (!sending && controller.text.trim().isNotEmpty) {
                    onSend?.call();
                  }
                },
                style: TextStyle(
                  color: dark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                decoration: InputDecoration(
                  filled: false,
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'Write your message',
                  hintStyle: TextStyle(
                    color: dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final enabled =
                    !sending && value.text.trim().isNotEmpty && onSend != null;
                return Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: enabled ? AppColors.primaryGrGradient : null,
                    color: enabled
                        ? null
                        : dark
                        ? AppColors.darkSurface
                        : const Color(0xFFE5E7EB),
                  ),
                  child: IconButton(
                    tooltip: 'Send message',
                    onPressed: enabled ? onSend : null,
                    iconSize: 22,
                    color: Colors.white,
                    disabledColor: dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF9CA3AF),
                    icon: sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryGrStart,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/ollama_image_analysis_repository.dart';
import '../../domain/design_image_analysis.dart';
import '../cubit/design_image_analysis_cubit.dart';
import 'architect_description_editor.dart';

class ArchitectDescriptionAiButton extends StatefulWidget {
  const ArchitectDescriptionAiButton({
    super.key,
    required this.controller,
    required this.pictures,
    required this.contextText,
    this.enabled = true,
    this.analyze,
  });
  final RichDescriptionController controller;
  final List<String> Function() pictures;
  final String Function() contextText;
  final bool enabled;
  final AnalyzeDesignPictures? analyze;
  @override
  State<ArchitectDescriptionAiButton> createState() =>
      _ArchitectDescriptionAiButtonState();
}

class _ArchitectDescriptionAiButtonState
    extends State<ArchitectDescriptionAiButton> {
  late final cubit = DesignImageAnalysisCubit(
    widget.analyze ??
        const AnalyzeDesignPictures(OllamaImageAnalysisRepository()),
  );
  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  Future<void> review(DesignImageAnalysis result) async {
    final text = TextEditingController(text: result.text);
    try {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Row(
            children: [
              Icon(Icons.auto_awesome, color: Color(0xFF4F9672)),
              SizedBox(width: 10),
              Expanded(child: Text('Review AI description')),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Based on up to 3 selected pictures. Check the details before using this draft.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: text,
                    minLines: 6,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            if (widget.controller.text.trim().isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Append'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                widget.controller.text.trim().isEmpty
                    ? 'Use description'
                    : 'Replace description',
              ),
            ),
          ],
        ),
      );
      if (!mounted ||
          replace == null ||
          !widget.enabled ||
          text.text.trim().isEmpty) {
        return;
      }
      final q = widget.controller.quill;
      final start = replace ? 0 : q.document.length - 1;
      final value = '${replace ? '' : '\n\n'}${text.text.trim()}';
      q.replaceText(
        start,
        replace ? q.document.length - 1 : 0,
        value,
        TextSelection.collapsed(offset: start + value.length),
      );
    } finally {
      // Dialog exit animation must finish before its text controller is disposed.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      text.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => !kDebugMode
      ? const SizedBox.shrink()
      : BlocConsumer<DesignImageAnalysisCubit, DesignImageAnalysisState>(
          bloc: cubit,
          listener: (context, state) {
            if (state.error != null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.error!)));
            }
            if (state.result != null && widget.enabled) review(state.result!);
          },
          builder: (context, state) => TextButton.icon(
            onPressed: !widget.enabled || state.loading
                ? null
                : () => cubit.generate(widget.pictures(), widget.contextText()),
            icon: state.loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome, size: 18),
            label: Text(state.loading ? 'Analyzing…' : 'AI'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF4F9672),
            ),
          ),
        );
}

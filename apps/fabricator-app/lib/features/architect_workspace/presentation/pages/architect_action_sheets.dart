import '../widgets/architect_description_editor.dart';
import 'package:flutter/material.dart';

Future<bool> showArchitectDeleteSheet(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F0),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFF6D1D1)),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFC34E54),
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF17232A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF6A7A82), height: 1.45),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(sheetContext, false),
                  child: const Text('Keep it'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFC34E54),
                  ),
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

Future<String?> showArchitectEditorSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String initialValue,
  String hint = '',
  int maxLines = 4,
  String? initialHtml,
  Future<void> Function(String, String)? onSaveRich,
  Future<void> Function(String)? onSave,
}) async {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ArchitectEditor(
      title: title,
      label: label,
      initialValue: initialValue,
      hint: hint,
      maxLines: maxLines,
      initialHtml: initialHtml,
      onSaveRich: onSaveRich,
      onSave: onSave,
    ),
  );
}

class _ArchitectEditor extends StatefulWidget {
  const _ArchitectEditor({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.hint,
    required this.maxLines,
    this.initialHtml,
    this.onSaveRich,
    this.onSave,
  });
  final String title, label, initialValue, hint;
  final int maxLines;
  final String? initialHtml;
  final Future<void> Function(String, String)? onSaveRich;
  final Future<void> Function(String)? onSave;
  @override
  State<_ArchitectEditor> createState() => _ArchitectEditorState();
}

class _ArchitectEditorState extends State<_ArchitectEditor> {
  late final TextEditingController controller = widget.initialHtml == null
      ? TextEditingController(text: widget.initialValue)
      : RichDescriptionController(
          text: widget.initialValue,
          html: widget.initialHtml!,
        );
  bool saving = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    final value = controller.text.trim();
    if (value.isEmpty) {
      setState(() => error = 'Enter a description before saving.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (widget.onSaveRich != null) {
        await widget
            .onSaveRich!(value, (controller as RichDescriptionController).html)
            .timeout(const Duration(seconds: 20));
      } else {
        await widget.onSave?.call(value).timeout(const Duration(seconds: 20));
      }
      if (mounted) Navigator.pop(context, value);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error =
              'Unable to save. Check your connection and access, then retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext sheetContext) => PopScope(
    canPop: !saving,
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FBF9),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F9672), Color(0xFF3F7F62)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (controller is RichDescriptionController)
                ArchitectDescriptionEditor(
                  controller: controller as RichDescriptionController,
                  label: widget.label,
                  enabled: !saving,
                )
              else
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: widget.maxLines,
                  enabled: !saving,
                  decoration: InputDecoration(
                    labelText: widget.label,
                    hintText: widget.hint,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(
                        color: Color(0xFF4F9672),
                        width: 1.7,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              if (error != null)
                Semantics(liveRegion: true, child: Text(error!)),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saving ? null : save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(saving ? 'Saving...' : 'Save changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

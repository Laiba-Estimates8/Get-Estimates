import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as q;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';
import 'package:app/core/theme/app_colors.dart';

class RichDescriptionController extends TextEditingController {
  RichDescriptionController({String text = '', String html = ''})
    : super(text: text) {
    final source = html.trim().isEmpty
        ? '<p>${const HtmlEscape().convert(text).replaceAll('\n', '<br>')}</p>'
        : html;
    final delta = HtmlToDelta().convert(source);
    quill = q.QuillController(
      document: delta.isEmpty ? q.Document() : q.Document.fromDelta(delta),
      selection: const TextSelection.collapsed(offset: 0),
    );
    quill.addListener(_sync);
    _sync();
  }
  late final q.QuillController quill;
  String get html => QuillDeltaToHtmlConverter(
    quill.document.toDelta().toJson(),
    ConverterOptions.forEmail(),
  ).convert();
  void _sync() {
    super.value = TextEditingValue(
      text: quill.document.toPlainText().trimRight(),
    );
  }

  @override
  void dispose() {
    quill.removeListener(_sync);
    quill.dispose();
    super.dispose();
  }
}

class ArchitectDescriptionEditor extends StatelessWidget {
  const ArchitectDescriptionEditor({
    super.key,
    required this.controller,
    this.label = 'Description',
    this.enabled = true,
    this.action,
  });
  final RichDescriptionController controller;
  final String label;
  final bool enabled;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    controller.quill.readOnly = !enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.mutedFor(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ?action,
          ],
        ),
        const SizedBox(height: 8),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surfaceFor(context),
            border: Border.all(color: AppColors.borderFor(context)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground(context),
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderFor(context)),
                  ),
                ),
                child: ListenableBuilder(
                  listenable: controller.quill,
                  builder: (context, _) {
                    final styles = controller.quill
                        .getSelectionStyle()
                        .attributes;
                    Widget button(
                      String title,
                      String tooltip,
                      q.Attribute attribute, {
                      bool paragraph = false,
                    }) {
                      final active =
                          !paragraph &&
                          styles[attribute.key]?.value == attribute.value;
                      return Semantics(
                        selected: active,
                        child: Tooltip(
                          message: tooltip,
                          child: OutlinedButton(
                            onPressed: !enabled
                                ? null
                                : () {
                                    if (paragraph) {
                                      controller.quill.formatSelection(
                                        q.Attribute.clone(
                                          q.Attribute.header,
                                          null,
                                        ),
                                      );
                                      controller.quill.formatSelection(
                                        q.Attribute.clone(
                                          q.Attribute.list,
                                          null,
                                        ),
                                      );
                                    } else {
                                      controller.quill.formatSelection(
                                        active
                                            ? q.Attribute.clone(attribute, null)
                                            : attribute,
                                      );
                                    }
                                  },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(36, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              foregroundColor: active
                                  ? const Color(0xFF36785A)
                                  : AppColors.textFor(context),
                              backgroundColor: active
                                  ? const Color(0xFFE5F2EA)
                                  : AppColors.surfaceFor(context),
                              side: BorderSide(
                                color: active
                                    ? const Color(0xFF4F9672)
                                    : AppColors.borderFor(context),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: title == 'B'
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                fontStyle: title == 'I'
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                decoration: title == 'U'
                                    ? TextDecoration.underline
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    return Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        button('B', 'Bold', q.Attribute.bold),
                        button('I', 'Italic', q.Attribute.italic),
                        button('U', 'Underline', q.Attribute.underline),
                        button('• List', 'Bulleted list', q.Attribute.ul),
                        button('1. List', 'Numbered list', q.Attribute.ol),
                        button('Heading', 'Heading', q.Attribute.h2),
                        button(
                          'Paragraph',
                          'Paragraph',
                          q.Attribute.header,
                          paragraph: true,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Localizations.override(
                context: context,
                delegates: const [q.FlutterQuillLocalizations.delegate],
                child: q.QuillEditor.basic(
                  controller: controller.quill,
                  config: const q.QuillEditorConfig(
                    minHeight: 140,
                    maxHeight: 260,
                    padding: EdgeInsets.all(14),
                    placeholder: 'Describe your project, style and details.',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

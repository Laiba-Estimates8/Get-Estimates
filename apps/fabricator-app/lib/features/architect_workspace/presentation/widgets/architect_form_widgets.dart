import 'dart:typed_data';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';

class ArchitectFormPage extends StatelessWidget {
  const ArchitectFormPage({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.children,
    this.centerTitle = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final List<Widget> children;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: ArchitectReveal(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
            children: [
              ArchitectPageHeader(
                title: title,
                subtitle: subtitle,
                onBack: onBack,
                centerTitle: centerTitle,
              ),
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class ArchitectFormSection extends StatelessWidget {
  const ArchitectFormSection({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class ArchitectFormField extends StatelessWidget {
  const ArchitectFormField({
    required this.controller,
    required this.label,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.enabled = true,
    this.prefixText,
    this.suffixText,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final String? prefixText;
  final String? suffixText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      decoration: architectInputDecoration(
        context,
        label: label,
        hint: hint,
        prefixText: prefixText,
        suffixText: suffixText,
      ),
    );
  }
}

InputDecoration architectInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? prefixText,
  String? suffixText,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: AppColors.borderFor(context)),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefixText,
    suffixText: suffixText,
    filled: true,
    fillColor: AppColors.pageBackground(context),
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: AppColors.primaryGrStart, width: 1.6),
    ),
  );
}

class ArchitectMediaPicker extends StatelessWidget {
  const ArchitectMediaPicker({
    required this.count,
    required this.onTap,
    this.title = 'Add visuals',
    this.subtitle = 'JPG, PNG or WebP',
    this.enabled = true,
    super.key,
  });

  final int count;
  final VoidCallback onTap;
  final String title;
  final String subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.pageBackground(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryGrStart.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.add_photo_alternate_outlined,
                  color: AppColors.primaryGrStart,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.mutedFor(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGrStart,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.mutedFor(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ArchitectSelectedAssets extends StatelessWidget {
  const ArchitectSelectedAssets({
    required this.files,
    required this.onRemove,
    super.key,
  });

  final List<XFile> files;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: files.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) =>
            _SelectedAsset(file: files[index], onRemove: () => onRemove(index)),
      ),
    );
  }
}

class _SelectedAsset extends StatelessWidget {
  const _SelectedAsset({required this.file, required this.onRemove});

  final XFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: FutureBuilder<Uint8List>(
            future: file.readAsBytes(),
            builder: (context, snapshot) {
              if (snapshot.hasError ||
                  (snapshot.hasData && snapshot.data!.isEmpty)) {
                return const _SelectedAssetFallback();
              }
              if (!snapshot.hasData) {
                return const SizedBox(
                  width: 82,
                  height: 82,
                  child: ColoredBox(
                    color: Color(0xFFEAF4EF),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              return Image.memory(
                snapshot.data!,
                width: 82,
                height: 82,
                fit: BoxFit.cover,
                cacheWidth: 164,
                cacheHeight: 164,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => const _SelectedAssetFallback(),
              );
            },
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child: const CircleAvatar(
              radius: 11,
              backgroundColor: Color(0xC9000000),
              child: Icon(Icons.close_rounded, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedAssetFallback extends StatelessWidget {
  const _SelectedAssetFallback();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 82,
      height: 82,
      child: ColoredBox(
        color: Color(0xFFEAF4EF),
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: AppColors.primaryGrEnd,
          ),
        ),
      ),
    );
  }
}

class ArchitectPrimaryButton extends StatelessWidget {
  const ArchitectPrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon = Icons.check_rounded,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon),
      label: Text(loading ? 'Saving…' : label),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: AppColors.primaryGrStart,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';

/// A compact field with a scrollable, touch-friendly selection sheet.
class ArchitectSelectionField extends StatelessWidget {
  const ArchitectSelectionField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.categoryIcons = false,
  });
  final String label;
  final Map<String, String> options;
  final String? value;
  final ValueChanged<String>? onChanged;
  final bool categoryIcons;

  IconData _icon(String id) => switch (id) {
    'main_gate' => Icons.fence_rounded,
    'entrance_door' || 'room_door' => Icons.door_front_door_outlined,
    'windows' || 'window' => Icons.window_outlined,
    'railings' || 'railing' => Icons.stairs_outlined,
    'safety_grills' || 'safety_grill' => Icons.grid_4x4_rounded,
    'kitchen_cabinets' || 'kitchen_cabinet' => Icons.kitchen_outlined,
    'clothing_wardrobe' || 'wardrobe_panels' => Icons.shelves,
    'space_designer' => Icons.chair_outlined,
    'ceilings' => Icons.roofing_outlined,
    'architecture' => Icons.villa_outlined,
    _ => Icons.category_outlined,
  };

  Future<void> _open(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surfaceFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        categoryIcons
                            ? 'Choose category'
                            : 'Choose subcategory',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close picker',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Text(
                  'Select the best match for your design',
                  style: TextStyle(color: AppColors.mutedFor(context)),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: options.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final option = options.entries.elementAt(index);
                    final active = option.key == value;
                    const green = Color(0xFF4C9475);
                    return Material(
                      color: active
                          ? green.withValues(alpha: .12)
                          : AppColors.pageBackground(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: active ? green : AppColors.borderFor(context),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        minTileHeight: 64,
                        leading: Icon(
                          categoryIcons
                              ? _icon(option.key)
                              : Icons.meeting_room_outlined,
                          color: active ? green : AppColors.mutedFor(context),
                        ),
                        title: Text(
                          option.value,
                          style: TextStyle(
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        trailing: Icon(
                          active
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 22,
                          color: active ? green : AppColors.borderFor(context),
                        ),
                        onTap: () => Navigator.pop(context, option.key),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) onChanged?.call(selected);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onChanged != null,
    child: Material(
      color: AppColors.surfaceFor(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onChanged == null ? null : () => _open(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            enabled: onChanged != null,
            prefixIcon: Icon(
              categoryIcons ? _icon(value ?? '') : Icons.meeting_room_outlined,
              color: const Color(0xFF4C9475),
            ),
            suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.borderFor(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.borderFor(context)),
            ),
          ),
          child: Text(
            options[value] ?? 'Select subcategory',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textFor(context),
            ),
          ),
        ),
      ),
    ),
  );
}

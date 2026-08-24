import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ArchitectSettingsPage extends StatefulWidget {
  const ArchitectSettingsPage({
    super.key,
    required this.onBack,
    required this.onOpenProfile,
    required this.onSignOut,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenProfile;
  final Future<void> Function() onSignOut;

  @override
  State<ArchitectSettingsPage> createState() => _ArchitectSettingsPageState();
}

class _ArchitectSettingsPageState extends State<ArchitectSettingsPage> {
  static const _notificationsKey = 'architect.settings.notifications';
  static const _inquiryAlertsKey = 'architect.settings.inquiryAlerts';
  static const _availableKey = 'architect.settings.available';

  bool _notifications = true;
  bool _inquiryAlerts = true;
  bool _available = true;
  bool _loading = true;
  final _store = ArchitectWorkspaceStore.instance;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _store.load();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _notifications = prefs.getBool(_notificationsKey) ?? true;
      _inquiryAlerts = prefs.getBool(_inquiryAlertsKey) ?? true;
      _available = prefs.getBool(_availableKey) ?? true;
      _loading = false;
    });
  }

  Future<void> _setPreference(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryGrEnd,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF55A579), Color(0xFF2F765A)],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : ArchitectReveal(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(36, 24, 36, 118),
                    children: [
                      Text(
                        'Profile Settings',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _ArchitectAccountCard(
                        name: _store.profileName,
                        role: _store.profileRole,
                        imageUrl: _store.profilePhotoUrl,
                        verified: _store.profileComplete,
                        onEdit: widget.onOpenProfile,
                      ),
                      const SizedBox(height: 26),
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable:
                            AppThemeController.instance.themeModeNotifier,
                        builder: (context, mode, _) => _ArchitectThemeCard(
                          mode: mode,
                          onSelect: (next) =>
                              AppThemeController.instance.setThemeMode(next),
                        ),
                      ),
                      const SizedBox(height: 26),
                      _ArchitectHelpCard(
                        onFaq: () => _showInfoSheet(
                          context,
                          icon: Icons.help_outline_rounded,
                          title: 'Architect FAQ',
                          message:
                              'Find answers about verification, your design library, services, and homeowner inquiries.',
                        ),
                        onSupport: () => _showInfoSheet(
                          context,
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'Contact support',
                          message:
                              'Our support team can help with your architect workspace and account.',
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    if (mode == ThemeMode.dark) return 'Dark theme';
    if (mode == ThemeMode.system) return 'Follow device theme';
    return 'Light theme';
  }

  Future<void> _showAppearanceSheet(
    BuildContext context,
    ThemeMode current,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: _SheetHandle()),
            const SizedBox(height: 20),
            Text(
              'Appearance',
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose how your architect workspace feels.',
              style: TextStyle(color: AppColors.mutedFor(context)),
            ),
            const SizedBox(height: 16),
            for (final option in [
              (ThemeMode.light, Icons.wb_sunny_outlined, 'Light theme'),
              (ThemeMode.dark, Icons.nightlight_outlined, 'Dark theme'),
              (
                ThemeMode.system,
                Icons.phone_android_outlined,
                'Use device setting',
              ),
            ])
              RadioListTile<ThemeMode>(
                value: option.$1,
                groupValue: current,
                onChanged: (mode) async {
                  if (mode == null) return;
                  await AppThemeController.instance.setThemeMode(mode);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                secondary: Icon(option.$2, color: AppColors.primaryGrEnd),
                title: Text(option.$3),
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primaryGrEnd,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showInfoSheet(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 30),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: _SheetHandle()),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 29,
              backgroundColor: const Color(0xFFEAF4EF),
              child: Icon(icon, color: AppColors.primaryGrEnd, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of workspace?'),
        content: const Text(
          'Your profile and workspace data will stay safely saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (shouldSignOut == true) await widget.onSignOut();
  }
}

class _ArchitectAccountCard extends StatelessWidget {
  const _ArchitectAccountCard({
    required this.name,
    required this.role,
    required this.imageUrl,
    required this.verified,
    required this.onEdit,
  });

  final String name;
  final String role;
  final String imageUrl;
  final bool verified;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final displayName = name.trim().isEmpty ? 'Architect' : name.trim();
    final displayRole = role.trim().isEmpty ? 'Architect' : role.trim();
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Card(
      color: const Color(0xFFEAF4EF),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.primaryGrStart,
                  backgroundImage: imageUrl.trim().isEmpty
                      ? null
                      : NetworkImage(imageUrl),
                  child: imageUrl.trim().isEmpty
                      ? Text(
                          initials.isEmpty ? 'AR' : initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGrEnd,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          verified ? 'Verified architect' : displayRole,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onEdit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGrStart,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(58),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(19),
                  ),
                ),
                child: const Text('Edit profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchitectThemeCard extends StatelessWidget {
  const _ArchitectThemeCard({required this.mode, required this.onSelect});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFEAF4EF),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Theme Preference',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Choose how the app looks across all screens.',
              style: TextStyle(color: AppColors.mutedFor(context)),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8F5),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFDCEBE2)),
              ),
              child: Row(
                children: [
                  _ThemeChoice(
                    icon: Icons.wb_sunny_rounded,
                    title: 'Light',
                    detail: 'Bright',
                    selected: mode == ThemeMode.light,
                    onTap: () => onSelect(ThemeMode.light),
                  ),
                  _ThemeChoice(
                    icon: Icons.nightlight_round,
                    title: 'Dark',
                    detail: 'Night',
                    selected: mode == ThemeMode.dark,
                    onTap: () => onSelect(ThemeMode.dark),
                  ),
                  _ThemeChoice(
                    icon: Icons.settings_suggest_rounded,
                    title: 'Auto',
                    detail: 'Device',
                    selected: mode == ThemeMode.system,
                    onTap: () => onSelect(ThemeMode.system),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.icon,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryGrStart : Colors.transparent,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : AppColors.text,
                size: 27,
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFFEAF4EF)
                      : AppColors.mutedText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchitectHelpCard extends StatelessWidget {
  const _ArchitectHelpCard({required this.onFaq, required this.onSupport});

  final VoidCallback onFaq;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFEAF4EF),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 28, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Help & Support',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            _HelpRow(
              icon: Icons.help_outline_rounded,
              title: 'FAQ',
              subtitle: 'Frequently asked questions',
              onTap: onFaq,
            ),
            const Divider(height: 1, color: Color(0xFFFFFFFF)),
            _HelpRow(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Contact Support',
              subtitle: 'Get help from our team',
              onTap: onSupport,
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Icon(icon, color: AppColors.text, size: 27),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.text),
    );
  }
}

class _ProfileSettingCard extends StatelessWidget {
  const _ProfileSettingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x233F8065),
              blurRadius: 18,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 29,
              backgroundColor: Color(0xFFEAF4EF),
              child: Icon(
                Icons.architecture_rounded,
                color: Color(0xFF3F7F62),
                size: 29,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your architect profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Manage what homeowners see',
                    style: TextStyle(color: Color(0xFFD8E9DF)),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white70,
              size: 17,
            ),
          ],
        ),
      ),
    ),
  );
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: AppColors.mutedFor(context),
      fontSize: 10,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.3,
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surfaceFor(context),
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: AppColors.borderFor(context)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0B0F5138),
          blurRadius: 14,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Column(children: children),
  );
}

class _SettingsDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    indent: 68,
    endIndent: 18,
    color: AppColors.borderFor(context),
  );
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    leading: _SettingsIcon(icon: icon),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(subtitle),
    ),
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    leading: _SettingsIcon(icon: icon),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(subtitle),
    ),
    trailing: Switch.adaptive(
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.primaryGrEnd,
    ),
  );
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4EF),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: AppColors.primaryGrEnd, size: 21),
  );
}

class _SettingsBackButton extends StatelessWidget {
  const _SettingsBackButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceFor(context),
    elevation: 3,
    shape: const CircleBorder(),
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: const SizedBox(
        width: 48,
        height: 48,
        child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
      ),
    ),
  );
}

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 5,
    decoration: BoxDecoration(
      color: AppColors.mutedFor(context).withValues(alpha: .35),
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

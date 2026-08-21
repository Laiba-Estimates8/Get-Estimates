import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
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

  @override
  void initState() {
    super.initState();
    _loadPreferences();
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
    final muted = AppColors.mutedFor(context);
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ArchitectReveal(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 34),
                  children: [
                    Row(
                      children: [
                        _SettingsBackButton(onTap: widget.onBack),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Settings',
                                style: TextStyle(
                                  color: AppColors.textFor(context),
                                  fontSize: 29,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.8,
                                ),
                              ),
                              Text(
                                'Make your workspace feel like yours.',
                                style: TextStyle(color: muted, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceFor(context),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.borderFor(context),
                            ),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: AppColors.primaryGrEnd,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _ProfileSettingCard(onTap: widget.onOpenProfile),
                    const SizedBox(height: 24),
                    _SettingsSectionLabel(label: 'WORKSPACE'),
                    const SizedBox(height: 9),
                    _SettingsCard(
                      children: [
                        _SettingsSwitchTile(
                          icon: Icons.visibility_outlined,
                          title: 'Available for new inquiries',
                          subtitle: _available
                              ? 'Homeowners can contact you'
                              : 'Your profile is temporarily paused',
                          value: _available,
                          onChanged: (value) async {
                            setState(() => _available = value);
                            await _setPreference(_availableKey, value);
                          },
                        ),
                        _SettingsDivider(),
                        _SettingsActionTile(
                          icon: Icons.person_outline_rounded,
                          title: 'Edit architect profile',
                          subtitle: 'Update your public information',
                          onTap: widget.onOpenProfile,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _SettingsSectionLabel(label: 'NOTIFICATIONS'),
                    const SizedBox(height: 9),
                    _SettingsCard(
                      children: [
                        _SettingsSwitchTile(
                          icon: Icons.notifications_none_rounded,
                          title: 'Workspace notifications',
                          subtitle: 'Keep up with profile activity',
                          value: _notifications,
                          onChanged: (value) async {
                            setState(() {
                              _notifications = value;
                              if (!value) _inquiryAlerts = false;
                            });
                            await _setPreference(_notificationsKey, value);
                            if (!value) {
                              await _setPreference(_inquiryAlertsKey, false);
                            }
                          },
                        ),
                        _SettingsDivider(),
                        _SettingsSwitchTile(
                          icon: Icons.mark_email_unread_outlined,
                          title: 'New inquiry alerts',
                          subtitle: 'Get notified when a homeowner reaches out',
                          value: _inquiryAlerts,
                          onChanged: _notifications
                              ? (value) async {
                                  setState(() => _inquiryAlerts = value);
                                  await _setPreference(
                                    _inquiryAlertsKey,
                                    value,
                                  );
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _SettingsSectionLabel(label: 'PREFERENCES'),
                    const SizedBox(height: 9),
                    _SettingsCard(
                      children: [
                        ValueListenableBuilder<ThemeMode>(
                          valueListenable:
                              AppThemeController.instance.themeModeNotifier,
                          builder: (context, mode, _) => _SettingsActionTile(
                            icon: Icons.dark_mode_outlined,
                            title: 'Appearance',
                            subtitle: _themeLabel(mode),
                            onTap: () => _showAppearanceSheet(context, mode),
                          ),
                        ),
                        _SettingsDivider(),
                        _SettingsActionTile(
                          icon: Icons.lock_outline_rounded,
                          title: 'Privacy & security',
                          subtitle: 'Your account and data controls',
                          onTap: () => _showInfoSheet(
                            context,
                            icon: Icons.shield_outlined,
                            title: 'Privacy & security',
                            message:
                                'Your profile data is only shared with homeowners after approval. You can pause availability at any time from Workspace settings.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _SettingsSectionLabel(label: 'SUPPORT'),
                    const SizedBox(height: 9),
                    _SettingsCard(
                      children: [
                        _SettingsActionTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Help centre',
                          subtitle:
                              'Get answers about your architect workspace',
                          onTap: () => _showInfoSheet(
                            context,
                            icon: Icons.auto_awesome_rounded,
                            title: 'Architect support',
                            message:
                                'For help with your profile, verification, inquiries, or uploaded work, contact the Get Estimates support team from your account email.',
                          ),
                        ),
                        _SettingsDivider(),
                        _SettingsActionTile(
                          icon: Icons.info_outline_rounded,
                          title: 'About Get Estimates',
                          subtitle: 'Architect workspace · v1.0',
                          onTap: () => _showInfoSheet(
                            context,
                            icon: Icons.architecture_rounded,
                            title: 'Get Estimates',
                            message:
                                'A considered workspace for architects to present their work, manage services, and connect with homeowners.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () => _confirmSignOut(context),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB9574C),
                        minimumSize: const Size.fromHeight(54),
                        side: const BorderSide(color: Color(0xFFE5BDB7)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Your studio, your standards.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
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

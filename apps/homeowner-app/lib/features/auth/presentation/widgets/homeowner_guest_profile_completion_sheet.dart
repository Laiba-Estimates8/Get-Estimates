import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/shared/widgets/legal_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class HomeownerGuestProfileCompletionSheet extends StatefulWidget {
  const HomeownerGuestProfileCompletionSheet({
    super.key,
    required this.phoneNumber,
  });

  final String phoneNumber;

  static Future<OtpSignupDraft?> show(
    BuildContext context, {
    required String phoneNumber,
  }) {
    return showModalBottomSheet<OtpSignupDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          HomeownerGuestProfileCompletionSheet(phoneNumber: phoneNumber),
    );
  }

  @override
  State<HomeownerGuestProfileCompletionSheet> createState() =>
      _HomeownerGuestProfileCompletionSheetState();
}

class _HomeownerGuestProfileCompletionSheetState
    extends State<HomeownerGuestProfileCompletionSheet> {
  final TextEditingController _fullNameController = TextEditingController();
  bool _hasAcceptedTerms = true;
  bool _attemptedSubmit = false;
  String? _selectedCity;

  static const List<String> _pakistanCities = [
    'Lahore',
    'Islamabad',
    'Karachi',
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
  }

  String? get _nameError {
    if (!_attemptedSubmit) return null;
    if (_fullNameController.text.trim().isEmpty) {
      return 'Please enter your full name.';
    }
    return null;
  }

  String? get _cityError {
    if (!_attemptedSubmit) return null;
    final city = _selectedCity?.trim();
    if (city == null || city.isEmpty) {
      return 'Please select your city.';
    }
    return null;
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  void _submit() {
    setState(() => _attemptedSubmit = true);
    final fullName = _fullNameController.text.trim();
    final city = _selectedCity?.trim();
    if (fullName.isEmpty ||
        city == null ||
        city.isEmpty ||
        !_hasAcceptedTerms) {
      HomeownerLogger.warning('auth_guest_profile_submit_blocked', {
        'feature': 'auth',
        'route': 'guest_profile_completion_sheet',
        'traceId': HomeownerLogger.ensureTraceId('auth'),
        'hasName': fullName.isNotEmpty,
        'hasCity': city?.isNotEmpty == true,
        'acceptedTerms': _hasAcceptedTerms,
      });
      return;
    }
    HomeownerLogger.uiAction('auth_guest_profile_submit', {
      'feature': 'auth',
      'route': 'guest_profile_completion_sheet',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'phone': HomeownerLogger.redactPhone(widget.phoneNumber),
      'city': city,
    });
    Navigator.of(context).pop(OtpSignupDraft(fullName: fullName, city: city));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181818) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Complete your account',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'We verified ${widget.phoneNumber}. Add your name and city to create your homeowner account.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : const Color(0xFF5B6472),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _fullNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Full name',
                    errorText: _nameError,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCity,
                  items: _pakistanCities
                      .map(
                        (city) => DropdownMenuItem<String>(
                          value: city,
                          child: Text(city),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _selectedCity = value),
                  decoration: InputDecoration(
                    labelText: 'City',
                    errorText: _cityError,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _hasAcceptedTerms,
                      onChanged: (value) {
                        setState(() => _hasAcceptedTerms = value ?? false);
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text:
                                    'By creating your account, you agree to our ',
                              ),
                              TextSpan(
                                text: 'Terms Conditions',
                                style: const TextStyle(
                                  color: Color(0xFF2F7C5C),
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _showLegalDialog('Terms Conditions'),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(
                                  color: Color(0xFF2F7C5C),
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _showLegalDialog('Privacy Policy'),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF5B6472),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Create account'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      HomeownerLogger.uiAction('auth_guest_profile_dismissed', {
                        'feature': 'auth',
                        'route': 'guest_profile_completion_sheet',
                        'traceId': HomeownerLogger.ensureTraceId('auth'),
                        'phone': HomeownerLogger.redactPhone(
                          widget.phoneNumber,
                        ),
                      });
                      Navigator.of(context).pop();
                    },
                    child: const Text('Not now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

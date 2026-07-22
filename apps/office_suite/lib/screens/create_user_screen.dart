import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:office_suite/services/user_management_service.dart';

/// All selectable roles and their display labels.
const List<Map<String, String>> _kRoles = [
  {'value': 'SuperAdmin', 'label': 'Super Admin'},
  {'value': 'CTO', 'label': 'Chief Technology Officer (CTO)'},
  {'value': 'OperationsManager', 'label': 'Admin / Operations Manager'},
  {'value': 'MAG', 'label': 'Market Analysis & Growth'},
  {'value': 'SalesManager', 'label': 'Sales Manager'},
  {'value': 'FSE', 'label': 'Field Sales Executive (FSE)'},
  {'value': 'QC', 'label': 'Quality Control (QC)'},
  {'value': 'VettingOfficer', 'label': 'Vetting Officer'},
  {'value': 'CX', 'label': 'Customer Experience (CX)'},
  {'value': 'HR', 'label': 'Human Resources (HR)'},
  {'value': 'FinanceAccounts', 'label': 'Finance & Accounts'},
  {'value': 'TechnologyDevelopment', 'label': 'Technology Development'},
];

class CreateUserScreen extends StatefulWidget {
  const CreateUserScreen({super.key});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

/// Default password assigned to every newly-created employee. They sign in
/// with their email + this password and can change it later.
const String kDefaultEmployeePassword = '123456';

/// Domain that every Office Suite login email must end with.
const String kCompanyEmailDomain = '@getestimates.pk';

/// Country dial code shown as a non-editable prefix on the phone field.
const String kPhoneDialCode = '+92 ';

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _passwordController = TextEditingController(
    text: kDefaultEmployeePassword,
  );
  final _confirmPasswordController = TextEditingController(
    text: kDefaultEmployeePassword,
  );
  final _salaryController = TextEditingController();
  final _employeeIdController = TextEditingController();

  final UserManagementService _service = UserManagementService();

  // Allowed characters for the local-part of the company email. We disallow
  // '@' because the domain is appended automatically.
  static final RegExp _emailLocalRegex = RegExp(r'^[A-Za-z0-9._%+\-]+$');

  final Set<String> _selectedRoles = <String>{};
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  /// First selected role drives the home dashboard and the employee-ID prefix.
  String? get _primaryRole =>
      _selectedRoles.isEmpty ? null : _selectedRoles.first;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _salaryController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  void _regenerateEmployeeId() {
    final primary = _primaryRole;
    if (primary != null) {
      setState(() {
        _employeeIdController.text = generateEmployeeId(primary);
      });
    }
  }

  void _toggleRole(String role) {
    setState(() {
      if (_selectedRoles.contains(role)) {
        _selectedRoles.remove(role);
      } else {
        _selectedRoles.add(role);
      }
      // Keep Employee ID consistent with the (new) primary role.
      if (_selectedRoles.isNotEmpty) {
        _employeeIdController.text = generateEmployeeId(_primaryRole!);
      } else {
        _employeeIdController.clear();
      }
    });
  }

  String _composeEmail() {
    var local = _emailController.text.trim().toLowerCase();
    if (local.contains('@')) {
      local = local.split('@').first;
    }
    return '$local$kCompanyEmailDomain';
  }

  String _composePhone() {
    var digits = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0092')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('92')) {
      digits = digits.substring(2);
    }
    if (digits.startsWith('0')) {
      digits = digits.replaceFirst(RegExp(r'^0+'), '');
    }
    if (digits.isEmpty) return '';
    return '+92$digits';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one department/role'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final email = _composeEmail();
      final phone = _composePhone();
      await _service.createUser(
        name: _nameController.text.trim(),
        role: _primaryRole!,
        roles: _selectedRoles.toList(),
        employeeId: _employeeIdController.text.trim(),
        password: _passwordController.text,
        email: email,
        phone: phone,
        dateOfBirth: DateTime.tryParse(_dateOfBirthController.text.trim()),
        baseSalary: double.tryParse(_salaryController.text.trim()) ?? 0,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User created! Login email: $email'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Employee'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: primary.withValues(alpha: 0.12),
                            radius: 24,
                            child: Icon(
                              Icons.person_add,
                              color: primary,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'New Employee',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Email is used to log in. Default password '
                                  'is "$kDefaultEmployeePassword" — share it '
                                  'with the new employee.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Full Name
                      _field(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'e.g. Jane Doe',
                        icon: Icons.badge_outlined,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Employee Email (login) — domain is fixed.
                      _field(
                        controller: _emailController,
                        label: 'Employee Email (used to log in)',
                        hint: 'e.g. ayesha.hr',
                        icon: Icons.alternate_email,
                        keyboardType: TextInputType.emailAddress,
                        suffixText: kCompanyEmailDomain,
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s|@')),
                          LengthLimitingTextInputFormatter(64),
                        ],
                        validator: (v) {
                          var value = (v ?? '').trim().toLowerCase();
                          if (value.endsWith(kCompanyEmailDomain)) {
                            value = value.substring(
                              0,
                              value.length - kCompanyEmailDomain.length,
                            );
                          }
                          if (value.contains('@')) {
                            value = value.split('@').first;
                          }
                          if (value.isEmpty) {
                            return 'Email is required for login';
                          }
                          if (!_emailLocalRegex.hasMatch(value)) {
                            return 'Only letters, digits, . _ - + are allowed';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Phone — country code is fixed.
                      _field(
                        controller: _phoneController,
                        label: 'Phone Number',
                        hint: '3XX XXX XXXX',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        prefixText: kPhoneDialCode,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9 \-]'),
                          ),
                          LengthLimitingTextInputFormatter(15),
                        ],
                        validator: (v) {
                          final digits = (v ?? '').replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );
                          if (digits.isEmpty) return null;
                          if (digits.length < 9 || digits.length > 12) {
                            return 'Enter a valid Pakistani phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Date of birth — stored on the shared employee profile.
                      TextFormField(
                        controller: _dateOfBirthController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Date of Birth',
                          hintText: 'Select employee date of birth',
                          prefixIcon: const Icon(Icons.cake_outlined),
                          suffixIcon: const Icon(Icons.calendar_month_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        onTap: () async {
                          final now = DateTime.now();
                          final current =
                              DateTime.tryParse(_dateOfBirthController.text) ??
                              DateTime(now.year - 18, now.month, now.day);
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: current,
                            firstDate: DateTime(1940),
                            lastDate: DateTime(now.year, now.month, now.day),
                          );
                          if (picked != null) {
                            _dateOfBirthController.text =
                                '${picked.year.toString().padLeft(4, '0')}-'
                                '${picked.month.toString().padLeft(2, '0')}-'
                                '${picked.day.toString().padLeft(2, '0')}';
                          }
                        },
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (text.isEmpty) return 'Date of birth is required';
                          final parsed = DateTime.tryParse(text);
                          if (parsed == null ||
                              parsed.isAfter(DateTime.now())) {
                            return 'Select a valid date of birth';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Department / Role — multi-select.
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.business_center_outlined,
                                  size: 18,
                                  color: Colors.grey[700],
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Departments / Roles',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (_selectedRoles.length > 1)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${_selectedRoles.length} selected',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pick one or more — the employee will see modules '
                              'from every selected role. The first selection is '
                              'their primary department.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _kRoles.map((r) {
                                final value = r['value']!;
                                final selected = _selectedRoles.contains(value);
                                final isPrimary =
                                    selected && _primaryRole == value;
                                return FilterChip(
                                  selected: selected,
                                  showCheckmark: false,
                                  avatar: isPrimary
                                      ? Icon(
                                          Icons.star,
                                          size: 14,
                                          color: primary,
                                        )
                                      : null,
                                  label: Text(r['label']!),
                                  onSelected: (_) => _toggleRole(value),
                                  selectedColor: primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  side: BorderSide(
                                    color: selected
                                        ? primary
                                        : Colors.grey.shade400,
                                  ),
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? primary
                                        : Colors.grey.shade800,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                );
                              }).toList(),
                            ),
                            if (_selectedRoles.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Please select at least one department',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Employee ID (auto-generated, read-only but copyable)
                      TextFormField(
                        controller: _employeeIdController,
                        readOnly: true,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Employee ID (auto-generated)',
                          hintText: 'Select a department first',
                          prefixIcon: const Icon(Icons.badge),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Copy
                              if (_employeeIdController.text.isNotEmpty)
                                IconButton(
                                  tooltip: 'Copy ID',
                                  icon: const Icon(Icons.copy, size: 18),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: _employeeIdController.text,
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Employee ID copied'),
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                ),
                              // Regenerate
                              IconButton(
                                tooltip: 'Regenerate ID',
                                icon: const Icon(Icons.refresh, size: 18),
                                onPressed: _regenerateEmployeeId,
                              ),
                            ],
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Generate an Employee ID first'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.blue.shade700,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Format: [DEPT][YYYYMMDD][4-digit random]  '
                                'e.g. FSE202602214821\n'
                                'Employees log in with their email + password '
                                '(Employee ID also works).',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Base Salary
                      _field(
                        controller: _salaryController,
                        label: 'Base Salary (PKR)',
                        hint: '0.00',
                        icon: Icons.payments_outlined,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d*'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Password (defaults to 123456; admin may override)
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText:
                              'Default: $kDefaultEmployeePassword '
                              '(min. 6 chars)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password is required';
                          }
                          if (v.length < 6) {
                            return 'Minimum 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Confirm Password
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (v) {
                          if (v != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 28),

                      // Submit
                      ElevatedButton.icon(
                        onPressed: _isLoading ? null : _submit,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(
                          _isLoading ? 'Creating…' : 'Create Employee Account',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    String? prefixText,
    String? suffixText,
  }) {
    const affixStyle = TextStyle(
      color: Color(0xFF374151),
      fontWeight: FontWeight.w600,
    );
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        prefixText: prefixText,
        suffixText: suffixText,
        prefixStyle: prefixText != null ? affixStyle : null,
        suffixStyle: suffixText != null ? affixStyle : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      validator: validator,
    );
  }
}

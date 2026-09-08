import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/change_employee_password.dart';
import '../employee_password_feature.dart';
import 'employee_password_cubit.dart';

Future<void> showChangeEmployeePasswordDialog(
  BuildContext context, {
  required String targetUid,
  required String employeeName,
  required String employeeId,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => BlocProvider(
    create: (_) => createEmployeePasswordCubit(),
    child: ChangeEmployeePasswordDialog(
      targetUid: targetUid,
      employeeName: employeeName,
      employeeId: employeeId,
    ),
  ),
);

class ChangeEmployeePasswordDialog extends StatefulWidget {
  const ChangeEmployeePasswordDialog({
    super.key,
    required this.targetUid,
    required this.employeeName,
    required this.employeeId,
  });
  final String targetUid;
  final String employeeName;
  final String employeeId;
  @override
  State<ChangeEmployeePasswordDialog> createState() =>
      _ChangeEmployeePasswordDialogState();
}

class _ChangeEmployeePasswordDialogState
    extends State<ChangeEmployeePasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _visible = false;
  bool _currentVisible = false;
  bool _confirmationVisible = false;
  static const _ink = Color(0xFF123F35);

  InputDecoration _decoration(
    String label,
    bool visible,
    VoidCallback? toggle,
    String tooltip,
  ) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    labelStyle: const TextStyle(color: Color(0xFF4C625C), fontSize: 13),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFD4E1DB)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _ink, width: 2),
    ),
    suffixIconConstraints: const BoxConstraints(minWidth: 100, minHeight: 52),
    suffixIcon: Padding(
      padding: const EdgeInsets.all(5),
      child: Tooltip(
        message: tooltip,
        child: TextButton.icon(
          onPressed: toggle,
          style: TextButton.styleFrom(
            foregroundColor: _ink,
            backgroundColor: const Color(0xFFE9F2EC),
            minimumSize: const Size(90, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: Icon(
            visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 21,
          ),
          label: Text(
            visible ? 'Hide' : 'Show',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ),
  );
  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<EmployeePasswordCubit, EmployeePasswordState>(
    listener: (context, state) {
      if (state.result == null) return;
      _current.clear();
      _password.clear();
      _confirm.clear();
      final result = state.result!;
      final message = !result.sessionsRevoked
          ? 'Password changed. Existing-session revocation needs administrator follow-up.'
          : !result.auditRecorded
          ? 'Password changed. Audit completion needs administrator follow-up.'
          : 'Password changed. The employee can sign in with the new password.';
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    },
    builder: (context, state) => PopScope(
      canPop: !state.busy,
      child: AlertDialog(
        backgroundColor: const Color(0xFFF6F9F5),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: Color(0xFFD8E4DC)),
        ),
        titlePadding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 28),
        actionsPadding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF123F35), Color(0xFF39745C)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                color: Color(0xFFE5D9AE),
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ACCOUNT SECURITY',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: Color(0xFF61776C),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Change employee password',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F0E9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.employeeName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'User ID: ${widget.employeeId}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4C625C),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Confirm the employee’s identity, then set their new password.',
                    style: TextStyle(
                      color: Color(0xFF4C625C),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _current,
                    enabled: !state.busy,
                    obscureText: !_currentVisible,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: _decoration(
                      'Your current password',
                      _currentVisible,
                      state.busy
                          ? null
                          : () => setState(
                              () => _currentVisible = !_currentVisible,
                            ),
                      _currentVisible
                          ? 'Hide administrator password'
                          : 'Show administrator password',
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your current password.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    enabled: !state.busy,
                    obscureText: !_visible,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration:
                        _decoration(
                          'New employee password',
                          _visible,
                          state.busy
                              ? null
                              : () => setState(() => _visible = !_visible),
                          _visible ? 'Hide password' : 'Show password',
                        ).copyWith(
                          helperText:
                              '8–128 characters · uppercase, lowercase, number & special character',
                          helperMaxLines: 3,
                        ),
                    validator: (value) => validateEmployeePassword(value ?? ''),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirm,
                    enabled: !state.busy,
                    obscureText: !_confirmationVisible,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: _decoration(
                      'Confirm new password',
                      _confirmationVisible,
                      state.busy
                          ? null
                          : () => setState(
                              () =>
                                  _confirmationVisible = !_confirmationVisible,
                            ),
                      _confirmationVisible
                          ? 'Hide password confirmation'
                          : 'Show password confirmation',
                    ),
                    validator: (value) => value != _password.text
                        ? 'The passwords do not match.'
                        : null,
                  ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          state.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: state.busy
                ? null
                : () {
                    if (_form.currentState!.validate()) {
                      context.read<EmployeePasswordCubit>().submit(
                        targetUid: widget.targetUid,
                        administratorPassword: _current.text,
                        newPassword: _password.text,
                        confirmation: _confirm.text,
                      );
                    }
                  },
            icon: state.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_reset),
            label: Text(state.busy ? 'Changing…' : 'Change password'),
          ),
        ],
      ),
    ),
  );
}

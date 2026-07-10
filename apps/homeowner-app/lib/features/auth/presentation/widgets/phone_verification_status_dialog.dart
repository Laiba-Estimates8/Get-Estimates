import 'dart:async';
import 'dart:ui';

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum PhoneVerificationUiState { idle, verifying, success, failed }

typedef PhoneVerificationRetryCallback = Future<void> Function();

class PhoneVerificationDialogController extends ChangeNotifier {
  static const Duration defaultSuccessVisibleDuration = Duration(
    milliseconds: 1200,
  );

  PhoneVerificationUiState _state = PhoneVerificationUiState.idle;
  BuildContext? _dialogContext;
  bool _dialogMounted = false;
  String _title = 'Verifying your app…';
  String _message = 'Please wait while we confirm this app installation.';
  PhoneVerificationRetryCallback? _onRetry;
  int _transitionToken = 0;
  bool _isDisposed = false;

  PhoneVerificationUiState get state => _state;
  String get title => _title;
  String get message => _message;
  bool get isActive => _state != PhoneVerificationUiState.idle;
  bool get isVerifying => _state == PhoneVerificationUiState.verifying;
  bool get needsRestore => isActive && !_dialogMounted;
  bool get showRetryAction => _state == PhoneVerificationUiState.failed;
  bool get canDismissFromBackdrop =>
      _state == PhoneVerificationUiState.success ||
      _state == PhoneVerificationUiState.failed;

  Future<void> showVerifying(
    BuildContext context, {
    String title = 'Verifying your app…',
    String message = 'Please wait while we confirm this app installation.',
  }) async {
    if (_isDisposed) return;
    _transitionToken++;
    _state = PhoneVerificationUiState.verifying;
    _title = title;
    _message = message;
    _onRetry = null;
    notifyListeners();
    await ensureVisible(context);
  }

  void updateVerifyingMessage({String? title, required String message}) {
    if (_isDisposed || _state != PhoneVerificationUiState.verifying) return;
    if (title != null) {
      _title = title;
    }
    _message = message;
    notifyListeners();
  }

  Future<void> showSuccess(
    BuildContext context, {
    String title = 'Verification successful',
    String message = 'Your app has been verified.',
    Duration visibleDuration = defaultSuccessVisibleDuration,
  }) async {
    if (_isDisposed) return;
    final token = ++_transitionToken;
    _state = PhoneVerificationUiState.success;
    _title = title;
    _message = message;
    _onRetry = null;
    notifyListeners();
    await ensureVisible(context);
    unawaited(_dismissAfterDelay(token, visibleDuration));
  }

  Future<void> showFailure(
    BuildContext context, {
    String title = 'Verification failed',
    String message =
        'We could not verify this app installation. Please try again or use an officially distributed build.',
    PhoneVerificationRetryCallback? onRetry,
  }) async {
    if (_isDisposed) return;
    _transitionToken++;
    _state = PhoneVerificationUiState.failed;
    _title = title;
    _message = message;
    _onRetry = onRetry;
    notifyListeners();
    await ensureVisible(context);
  }

  Future<void> ensureVisible(BuildContext context) async {
    if (_isDisposed || _dialogMounted) return;
    _dialogMounted = true;
    unawaited(
      showGeneralDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierLabel: 'Phone verification status',
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        pageBuilder: (_, _, _) =>
            _PhoneVerificationStatusDialog(controller: this),
      ).whenComplete(() {
        _dialogMounted = false;
        _dialogContext = null;
        if (!_isDisposed && _state == PhoneVerificationUiState.idle) {
          notifyListeners();
        }
      }),
    );
  }

  Future<void> dismiss() async {
    if (_isDisposed) return;
    _transitionToken++;
    _state = PhoneVerificationUiState.idle;
    _onRetry = null;
    notifyListeners();
    _closeDialogIfPossible();
  }

  Future<void> retry() async {
    final retry = _onRetry;
    await dismiss();
    if (retry != null) {
      await retry();
    }
  }

  void disposeController() {
    if (_isDisposed) return;
    _transitionToken++;
    _state = PhoneVerificationUiState.idle;
    _onRetry = null;
    _closeDialogIfPossible();
    _dialogContext = null;
    _dialogMounted = false;
    _isDisposed = true;
    dispose();
  }

  Future<void> _dismissAfterDelay(int token, Duration delay) async {
    await Future<void>.delayed(delay);
    if (_isDisposed) return;
    if (_transitionToken != token ||
        _state != PhoneVerificationUiState.success) {
      return;
    }
    await dismiss();
  }

  void attachDialogContext(BuildContext context) {
    if (_isDisposed) return;
    _dialogContext = context;
  }

  void _closeDialogIfPossible() {
    final dialogContext = _dialogContext;
    if (dialogContext == null || !dialogContext.mounted) {
      return;
    }
    final navigator = Navigator.maybeOf(dialogContext, rootNavigator: true);
    if (navigator?.canPop() ?? false) {
      navigator!.pop();
    }
  }
}

class _PhoneVerificationStatusDialog extends StatelessWidget {
  const _PhoneVerificationStatusDialog({required this.controller});

  final PhoneVerificationDialogController controller;

  @override
  Widget build(BuildContext context) {
    controller.attachDialogContext(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.canDismissFromBackdrop
                  ? controller.dismiss
                  : null,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.34),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF22262C) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 32,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final indicator = switch (controller.state) {
                      PhoneVerificationUiState.verifying => const SizedBox(
                        width: 52,
                        height: 52,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Color(0xFF4C8F70),
                        ),
                      ),
                      PhoneVerificationUiState.success =>
                        const _VerificationIcon(
                          icon: Icons.check_rounded,
                          iconColor: Color(0xFF1D8B5C),
                          backgroundColor: Color(0x1A1D8B5C),
                        ),
                      PhoneVerificationUiState.failed =>
                        const _VerificationIcon(
                          icon: Icons.close_rounded,
                          iconColor: Color(0xFFD64545),
                          backgroundColor: Color(0x1AD64545),
                        ),
                      PhoneVerificationUiState.idle => const SizedBox.shrink(),
                    };

                    final textColor = isDark ? Colors.white : AppColors.text;
                    final subtitleColor = isDark
                        ? Colors.white.withValues(alpha: 0.78)
                        : const Color(0xFF69707B);

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: SizedBox(
                              key: ValueKey(controller.state),
                              width: 56,
                              height: 56,
                              child: Center(child: indicator),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            controller.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            controller.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                            ),
                          ),
                          if (controller.showRetryAction) ...[
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: controller.dismiss,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: textColor,
                                      side: BorderSide(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.2,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.1,
                                              ),
                                      ),
                                      minimumSize: const Size.fromHeight(48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text('Close'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: controller.retry,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primaryGrStart,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text('Try Again'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationIcon extends StatelessWidget {
  const _VerificationIcon({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Center(child: Icon(icon, color: iconColor, size: 32)),
    );
  }
}

import 'dart:ui' show ImageFilter;

import 'package:app/core/auth/biometric_auth_service.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:flutter/material.dart';

/// When Quick Sign-In is enabled, covers the [child] with a blurred scrim
/// until the user passes device biometrics. Re-locks when the app goes to
/// the background; unlock again on resume.
class HomeOwnerBiometricAppLock extends StatefulWidget {
  const HomeOwnerBiometricAppLock({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<HomeOwnerBiometricAppLock> createState() =>
      HomeOwnerBiometricAppLockState();
}

class HomeOwnerBiometricAppLockState extends State<HomeOwnerBiometricAppLock>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _authInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncLockFromStorage();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncLockFromStorage() {
    final s = LocalStorageService.instance;
    final need = s.isLoggedIn && s.quickSignInEnabled;
    if (!need) {
      if (_locked) {
        setState(() => _locked = false);
      }
      return;
    }
    setState(() => _locked = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tryUnlock();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = LocalStorageService.instance;
    if (!s.isLoggedIn || !s.quickSignInEnabled) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (mounted) {
        setState(() => _locked = true);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_locked && mounted) {
        _tryUnlock();
      }
    }
  }

  /// After user disables Quick Sign-In in Profile (no biometric gate anymore).
  void onQuickSignInDisabledFromSettings() {
    if (!mounted) return;
    setState(() {
      _locked = false;
      _authInProgress = false;
    });
  }

  Future<void> _tryUnlock() async {
    if (!mounted || !_locked || _authInProgress) return;
    if (!LocalStorageService.instance.isLoggedIn ||
        !LocalStorageService.instance.quickSignInEnabled) {
      if (mounted) setState(() => _locked = false);
      return;
    }
    setState(() => _authInProgress = true);
    final ok = await BiometricAuthService.instance.authenticate(
      reason: 'Unlock the app to continue',
    );
    if (!mounted) return;
    setState(() => _authInProgress = false);
    if (ok) {
      setState(() => _locked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_locked) _buildOverlay(context),
      ],
    );
  }

  Widget _buildOverlay(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: true,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 56,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Unlock to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Use Face ID, fingerprint, or your device security as configured on this phone.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (_authInProgress)
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    else
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4C8F70),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _tryUnlock,
                        child: const Text('Use biometrics to unlock'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

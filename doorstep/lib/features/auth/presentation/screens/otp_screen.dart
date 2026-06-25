import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_state.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  int _resendTimerSeconds = 45;
  Timer? _timer;
  bool _isVerifyEnabled = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    for (int i = 0; i < 6; i++) {
      _controllers[i].addListener(_onCodeInputChanged);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (int i = 0; i < 6; i++) {
      _controllers[i].removeListener(_onCodeInputChanged);
      _controllers[i].dispose();
      _focusNodes[i].dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _resendTimerSeconds = 45;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendTimerSeconds > 0) {
        setState(() {
          _resendTimerSeconds--;
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  void _onCodeInputChanged() {
    String code = _controllers.map((c) => c.text).join();
    setState(() {
      _isVerifyEnabled = code.length == 6;
    });
  }

  Future<void> _verifyOtp() async {
    if (!_isVerifyEnabled) return;
    FocusScope.of(context).unfocus();
    
    final code = _controllers.map((c) => c.text).join();
    final success = await ref.read(authProvider.notifier).verifyOtp(code);
    
    if (success && mounted) {
      // GoRouter redirect guard will handle page routing based on role
      final authState = ref.read(authProvider);
      if (authState is AuthAuthenticated) {
        if (authState.user.role == 'none') {
          context.go('/role-selection');
        } else if (authState.user.role == 'customer') {
          context.go('/customer/home');
        } else if (authState.user.role == 'provider') {
          context.go('/provider/dashboard');
        }
      }
    }
  }

  void _handleCodeInput(String value, int index) {
    if (value.isNotEmpty) {
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        _verifyOtp();
      }
    }
  }

  void _handleKeyPress(RawKeyEvent event, int index) {
    if (event is RawKeyDownEvent && event.logicalKey == LogicalKeyboardKey.backspace) {
      if (_controllers[index].text.isEmpty && index > 0) {
        _controllers[index - 1].clear();
        _focusNodes[index - 1].requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    String phoneNumber = 'your mobile';
    
    if (authState is AuthVerificationSent) {
      phoneNumber = authState.phoneNumber;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () {
            ref.read(authProvider.notifier).checkAuthStatus(); // triggers reset to unauthenticated
            context.go('/login');
          },
        ),
        title: Text(
          'DoorStep',
          style: AppTheme.headlineMdMobile.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.containerMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppTheme.spacingXl),
              // Content Header
              Text(
                'Verify your phone number',
                style: AppTheme.displayLg,
              ),
              const SizedBox(height: AppTheme.spacingXs),
              Text(
                'Enter the 6-digit code sent to $phoneNumber',
                style: AppTheme.bodyLg.copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: AppTheme.spacingXl * 1.5),

              // 6 OTP Box Inputs
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 48,
                    height: 56,
                    child: RawKeyboardListener(
                      focusNode: FocusNode(),
                      onKey: (event) => _handleKeyPress(event, index),
                      child: TextField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        style: AppTheme.titleSm,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                          contentPadding: EdgeInsets.zero,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            borderSide: const BorderSide(color: AppColors.primary, width: 2),
                          ),
                        ),
                        onChanged: (value) => _handleCodeInput(value, index),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppTheme.spacingXl),

              // Verify button
              ElevatedButton(
                onPressed: _isVerifyEnabled && authState is! AuthLoading ? _verifyOtp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryContainer,
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                child: authState is AuthLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimaryContainer,
                        ),
                      )
                    : Text(
                        'Verify',
                        style: AppTheme.headlineMdMobile.copyWith(
                          color: AppColors.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),

              if (authState is AuthError) ...[
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  authState.message,
                  style: const TextStyle(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: AppTheme.spacingLg),

              // Resend code timer details
              Center(
                child: _resendTimerSeconds > 0
                    ? Text(
                        'Resend Code in ${_resendTimerSeconds}s',
                        style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
                      )
                    : TextButton(
                        onPressed: () {
                          _startTimer();
                          if (authState is AuthVerificationSent) {
                            ref.read(authProvider.notifier).sendOtp(authState.phoneNumber);
                          }
                        },
                        child: Text(
                          'Resend OTP',
                          style: AppTheme.labelMd.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

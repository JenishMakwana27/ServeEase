import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _isButtonEnabled = false;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneChanged);
    _phoneController.dispose();
    super.dispose();
  }

  void _onPhoneChanged() {
    setState(() {
      _isButtonEnabled = _phoneController.text.length == 10;
    });
  }

  Future<void> _submitPhone() async {
    if (!_isButtonEnabled) return;
    FocusScope.of(context).unfocus();
    
    final success = await ref.read(authProvider.notifier).sendOtp(_phoneController.text);
    if (success && mounted) {
      context.go('/otp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.containerMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppTheme.spacingXl),
                    // Header Logo & Title
                    Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.home_repair_service,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: AppTheme.spacingXs),
                          Text(
                            'DoorStep',
                            style: AppTheme.headlineMd.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXl * 1.5),

                    // Header content
                    Text(
                      'Enter your mobile number',
                      style: AppTheme.displayLg,
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Text(
                      "We'll send you a verification code",
                      style: AppTheme.bodyLg.copyWith(color: AppColors.secondary),
                    ),
                    const SizedBox(height: AppTheme.spacingXl),

                    // Phone input field group
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMd,
                        vertical: AppTheme.spacingXs,
                      ),
                      child: Row(
                        children: [
                          // Country Code Picker (Mocked)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Mock India Flag
                              ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: Image.network(
                                  'https://lh3.googleusercontent.com/aida-public/AB6AXuDKIafWBIzmR2WWDij4mYbq9WhUp-0LsHFDlCYDMglEqe4aJERquNQf3NW5wxY8EKNs9ecfBTLZuJ8MpbzGSjLEjcTDA-lc3GP5Ou216B8Nxzu12IRoAAjZ7URYwCitPuC6dP46DcYWENRKfq3XoBe4YCEqJR_BXanocZNmVqrEdVUQ34HukX7feD1ri8UDSu8Iyy0aX4mvl1b9cukNdNI18yoqjOAH2r3T2zg9eEz8UJfQOTVigVzQKfLtNY4OaTZNOheXaHxm-lxv',
                                  width: 24,
                                  height: 16,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.flag, size: 16),
                                ),
                              ),
                              const SizedBox(width: AppTheme.spacingXs),
                              Text(
                                '+91',
                                style: AppTheme.titleSm.copyWith(color: AppColors.onSurface),
                              ),
                              const Icon(
                                Icons.expand_more,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                            ],
                          ),
                          // Divider
                          Container(
                            height: 24,
                            width: 1,
                            color: AppColors.outlineVariant,
                            margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
                          ),
                          // Text Field
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              style: AppTheme.titleSm,
                              decoration: InputDecoration(
                                hintText: 'Mobile Number',
                                counterText: '',
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                hintStyle: AppTheme.titleSm.copyWith(
                                  color: AppColors.onSurfaceVariant.withOpacity(0.4),
                                ),
                              ),
                              onSubmitted: (_) => _submitPhone(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLg),

                    // Send OTP CTA Button
                    ElevatedButton(
                      onPressed: _isButtonEnabled && authState is! AuthLoading ? _submitPhone : null,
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
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Send OTP',
                                  style: AppTheme.headlineMdMobile.copyWith(
                                    color: AppColors.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: AppTheme.spacingBase),
                                const Icon(Icons.arrow_forward),
                              ],
                            ),
                    ),

                    // Error message display
                    if (authState is AuthError) ...[
                      const SizedBox(height: AppTheme.spacingMd),
                      Text(
                        authState.message,
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ],

                    const SizedBox(height: AppTheme.spacingXl),

                    // Social login divider
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.outlineVariant)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
                          child: Text(
                            'OR',
                            style: AppTheme.labelMd.copyWith(color: AppColors.secondary),
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.outlineVariant)),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingLg),

                    // Social login grid buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.mail, color: AppColors.onSurface, size: 20),
                            label: const Text('Email'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.onSurface,
                              side: const BorderSide(color: AppColors.outlineVariant),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.account_circle, color: AppColors.onSurface, size: 20),
                            label: const Text('Guest'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.onSurface,
                              side: const BorderSide(color: AppColors.outlineVariant),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // Footer privacy policy legal details
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.spacingXl, top: AppTheme.spacingLg),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: AppTheme.labelSm.copyWith(color: AppColors.secondary, height: 1.4),
                          children: [
                            const TextSpan(text: 'By continuing, you agree to our '),
                            TextSpan(
                              text: 'Terms of Service',
                              style: AppTheme.labelSm.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurfaceVariant,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: AppTheme.labelSm.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurfaceVariant,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: '. Message and data rates may apply.'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_state.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  String? _selectedRole; // 'customer' or 'provider'
  String _selectedServiceType = 'Cleaning'; // Default for provider selection
  final List<String> _serviceTypes = ['Cleaning', 'Plumbing', 'Electrical'];

  Future<void> _submitRole() async {
    if (_selectedRole == null) return;
    
    final success = await ref.read(authProvider.notifier).selectRole(
      _selectedRole!,
      serviceType: _selectedRole == 'provider' ? _selectedServiceType : null,
    );

    if (success && mounted) {
      if (_selectedRole == 'customer') {
        context.go('/customer/home');
      } else {
        context.go('/provider/dashboard');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest, // white background
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () {
            ref.read(authProvider.notifier).logout();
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
        backgroundColor: AppColors.surface,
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
                'How would you like to use the app?',
                style: AppTheme.headlineMdMobile.copyWith(fontSize: 22),
              ),
              const SizedBox(height: AppTheme.spacingXs),
              Text(
                'You can always switch later from your profile',
                style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: AppTheme.spacingXl),

              // Bento Grid - Role Cards
              Row(
                children: [
                  // Customer Card
                  Expanded(
                    child: _buildRoleCard(
                      role: 'customer',
                      title: 'I need a Service',
                      description: 'Book trusted professionals at your doorstep',
                      icon: Icons.person,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  // Professional Card
                  Expanded(
                    child: _buildRoleCard(
                      role: 'provider',
                      title: "I'm a Professional",
                      description: 'Accept jobs and earn money',
                      icon: Icons.engineering,
                    ),
                  ),
                ],
              ),
              
              // Service Type selection dropdown for providers
              if (_selectedRole == 'provider') ...[
                const SizedBox(height: AppTheme.spacingLg),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd, vertical: AppTheme.spacingXs),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedServiceType,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
                      items: _serviceTypes.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value, style: AppTheme.bodyLg),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedServiceType = newValue;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppTheme.spacingLg),

              // Info Alert
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info, color: AppColors.secondary),
                    const SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Text(
                        'Switching between "Hiring" and "Providing" modes is instant via your account settings.',
                        style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Footer Action Button
              ElevatedButton(
                onPressed: _selectedRole != null && authState is! AuthLoading ? _submitRole : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedRole != null ? AppColors.primaryContainer : AppColors.surfaceVariant,
                  foregroundColor: _selectedRole != null ? AppColors.onPrimaryContainer : AppColors.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
                  elevation: _selectedRole != null ? 4 : 0,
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
                        'Continue',
                        style: AppTheme.headlineMdMobile.copyWith(
                          color: _selectedRole != null ? AppColors.onPrimaryContainer : AppColors.onSurfaceVariant.withOpacity(0.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Center(
                child: RichText(
                  text: TextSpan(
                    style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                    children: [
                      const TextSpan(text: 'By selecting a role you agree to our '),
                      TextSpan(
                        text: 'Terms of Service',
                        style: AppTheme.labelSm.copyWith(color: AppColors.primary, decoration: TextDecoration.underline),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingXl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      child: Container(
        height: 180,
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFFDEC) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.surfaceContainerHigh,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.1),
                    offset: const Offset(0, 4),
                    blurRadius: 12,
                  )
                ]
              : null,
        ),
        child: Stack(
          children: [
            // Check icon badge
            if (isSelected)
              const Positioned(
                top: 0,
                right: 0,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.primaryContainer,
                  child: Icon(
                    Icons.check,
                    size: 16,
                    color: AppColors.onPrimaryContainer,
                  ),
                ),
              ),
            // Card Content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Icon wrapper
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryContainer : AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  title,
                  style: AppTheme.titleSm.copyWith(color: AppColors.onSurface),
                ),
                const SizedBox(height: AppTheme.spacingXs),
                Text(
                  description,
                  style: AppTheme.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

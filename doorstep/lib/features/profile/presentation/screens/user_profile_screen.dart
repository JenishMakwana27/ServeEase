import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/customer_bottom_nav_bar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';

class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize text inputs from current auth state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(authProvider);
      if (state is AuthAuthenticated) {
        _nameController.text = state.user.name ?? '';
        _emailController.text = state.user.email ?? '';
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    final state = ref.read(authProvider);
    if (state is! AuthAuthenticated) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final dioClient = ref.read(dioClientProvider);
      final response = await dioClient.dio.put('/api/profile', data: {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
      });

      if (response.statusCode == 200 && mounted) {
        // Refresh auth status to reload profile state locally
        await ref.read(authProvider.notifier).checkAuthStatus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    } catch (e) {
      print('Update profile error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save profile changes.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleRole(String currentRole) async {
    final targetRole = currentRole == 'customer' ? 'provider' : 'customer';
    
    // Switch role triggers select-role API
    final success = await ref.read(authProvider.notifier).selectRole(
          targetRole,
          serviceType: targetRole == 'provider' ? 'Cleaning' : null,
        );

    if (success && mounted) {
      if (targetRole == 'customer') {
        context.go('/customer/home');
      } else {
        context.go('/provider/dashboard');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () {
            if (user.role == 'customer') {
              context.go('/customer/home');
            } else {
              context.go('/provider/dashboard');
            }
          },
        ),
        title: Text(
          'Profile',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.containerMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User Avatar & Title Profile Section
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primaryContainer, width: 3),
                      ),
                      child: const ClipOval(
                        child: Icon(Icons.person, size: 56, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingMd),
                    Text(
                      user.name ?? 'Alex',
                      style: AppTheme.headlineMdMobile.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.phone,
                      style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingXl),

              // Switch Role Mode Card
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: ListTile(
                  leading: const Icon(Icons.swap_horiz, color: AppColors.primary),
                  title: Text(
                    user.role == 'customer'
                        ? 'Switch to Professional Mode'
                        : 'Switch to Hiring Mode',
                    style: AppTheme.labelMd.copyWith(fontSize: 14),
                  ),
                  subtitle: Text(
                    user.role == 'customer'
                        ? 'Start providing services and earn money'
                        : 'Book services at your doorstep',
                    style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.secondary),
                  onTap: () => _toggleRole(user.role),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLg),

              // Profile Details Form Section
              Text(
                'Personal Information',
                style: AppTheme.titleSm,
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      style: AppTheme.bodyLg,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        fillColor: AppColors.background,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingMd),
                    TextField(
                      controller: _emailController,
                      style: AppTheme.bodyLg,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        fillColor: AppColors.background,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLg),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _updateProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        minimumSize: const Size(double.infinity, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimaryContainer),
                            )
                          : const Text('Save Changes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingXl),

              // Logout Button
              OutlinedButton.icon(
                onPressed: () {
                  ref.read(authProvider.notifier).logout();
                  context.go('/login');
                },
                icon: const Icon(Icons.logout, color: AppColors.error),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingXl * 2),
            ],
          ),
        ),
      ),
      bottomNavigationBar: user.role == 'customer'
          ? const CustomerBottomNavBar(currentIndex: 3)
          : null, // Only show for customers; providers have appbar redirects
    );
  }
}

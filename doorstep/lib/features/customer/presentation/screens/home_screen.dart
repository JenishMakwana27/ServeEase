import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/customer_bottom_nav_bar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../providers/bookings_provider.dart';
import '../../data/models/booking_model.dart';

class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final bookings = ref.watch(customerBookingsProvider);
    
    String userName = 'Alex';
    if (authState is AuthAuthenticated) {
      userName = authState.user.name ?? 'User';
    }

    // Check if there is an active booking (status is not completed or cancelled)
    final activeBooking = bookings.firstWhere(
      (b) => b.status != 'completed' && b.status != 'cancelled',
      orElse: () => BookingModel.empty(),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.containerMargin,
                vertical: AppTheme.spacingMd,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppTheme.spacingSm),
                      Text(
                        'DoorStep',
                        style: AppTheme.headlineMd.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primaryContainer, width: 2),
                      ),
                      child: ClipOval(
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuD9cTA0vF5lXnkUNZzQ5zeS3FpU1McHkUCCC7K7cSA86x80Li3e_BQLFfZ4NwffhesjAlYdw5zjFGu2Z5X-wt-7IhH65uHSa2lGUxpREINd3f8-Oqysx87endOlEZ_PtRsPWb28FcWn2P47Qd-cc6cE_tLJSGeS7PulqoBCgRf5WuCgutbK6yhSub7IK1z-gkDY4wdBJ9enaYo2ob4boNqjZI1M50W7Ezealj3j5o5Hn0UDDJAKhabokE252k7uSZuy50l1jcgfNAI7',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.person, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Body
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(customerBookingsProvider.notifier).fetchCustomerBookings(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.containerMargin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppTheme.spacingLg),
                      // Welcome text
                      Text(
                        'Welcome back, $userName',
                        style: AppTheme.headlineMdMobile.copyWith(fontSize: 22),
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      const Text(
                        'What can we help you with today?',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingXl),

                      // Bento Grid - Services
                      _buildBentoGrid(context, activeBooking),

                      const SizedBox(height: AppTheme.spacingXl),

                      // Featured Providers
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Top Rated Near You',
                            style: AppTheme.titleSm,
                          ),
                          TextButton(
                            onPressed: () {},
                            child: const Text(
                              'View All',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingSm),
                      _buildFeaturedProviders(),
                      const SizedBox(height: AppTheme.spacingXl * 2),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildBentoGrid(BuildContext context, BookingModel activeBooking) {
    return Column(
      children: [
        Row(
          children: [
            // Deep Cleaning (Featured Card)
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: () => context.go('/customer/services/detail/1'),
                child: Container(
                  height: 192,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  padding: const EdgeInsets.all(AppTheme.spacingLg),
                  child: Stack(
                    children: [
                      // Large background icon
                      Positioned(
                        top: -20,
                        right: -20,
                        child: Opacity(
                          opacity: 0.15,
                          child: Transform.rotate(
                            angle: -10 * (3.14159 / 180),
                            child: const Icon(
                              Icons.cleaning_services,
                              size: 140,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Deep Cleaning',
                            style: AppTheme.titleSm.copyWith(
                              color: AppColors.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingXs),
                          Text(
                            'Professional home sanitization',
                            style: AppTheme.labelMd.copyWith(
                              color: AppColors.onPrimaryContainer.withOpacity(0.8),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingSm),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd, vertical: AppTheme.spacingXs),
                            decoration: BoxDecoration(
                              color: AppColors.onPrimaryContainer,
                              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                            ),
                            child: const Text(
                              'Book Now',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            // Plumbing & Electrical Column
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  // Plumbing
                  GestureDetector(
                    onTap: () => context.go('/customer/services/2?name=Plumbing'),
                    child: Container(
                      height: 88,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.plumbing,
                            color: AppColors.primary,
                            size: 32,
                          ),
                          SizedBox(height: AppTheme.spacingXs),
                          Text(
                            'Plumbing',
                            style: TextStyle(
                              color: AppColors.onSecondaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Electrical
                  GestureDetector(
                    onTap: () => context.go('/customer/services/3?name=Electrical'),
                    child: Container(
                      height: 88,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bolt,
                            color: AppColors.tertiary,
                            size: 32,
                          ),
                          SizedBox(height: AppTheme.spacingXs),
                          Text(
                            'Electrical',
                            style: TextStyle(
                              color: AppColors.onTertiaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        
        // Active Booking Banner Tracker
        GestureDetector(
          onTap: () {
            if (activeBooking.id.isNotEmpty) {
              context.go('/customer/track/${activeBooking.id}');
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No active service bookings to track.')),
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeBooking.id.isNotEmpty
                            ? 'Track your recent service'
                            : 'No active service requests',
                        style: AppTheme.titleSm.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      Text(
                        activeBooking.id.isNotEmpty
                            ? '${activeBooking.serviceName ?? "Partner"} status: ${activeBooking.status.replaceAll("_", " ")}'
                            : 'Need help? Book a service now.',
                        style: AppTheme.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedProviders() {
    final List<Map<String, dynamic>> providers = [
      {
        'name': 'Elite Cleaners Co.',
        'rate': '\$25/hr',
        'dist': '1.2 miles away',
        'rating': '4.9',
        'img': 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c'
      },
      {
        'name': 'Zap Electric Experts',
        'rate': '\$40/hr',
        'dist': '2.5 miles away',
        'rating': '4.8',
        'img': 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7'
      }
    ];

    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: providers.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppTheme.gutter),
        itemBuilder: (context, index) {
          final prov = providers[index];
          return Container(
            width: 280,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  offset: Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Image.network(
                        prov['img'],
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceContainer),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(AppTheme.radiusSm + 4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star, size: 14, color: AppColors.primaryContainer),
                              const SizedBox(width: 2),
                              Text(
                                prov['rating'],
                                style: AppTheme.labelSm.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prov['name'],
                        style: AppTheme.labelMd.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${prov['rate']} • ${prov['dist']}',
                        style: AppTheme.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

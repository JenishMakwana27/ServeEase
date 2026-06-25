import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/customer_bottom_nav_bar.dart';
import '../providers/bookings_provider.dart';
import '../../data/models/booking_model.dart';

class BookingHistoryScreen extends ConsumerWidget {
  const BookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(customerBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Bookings',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(customerBookingsProvider.notifier).fetchCustomerBookings(),
          child: bookings.isEmpty
              ? _buildEmptyState(context)
              : ListView.separated(
                  padding: const EdgeInsets.all(AppTheme.containerMargin),
                  itemCount: bookings.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppTheme.gutter),
                  itemBuilder: (context, index) {
                    final booking = bookings[index];
                    return _buildBookingCard(context, ref, booking);
                  },
                ),
        ),
      ),
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.receipt_long, size: 64, color: AppColors.secondaryContainer),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            'No Bookings Yet',
            style: AppTheme.titleSm.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: AppTheme.spacingXs),
          Text(
            'Book a service to get started!',
            style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: AppTheme.spacingLg),
          ElevatedButton(
            onPressed: () => context.go('/customer/home'),
            child: const Text('Book a Service'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BuildContext context, WidgetRef ref, BookingModel booking) {
    final formattedDate = DateFormat('EEE, MMM dd • hh:mm a').format(booking.scheduledTime);
    
    // Status color configurations
    Color badgeBgColor = AppColors.surfaceContainerLow;
    Color badgeTextColor = AppColors.secondary;
    
    switch (booking.status) {
      case 'pending':
        badgeBgColor = const Color(0xFFFFF9E6);
        badgeTextColor = const Color(0xFFB38600);
        break;
      case 'assigned':
      case 'on_the_way':
      case 'started':
        badgeBgColor = const Color(0xFFEBF8FF);
        badgeTextColor = const Color(0xFF2B6CB0);
        break;
      case 'completed':
        badgeBgColor = const Color(0xFFEBF8EE);
        badgeTextColor = AppColors.tertiary;
        break;
      case 'cancelled':
        badgeBgColor = const Color(0xFFFFF5F5);
        badgeTextColor = AppColors.error;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Time & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formattedDate,
                style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs - 2),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  booking.status.replaceAll('_', ' ').toUpperCase(),
                  style: AppTheme.labelSm.copyWith(
                    color: badgeTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSm),

          // Service Name
          Text(
            booking.serviceName ?? 'DoorStep Service Request',
            style: AppTheme.titleSm.copyWith(fontSize: 16),
          ),
          const SizedBox(height: AppTheme.spacingXs),

          // Provider name if assigned
          if (booking.providerName != null) ...[
            Text(
              'Provider: ${booking.providerName}',
              style: AppTheme.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: AppTheme.spacingSm),
          ],

          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: AppTheme.spacingSm),

          // Footer Row: Price & Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '\$${booking.totalAmount.toStringAsFixed(0)}',
                style: AppTheme.titleSm.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  // Track Provider Button
                  if (['assigned', 'on_the_way', 'started'].contains(booking.status))
                    ElevatedButton(
                      onPressed: () {
                        context.go('/customer/track/${booking.id}');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryContainer,
                        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm + 4),
                        ),
                      ),
                      child: Text(
                        'Track Partner',
                        style: AppTheme.labelSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.onPrimaryContainer),
                      ),
                    ),

                  // Leave Review Button
                  if (booking.status == 'completed')
                    OutlinedButton(
                      onPressed: () => _showReviewDialog(context, ref, booking.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primaryContainer),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm + 4),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm),
                      ),
                      child: Text(
                        'Review Service',
                        style: AppTheme.labelSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReviewDialog(BuildContext context, WidgetRef ref, String bookingId) {
    int selectedRating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
              title: const Text('Rate your Service'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('How was your overall experience with the service partner?'),
                  const SizedBox(height: AppTheme.spacingLg),
                  // 5 Star Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starVal = index + 1;
                      return IconButton(
                        icon: Icon(
                          Icons.star,
                          size: 32,
                          color: starVal <= selectedRating ? AppColors.primaryContainer : AppColors.surfaceContainerHigh,
                        ),
                        onPressed: () {
                          setState(() {
                            selectedRating = starVal;
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: AppTheme.spacingLg),
                  TextField(
                    controller: commentController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Leave an optional review comment...',
                      filled: true,
                      fillColor: AppColors.background,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.secondary)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final success = await ref.read(customerBookingsProvider.notifier).submitReview(
                          bookingId: bookingId,
                          rating: selectedRating,
                          comment: commentController.text.trim(),
                        );
                    if (success && context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Review submitted! Thank you.')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryContainer),
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

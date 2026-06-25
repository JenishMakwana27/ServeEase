import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../providers/provider_bookings_provider.dart';
import '../../../customer/data/models/booking_model.dart';

class ProviderDashboardScreen extends ConsumerStatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  ConsumerState<ProviderDashboardScreen> createState() => _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends ConsumerState<ProviderDashboardScreen> {
  bool _isAvailable = true;
  Timer? _locationTimer;
  final Map<String, double> _simFractions = {}; // keep track of movement fractions per booking

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  // Periodic coordinates simulator if a booking is active (on the way / started)
  void _startLocationTrackingSimulation(String bookingId) {
    _locationTimer?.cancel();
    _simFractions[bookingId] = 0.0;
    
      _locationTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        final bookings = ref.read(providerBookingsProvider);
        final booking = bookings.firstWhere((b) => b.id == bookingId, orElse: () => BookingModel.empty());

      if (booking.id.isEmpty || !['on_the_way', 'started'].contains(booking.status)) {
        timer.cancel();
        return;
      }

      double fraction = _simFractions[bookingId] ?? 0.0;
      if (fraction < 1.0) {
        fraction += 0.10; // move 10% closer
        _simFractions[bookingId] = fraction;
      }

      // Customer coordinates default (Bangalore center: 12.971598, 77.594562)
      // Provider coordinates start (Bangalore offset: 12.965598, 77.589562)
      double lat = 12.965598 + (12.971598 - 12.965598) * fraction;
      double lng = 77.589562 + (77.594562 - 77.589562) * fraction;

      ref.read(providerBookingsProvider.notifier).uploadLocation(bookingId, lat, lng);
    });
  }

  Future<void> _updateStatus(BookingModel booking, String nextStatus) async {
    final success = await ref.read(providerBookingsProvider.notifier).updateBookingStatus(
      booking.id,
      nextStatus,
    );

    if (success) {
      if (nextStatus == 'on_the_way') {
        _startLocationTrackingSimulation(booking.id);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Job status updated to: ${nextStatus.replaceAll("_", " ")}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final bookings = ref.watch(providerBookingsProvider);
    final requests = ref.watch(pendingRequestsProvider);

    String serviceType = 'Cleaning';
    if (authState is AuthAuthenticated) {
      // Find service type
      // Custom read from mock or backend if available
    }

    final activeJobs = bookings.where((b) => b.status != 'completed' && b.status != 'cancelled').toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar Custom Header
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
                      const Icon(Icons.engineering, color: AppColors.primary),
                      const SizedBox(width: AppTheme.spacingSm),
                      Text(
                        'DoorStep Partner',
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
                      child: const ClipOval(
                        child: Icon(Icons.person, color: AppColors.primary, size: 28),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable contents
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.read(providerBookingsProvider.notifier).fetchProviderBookings();
                  ref.read(pendingRequestsProvider.notifier).fetchPendingRequests();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.containerMargin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppTheme.spacingLg),

                      // Earnings box
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingLg),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Earnings Today',
                              style: AppTheme.labelSm.copyWith(
                                color: AppColors.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingXs),
                            Text(
                              '\$250.00',
                              style: AppTheme.displayLg.copyWith(
                                color: AppColors.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingSm),
                            Text(
                              '5 job bookings completed successfully',
                              style: AppTheme.bodyMd.copyWith(
                                color: AppColors.onPrimaryContainer.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingLg),

                      // Toggle Availability row
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd, vertical: AppTheme.spacingSm),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Available for Jobs',
                                    style: AppTheme.labelMd.copyWith(fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isAvailable ? 'Receiving active requests' : 'Offline',
                                    style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                                  ),
                                ],
                              ),
                              Switch(
                                value: _isAvailable,
                                activeColor: AppColors.primary,
                                onChanged: (value) {
                                  setState(() {
                                    _isAvailable = value;
                                  });
                                  // Update backend provider settings if needed
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingLg),

                      // Incoming Request Banner (if requests are pending and provider is available)
                      if (_isAvailable && requests.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () => context.go('/provider/requests'),
                          child: Container(
                            padding: const EdgeInsets.all(AppTheme.spacingMd),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFDEC),
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              border: Border.all(color: AppColors.primaryContainer, width: 2),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.notifications_active, color: AppColors.primary),
                                const SizedBox(width: AppTheme.spacingMd),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'New Job Requests Available!',
                                        style: AppTheme.titleSm.copyWith(fontSize: 15, color: AppColors.primary),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${requests.length} job requests match your service type.',
                                        style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.primary),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingLg),
                      ],

                      // Active Bookings section
                      Text(
                        'Active Jobs',
                        style: AppTheme.titleSm,
                      ),
                      const SizedBox(height: AppTheme.spacingSm),
                      if (activeJobs.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          alignment: Alignment.center,
                          child: Text(
                            'No active job bookings at this time.',
                            style: AppTheme.bodyMd.copyWith(color: AppColors.secondary),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: activeJobs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: AppTheme.spacingSm),
                          itemBuilder: (context, index) {
                            final job = activeJobs[index];
                            return _buildJobCard(job);
                          },
                        ),

                      const SizedBox(height: AppTheme.spacingXl),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobCard(BookingModel job) {
    final formattedDate = DateFormat('EEE, MMM dd • hh:mm a').format(job.scheduledTime);
    
    String actionLabel = '';
    String nextStatus = '';
    
    if (job.status == 'assigned') {
      actionLabel = 'Mark On the Way';
      nextStatus = 'on_the_way';
    } else if (job.status == 'on_the_way') {
      actionLabel = 'Start Service';
      nextStatus = 'started';
    } else if (job.status == 'started') {
      actionLabel = 'Complete Service';
      nextStatus = 'completed';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.surfaceContainerHigh),
      ),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formattedDate,
                style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: const BoxDecoration(
                  color: Color(0xFFEBF8FF),
                  borderRadius: BorderRadius.all(Radius.circular(AppTheme.radiusFull)),
                ),
                child: Text(
                  job.status.toUpperCase(),
                  style: const TextStyle(fontSize: 9, color: Color(0xFF2B6CB0), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Text(
            job.serviceName ?? 'DoorStep Service Request',
            style: AppTheme.titleSm.copyWith(fontSize: 16),
          ),
          const SizedBox(height: AppTheme.spacingXs),
          Text(
            'Client: ${job.customerName ?? "Customer"}',
            style: AppTheme.bodyMd.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 2),
          Text(
            'Address: ${job.address}',
            style: AppTheme.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: AppTheme.spacingSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payout: \$${job.totalAmount.toStringAsFixed(0)}',
                style: AppTheme.titleSm.copyWith(color: AppColors.primary),
              ),
              if (actionLabel.isNotEmpty)
                ElevatedButton(
                  onPressed: () => _updateStatus(job, nextStatus),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryContainer,
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
                  ),
                  child: Text(
                    actionLabel,
                    style: AppTheme.labelSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.onPrimaryContainer),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

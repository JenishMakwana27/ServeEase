import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../providers/provider_bookings_provider.dart';
import '../../../customer/data/models/booking_model.dart';

class AcceptRejectScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const AcceptRejectScreen({
    super.key,
    required this.bookingId,
  });

  @override
  ConsumerState<AcceptRejectScreen> createState() => _AcceptRejectScreenState();
}

class _AcceptRejectScreenState extends ConsumerState<AcceptRejectScreen> {
  bool _isActionInProgress = false;

  Future<void> _acceptRequest() async {
    setState(() {
      _isActionInProgress = true;
    });

    final success = await ref.read(pendingRequestsProvider.notifier).acceptBooking(widget.bookingId);
    
    setState(() {
      _isActionInProgress = false;
    });

    if (success && mounted) {
      // Refresh active bookings for provider dashboard
      ref.read(providerBookingsProvider.notifier).fetchProviderBookings();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job request accepted successfully!')),
      );
      context.go('/provider/dashboard');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to accept request. It may have been assigned to someone else.')),
      );
    }
  }

  Future<void> _rejectRequest() async {
    setState(() {
      _isActionInProgress = true;
    });

    // Simulated/Real HTTP call to reject endpoint
    final dioClient = ref.read(dioClientProvider);
    try {
      await dioClient.dio.post('/api/provider/bookings/${widget.bookingId}/reject');
    } catch (_) {}

    setState(() {
      _isActionInProgress = false;
    });

    if (mounted) {
      // Remove from list locally
      ref.read(pendingRequestsProvider.notifier).fetchPendingRequests();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job request declined.')),
      );
      context.go('/provider/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(pendingRequestsProvider);
    
    // Find the request details in the provider list
    final request = requests.firstWhere(
      (b) => b.id == widget.bookingId,
      orElse: () => BookingModel.empty(),
    );

    if (request.id.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job Details')),
        body: const Center(child: Text('Request details not found or loading...')),
      );
    }

    final formattedDate = DateFormat('EEEE, MMM dd • hh:mm a').format(request.scheduledTime);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.go('/provider/dashboard'),
        ),
        title: Text(
          'Job Details',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Details Scroll Container
            SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: AppTheme.containerMargin,
                right: AppTheme.containerMargin,
                top: AppTheme.spacingLg,
                bottom: 120, // space for action buttons
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Banner Category Tag
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        ),
                        child: const Text(
                          'INCOMING REQUEST',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingSm),

                  // Job Name
                  Text(
                    request.serviceName ?? 'DoorStep Service Request',
                    style: AppTheme.displayLg.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: AppTheme.spacingLg),

                  // Payout and schedule info box
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppColors.surfaceContainerHigh),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Est. Payout',
                                style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '\$${request.totalAmount.toStringAsFixed(2)}',
                                style: AppTheme.headlineMd.copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: AppColors.outlineVariant,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: AppTheme.spacingMd),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Duration',
                                  style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '2.5 hours',
                                  style: AppTheme.titleSm,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingLg),

                  // Scheduled Time
                  Text(
                    'Scheduled Date & Time',
                    style: AppTheme.titleSm,
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  Text(
                    formattedDate,
                    style: AppTheme.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppTheme.spacingXl),

                  // Address Details
                  Text(
                    'Client Address',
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on, color: AppColors.primary),
                        const SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: Text(
                            request.address,
                            style: AppTheme.bodyLg,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingXl),

                  // Client details
                  Text(
                    'Client Details',
                    style: AppTheme.titleSm,
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.secondaryContainer,
                      child: Icon(Icons.person, color: AppColors.secondary),
                    ),
                    title: Text(
                      request.customerName ?? 'Customer',
                      style: AppTheme.labelMd.copyWith(fontSize: 14),
                    ),
                    subtitle: const Text('Verified DoorStep Member'),
                  ),
                ],
              ),
            ),

            // Sticky Bottom Accept/Reject actions bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  left: AppTheme.containerMargin,
                  right: AppTheme.containerMargin,
                  top: AppTheme.spacingMd,
                  bottom: MediaQuery.of(context).padding.bottom + AppTheme.spacingMd,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      offset: Offset(0, -4),
                      blurRadius: 16,
                    ),
                  ],
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
                ),
                child: Row(
                  children: [
                    // Reject
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: _isActionInProgress ? null : _rejectRequest,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.secondary,
                          side: const BorderSide(color: AppColors.outlineVariant),
                          padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                        ),
                        child: const Text('Decline', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMd),
                    // Accept
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isActionInProgress ? null : _acceptRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryContainer,
                          padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          elevation: 4,
                        ),
                        child: _isActionInProgress
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimaryContainer,
                                ),
                              )
                            : Text(
                                'Accept Job',
                                style: AppTheme.headlineMdMobile.copyWith(
                                  color: AppColors.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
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

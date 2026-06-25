import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/provider_bookings_provider.dart';

class BookingRequestsScreen extends ConsumerWidget {
  const BookingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(pendingRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.go('/provider/dashboard'),
        ),
        title: Text(
          'Booking Requests',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(pendingRequestsProvider.notifier).fetchPendingRequests(),
          child: requests.isEmpty
              ? _buildEmptyRequestsState()
              : ListView.separated(
                  padding: const EdgeInsets.all(AppTheme.containerMargin),
                  itemCount: requests.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppTheme.gutter),
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    return _buildRequestCard(context, request);
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyRequestsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.notifications_paused, size: 64, color: AppColors.secondaryContainer),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            'No Requests Right Now',
            style: AppTheme.titleSm.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: AppTheme.spacingXs),
          const Text('Check back later for new customer job invites.'),
        ],
      ),
    );
  }

  Widget _buildRequestCard(BuildContext context, dynamic request) {
    final formattedDate = DateFormat('EEE, MMM dd • hh:mm a').format(request.scheduledTime);

    return GestureDetector(
      onTap: () => context.go('/provider/accept-reject/${request.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppColors.surfaceContainerHigh),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, 2),
              blurRadius: 6,
            )
          ],
        ),
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left content: request details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.serviceName ?? 'DoorStep Service Request',
                    style: AppTheme.titleSm.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Text(
                    'Client: ${request.customerName ?? "Customer"}',
                    style: AppTheme.bodyMd.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Address: ${request.address}',
                    style: AppTheme.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  Row(
                    children: [
                      Text(
                        '\$${request.totalAmount.toStringAsFixed(0)}',
                        style: AppTheme.titleSm.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSm),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppColors.secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSm),
                      Text(
                        formattedDate,
                        style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            // Right content: small arrow
            const Center(
              child: Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.secondary),
            ),
          ],
        ),
      ),
    );
  }
}

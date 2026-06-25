import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/services_provider.dart';

class ServiceDetailScreen extends ConsumerWidget {
  final String serviceId;

  const ServiceDetailScreen({
    super.key,
    required this.serviceId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(serviceDetailProvider(serviceId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detailAsync.when(
        data: (service) {
          if (service == null) {
            return const Scaffold(
              body: Center(child: Text('Service not found')),
            );
          }

          return Stack(
            children: [
              // Main Scrollable Content
              CustomScrollView(
                slivers: [
                  // Hero Image Area
                  SliverToBoxAdapter(
                    child: Stack(
                      children: [
                        Image.network(
                          service.imageUrl ?? 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c',
                          width: double.infinity,
                          height: 280,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(height: 280, color: AppColors.surfaceContainer),
                        ),
                        // Top gradient overlay
                        Container(
                          height: 280,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.black54, Colors.transparent, Colors.black12],
                            ),
                          ),
                        ),
                        // Rating Badge (Top Right)
                        Positioned(
                          top: 50,
                          right: AppTheme.containerMargin,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star, size: 16, color: AppColors.primaryContainer),
                                const SizedBox(width: 4),
                                Text(
                                  '4.9',
                                  style: AppTheme.labelMd.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Back Button (Top Left)
                        Positioned(
                          top: 40,
                          left: AppTheme.containerMargin - 8,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 20,
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back, color: AppColors.onSurface, size: 20),
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go('/customer/home');
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Service Information Body
                  SliverPadding(
                    padding: const EdgeInsets.only(
                      left: AppTheme.containerMargin,
                      right: AppTheme.containerMargin,
                      top: AppTheme.spacingLg,
                      bottom: 120, // leave space for bottom sticky checkout
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Category pill
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                              ),
                              child: Text(
                                service.categoryId == 1
                                    ? 'CLEANING'
                                    : service.categoryId == 2
                                        ? 'PLUMBING'
                                        : 'ELECTRICAL',
                                style: AppTheme.labelSm.copyWith(
                                  color: AppColors.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingSm),

                        // Title
                        Text(
                          service.name,
                          style: AppTheme.displayLg.copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: AppTheme.spacingSm),

                        // Pricing & Duration Sub-row
                        Row(
                          children: [
                            Text(
                              '\$${service.basePrice.toStringAsFixed(0)}',
                              style: AppTheme.headlineMd.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacingMd),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacingMd),
                            Text(
                              service.duration,
                              style: AppTheme.bodyLg.copyWith(color: AppColors.secondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingLg),
                        const Divider(color: AppColors.outlineVariant),
                        const SizedBox(height: AppTheme.spacingLg),

                        // Description
                        Text(
                          'Description',
                          style: AppTheme.titleSm,
                        ),
                        const SizedBox(height: AppTheme.spacingSm),
                        Text(
                          service.description,
                          style: AppTheme.bodyLg.copyWith(
                            color: AppColors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingXl),

                        // Included Checklist block
                        Text(
                          'What\'s included',
                          style: AppTheme.titleSm,
                        ),
                        const SizedBox(height: AppTheme.spacingMd),
                        _buildCheckItem('Eco-friendly cleaning materials used'),
                        _buildCheckItem('Top-rated background-verified partners'),
                        _buildCheckItem('Post-service sanitization guarantee'),
                        _buildCheckItem('All taxes and tools included'),
                      ]),
                    ),
                  ),
                ],
              ),

              // Sticky Bottom checkout container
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total Price',
                            style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                          ),
                          Text(
                            '\$${service.basePrice.toStringAsFixed(0)}',
                            style: AppTheme.headlineMd.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () {
                          context.go('/customer/schedule/${service.id}');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryContainer,
                          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingXl * 1.5, vertical: AppTheme.spacingMd),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          elevation: 4,
                        ),
                        child: Text(
                          'Book Now',
                          style: AppTheme.headlineMdMobile.copyWith(
                            color: AppColors.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        error: (error, _) => Scaffold(
          body: Center(
            child: Text('Failed to load service detail: $error'),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle,
            color: AppColors.tertiary,
            size: 20,
          ),
          const SizedBox(width: AppTheme.spacingMd),
          Expanded(
            child: Text(
              text,
              style: AppTheme.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/services_provider.dart';

class ServiceListingScreen extends ConsumerWidget {
  final String categoryId;
  final String categoryName;

  const ServiceListingScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesListProvider(categoryId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.go('/customer/home'),
        ),
        title: Text(
          categoryName,
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.containerMargin,
                vertical: AppTheme.spacingMd,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
                child: const Row(
                  children: [
                    Icon(Icons.search, color: AppColors.secondary),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search for services',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Services List
            Expanded(
              child: servicesAsync.when(
                data: (services) {
                  if (services.isEmpty) {
                    return const Center(
                      child: Text('No services found in this category.'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.containerMargin,
                      vertical: AppTheme.spacingSm,
                    ),
                    itemCount: services.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppTheme.gutter),
                    itemBuilder: (context, index) {
                      final service = services[index];
                      return _buildServiceCard(context, service);
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, _) => Center(
                  child: Text('Failed to load services: $error'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(BuildContext context, ServiceModel service) {
    return GestureDetector(
      onTap: () => context.go('/customer/services/detail/${service.id}'),
      child: Container(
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left content: Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.name,
                    style: AppTheme.titleSm.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Text(
                    service.description,
                    style: AppTheme.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant.withOpacity(0.8),
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  Row(
                    children: [
                      Text(
                        '\$${service.basePrice.toStringAsFixed(0)}',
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
                          shape: BoxShape.circle,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSm),
                      Text(
                        service.duration,
                        style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),

            // Right content: Image + Add Pill Button
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: Image.network(
                    service.imageUrl ?? 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 80,
                      height: 80,
                      color: AppColors.surfaceContainer,
                      child: const Icon(Icons.home_repair_service, color: AppColors.secondary),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -10,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                      border: Border.all(color: AppColors.primaryContainer, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd, vertical: 4),
                    child: Text(
                      'BOOK',
                      style: AppTheme.labelMd.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

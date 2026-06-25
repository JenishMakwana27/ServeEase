import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ServiceModel {
  final int id;
  final int categoryId;
  final String name;
  final String description;
  final double basePrice;
  final String duration;
  final String? imageUrl;

  const ServiceModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.basePrice,
    required this.duration,
    this.imageUrl,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] as int,
      categoryId: json['category_id'] as int,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      basePrice: double.parse(json['base_price'].toString()),
      duration: json['duration'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
    );
  }
}

final servicesListProvider = FutureProvider.family<List<ServiceModel>, String>((ref, categoryId) async {
  final client = ref.watch(dioClientProvider);
  final response = await client.dio.get('/api/services/category/$categoryId');
  if (response.statusCode == 200) {
    final List<dynamic> list = response.data;
    return list.map((json) => ServiceModel.fromJson(json)).toList();
  }
  return [];
});

final serviceDetailProvider = FutureProvider.family<ServiceModel?, String>((ref, serviceId) async {
  final client = ref.watch(dioClientProvider);
  try {
    final response = await client.dio.get('/api/services/$serviceId');
    if (response.statusCode == 200) {
      return ServiceModel.fromJson(response.data);
    }
  } catch (e) {
    print('Failed to load service detail: $e');
  }
  return null;
});

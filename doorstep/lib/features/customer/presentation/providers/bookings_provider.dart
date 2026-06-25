import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/booking_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final customerBookingsProvider = StateNotifierProvider<CustomerBookingsNotifier, List<BookingModel>>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return CustomerBookingsNotifier(dioClient);
});

class CustomerBookingsNotifier extends StateNotifier<List<BookingModel>> {
  final DioClient _client;

  CustomerBookingsNotifier(this._client) : super([]) {
    fetchCustomerBookings();
  }

  Future<void> fetchCustomerBookings() async {
    try {
      final response = await _client.dio.get('/api/bookings/customer');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        state = data.map((json) => BookingModel.fromJson(json)).toList();
      }
    } catch (e) {
      print('Fetch customer bookings failed: $e');
    }
  }

  Future<BookingModel?> createBooking({
    required int serviceId,
    required DateTime scheduledTime,
    required String address,
  }) async {
    try {
      final response = await _client.dio.post('/api/bookings', data: {
        'serviceId': serviceId,
        'scheduledTime': scheduledTime.toIso8601String(),
        'address': address,
      });

      if (response.statusCode == 201) {
        final newBooking = BookingModel.fromJson(response.data);
        state = [newBooking, ...state];
        return newBooking;
      }
    } catch (e) {
      print('Create booking failed: $e');
    }
    return null;
  }

  Future<bool> submitReview({
    required String bookingId,
    required int rating,
    required String comment,
  }) async {
    try {
      final response = await _client.dio.post('/api/bookings/$bookingId/review', data: {
        'rating': rating,
        'comment': comment,
      });

      if (response.statusCode == 201) {
        fetchCustomerBookings(); // refresh list
        return true;
      }
    } catch (e) {
      print('Submit review failed: $e');
    }
    return false;
  }
}

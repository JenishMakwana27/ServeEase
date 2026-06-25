import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../features/customer/data/models/booking_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final providerBookingsProvider = StateNotifierProvider<ProviderBookingsNotifier, List<BookingModel>>((ref) {
  final client = ref.watch(dioClientProvider);
  return ProviderBookingsNotifier(client);
});

final pendingRequestsProvider = StateNotifierProvider<PendingRequestsNotifier, List<BookingModel>>((ref) {
  final client = ref.watch(dioClientProvider);
  return PendingRequestsNotifier(client);
});

class ProviderBookingsNotifier extends StateNotifier<List<BookingModel>> {
  final DioClient _client;

  ProviderBookingsNotifier(this._client) : super([]) {
    fetchProviderBookings();
  }

  Future<void> fetchProviderBookings() async {
    try {
      final response = await _client.dio.get('/api/bookings/provider');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        state = data.map((json) => BookingModel.fromJson(json)).toList();
      }
    } catch (e) {
      print('Fetch provider bookings error: $e');
    }
  }

  Future<bool> updateBookingStatus(String bookingId, String status) async {
    try {
      final response = await _client.dio.post(
        '/api/provider/bookings/$bookingId/status',
        data: {'status': status},
      );

      if (response.statusCode == 200) {
        await fetchProviderBookings(); // refresh list
        return true;
      }
    } catch (e) {
      print('Update status failed: $e');
    }
    return false;
  }

  // Push coordinates to Firestore for live tracking by customer, and to Postgres
  Future<void> uploadLocation(String bookingId, double lat, double lng) async {
    try {
      // 1. Post to backend DB
      await _client.dio.post('/api/provider/location', data: {
        'lat': lat,
        'lng': lng,
      });

      // 2. Write to Firestore document for real-time customer streaming
      await FirebaseFirestore.instance.collection('locations').doc(bookingId).set({
        'lat': lat,
        'lng': lng,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('[LIVE GPS] Location updated on Firestore for booking: $bookingId ($lat, $lng)');
    } catch (e) {
      print('Location upload error: $e');
    }
  }
}

class PendingRequestsNotifier extends StateNotifier<List<BookingModel>> {
  final DioClient _client;

  PendingRequestsNotifier(this._client) : super([]) {
    fetchPendingRequests();
  }

  Future<void> fetchPendingRequests() async {
    try {
      final response = await _client.dio.get('/api/provider/requests');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        state = data.map((json) => BookingModel.fromJson(json)).toList();
      }
    } catch (e) {
      print('Fetch pending requests failed: $e');
    }
  }

  Future<bool> acceptBooking(String bookingId) async {
    try {
      final response = await _client.dio.post('/api/provider/bookings/$bookingId/accept');
      if (response.statusCode == 200) {
        state = state.where((b) => b.id != bookingId).toList();
        return true;
      }
    } catch (e) {
      print('Accept booking failed: $e');
    }
    return false;
  }
}

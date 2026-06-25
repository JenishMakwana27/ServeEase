import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/bookings_provider.dart';
import '../../data/models/booking_model.dart';

// Stream provider to read real-time location from Firestore
final bookingLocationStreamProvider = StreamProvider.family<LatLng?, String>((ref, bookingId) {
  // If firestore is not initialized, this will return empty stream and we handle fallback locally
  try {
    return FirebaseFirestore.instance
        .collection('locations')
        .doc(bookingId)
        .snapshots()
        .map((doc) {
          if (doc.exists && doc.data() != null) {
            final data = doc.data()!;
            final double lat = double.parse(data['lat'].toString());
            final double lng = double.parse(data['lng'].toString());
            return LatLng(lat, lng);
          }
          return null;
        });
  } catch (e) {
    print('Firestore stream error: $e');
    return Stream.value(null);
  }
});

class TrackBookingScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const TrackBookingScreen({
    super.key,
    required this.bookingId,
  });

  @override
  ConsumerState<TrackBookingScreen> createState() => _TrackBookingScreenState();
}

class _TrackBookingScreenState extends ConsumerState<TrackBookingScreen> {
  GoogleMapController? _mapController;
  LatLng _customerLocation = const LatLng(12.971598, 77.594562); // Default Bangalore
  LatLng _providerLocation = const LatLng(12.965598, 77.589562); // Offset initially
  Timer? _simulationTimer;
  double _simFraction = 0.0;
  Timer? _statusPoller;

  @override
  void initState() {
    super.initState();
    // Poll booking status from backend to keep UI up to date
    _statusPoller = Timer.periodic(const Duration(seconds: 5), (_) {
      ref.read(customerBookingsProvider.notifier).fetchCustomerBookings();
    });

    // Run local simulation timer to show real-time provider movement if Firestore is not sending data
    _simulationTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      final firestoreLocation = ref.read(bookingLocationStreamProvider(widget.bookingId)).value;
      if (firestoreLocation != null) {
        // Real firestore updates are streaming, disable simulator and move marker
        setState(() {
          _providerLocation = firestoreLocation;
        });
        _moveCameraToProvider();
        return;
      }

      // Simulate provider moving closer to customer location
      final booking = _getBooking();
      if (booking == null) return;
      
      if (booking.status == 'on_the_way' || booking.status == 'started') {
        if (_simFraction < 1.0) {
          setState(() {
            _simFraction += 0.05; // 5% closer every 3s
            double lat = 12.965598 + (_customerLocation.latitude - 12.965598) * _simFraction;
            double lng = 77.589562 + (_customerLocation.longitude - 77.589562) * _simFraction;
            _providerLocation = LatLng(lat, lng);
          });
          _moveCameraToProvider();
        }
      }
    });
  }

  @override
  void dispose() {
    _statusPoller?.cancel();
    _simulationTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  BookingModel? _getBooking() {
    final bookings = ref.read(customerBookingsProvider);
    try {
      return bookings.firstWhere((b) => b.id == widget.bookingId);
    } catch (_) {
      return null;
    }
  }

  void _moveCameraToProvider() {
    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(_providerLocation),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch real-time Firestore stream
    final firestoreLocAsync = ref.watch(bookingLocationStreamProvider(widget.bookingId));
    final bookings = ref.watch(customerBookingsProvider);

    final booking = bookings.firstWhere(
      (b) => b.id == widget.bookingId,
      orElse: () => BookingModel.empty(),
    );

    if (booking.id.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Track Booking')),
        body: const Center(child: Text('Booking details not found or loading...')),
      );
    }

    // Set provider coordinates from details if updated
    if (booking.providerLat != null && booking.providerLng != null && firestoreLocAsync.value == null && _simFraction == 0.0) {
      _providerLocation = LatLng(
        double.parse(booking.providerLat!),
        double.parse(booking.providerLng!),
      );
    }

    // Map Markers
    final Set<Marker> markers = {
      Marker(
        markerId: const MarkerId('customer'),
        position: _customerLocation,
        infoWindow: const InfoWindow(title: 'Service Address'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
      Marker(
        markerId: const MarkerId('provider'),
        position: _providerLocation,
        infoWindow: InfoWindow(title: booking.providerName ?? 'Service Partner'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.go('/customer/home'),
        ),
        title: Text(
          'Track Booking',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Google Map Widget
          Positioned.fill(
            bottom: 300, // Make space for sheet
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _providerLocation,
                zoom: 14.5,
              ),
              onMapCreated: (controller) {
                _mapController = controller;
              },
              markers: markers,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
          ),

          // Draggable/Fixed Bottom Sheet for Provider details & status stepper
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 340,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    offset: Offset(0, -4),
                    blurRadius: 16,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.containerMargin, vertical: AppTheme.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Provider Profile summary row
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primaryContainer, width: 2),
                        ),
                        child: const ClipOval(
                          child: Icon(Icons.person, color: AppColors.primary, size: 28),
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.providerName ?? 'Assigning Provider...',
                              style: AppTheme.titleSm.copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              booking.serviceName ?? 'Service Partner',
                              style: AppTheme.labelSm.copyWith(color: AppColors.secondary),
                            ),
                          ],
                        ),
                      ),
                      if (booking.providerName != null) ...[
                        Row(
                          children: [
                            const Icon(Icons.star, color: AppColors.primaryContainer, size: 18),
                            const SizedBox(width: 2),
                            Text('4.9', style: AppTheme.labelMd.copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  const Divider(color: AppColors.outlineVariant),
                  const SizedBox(height: AppTheme.spacingSm),

                  // Call/Message Row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: booking.providerPhone != null ? () {} : null,
                          icon: const Icon(Icons.phone, size: 18),
                          label: const Text('Call Provider'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onSurface,
                            side: const BorderSide(color: AppColors.outlineVariant),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingMd),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.chat, size: 18),
                          label: const Text('Message'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onSurface,
                            side: const BorderSide(color: AppColors.outlineVariant),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingLg),

                  // Vertical Stepper Progress
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStep(
                          title: 'Assigned',
                          isActive: ['assigned', 'on_the_way', 'started', 'completed'].contains(booking.status),
                        ),
                        _buildStepLine(
                          isActive: ['on_the_way', 'started', 'completed'].contains(booking.status),
                        ),
                        _buildStep(
                          title: 'On The Way',
                          isActive: ['on_the_way', 'started', 'completed'].contains(booking.status),
                        ),
                        _buildStepLine(
                          isActive: ['started', 'completed'].contains(booking.status),
                        ),
                        _buildStep(
                          title: 'Started',
                          isActive: ['started', 'completed'].contains(booking.status),
                        ),
                        _buildStepLine(
                          isActive: ['completed'].contains(booking.status),
                        ),
                        _buildStep(
                          title: 'Completed',
                          isActive: booking.status == 'completed',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep({required String title, required bool isActive}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? AppColors.primaryContainer : Colors.white,
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.outlineVariant,
              width: 2,
            ),
          ),
          child: isActive
              ? const Icon(
                  Icons.check,
                  size: 14,
                  color: AppColors.onPrimaryContainer,
                )
              : null,
        ),
        const SizedBox(height: AppTheme.spacingXs),
        Text(
          title,
          style: AppTheme.labelSm.copyWith(
            fontSize: 10,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? AppColors.onSurface : AppColors.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine({required bool isActive}) {
    return Expanded(
      child: Container(
        height: 2,
        color: isActive ? AppColors.primary : AppColors.outlineVariant,
        margin: const EdgeInsets.only(bottom: 16), // align with circle centers
      ),
    );
  }
}

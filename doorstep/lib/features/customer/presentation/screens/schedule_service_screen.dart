import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/services_provider.dart';
import '../providers/bookings_provider.dart';

class ScheduleServiceScreen extends ConsumerStatefulWidget {
  final String serviceId;

  const ScheduleServiceScreen({
    super.key,
    required this.serviceId,
  });

  @override
  ConsumerState<ScheduleServiceScreen> createState() => _ScheduleServiceScreenState();
}

class _ScheduleServiceScreenState extends ConsumerState<ScheduleServiceScreen> {
  late List<DateTime> _dates;
  int _selectedDateIndex = 0;
  String? _selectedTime;
  final List<String> _timeSlots = ['09:00 AM', '11:00 AM', '02:00 PM', '05:00 PM'];
  final TextEditingController _addressController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Generate dates: today and next 6 days
    _dates = List.generate(7, (index) => DateTime.now().add(Duration(days: index)));
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking(double price) async {
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a time slot.')),
      );
      return;
    }
    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your service address.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final selectedDate = _dates[_selectedDateIndex];
    // Combine Date & Time
    final timeFormat = DateFormat('hh:mm a');
    final timeParsed = timeFormat.parse(_selectedTime!);
    final scheduledDateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      timeParsed.hour,
      timeParsed.minute,
    );

    final booking = await ref.read(customerBookingsProvider.notifier).createBooking(
      serviceId: int.parse(widget.serviceId),
      scheduledTime: scheduledDateTime,
      address: _addressController.text.trim(),
    );

    setState(() {
      _isSubmitting = false;
    });

    if (booking != null && mounted) {
      // Show Success message and go back home
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.tertiary, size: 28),
              SizedBox(width: AppTheme.spacingSm),
              Text('Booking Created'),
            ],
          ),
          content: const Text('Your booking has been submitted successfully. Available providers have been notified!'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // dismiss dialog
                context.go('/customer/bookings'); // navigate to bookings tab
              },
              child: const Text('View Bookings', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to place booking. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(serviceDetailProvider(widget.serviceId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Schedule Service',
          style: AppTheme.headlineMdMobile.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: detailAsync.when(
        data: (service) {
          if (service == null) {
            return const Center(child: Text('Service not found'));
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.only(
                  left: AppTheme.containerMargin,
                  right: AppTheme.containerMargin,
                  top: AppTheme.spacingLg,
                  bottom: 120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section title: Date selection
                    Text(
                      'Select Date',
                      style: AppTheme.titleSm,
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    // Horizontal scroller
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _dates.length,
                        separatorBuilder: (_, __) => const SizedBox(width: AppTheme.spacingSm),
                        itemBuilder: (context, index) {
                          final date = _dates[index];
                          final isSelected = index == _selectedDateIndex;
                          final dayName = DateFormat('E').format(date); // Mon, Tue...
                          final dayNumber = DateFormat('dd').format(date); // 17, 18...

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedDateIndex = index;
                              });
                            },
                            child: Container(
                              width: 60,
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFFFFFDEC) : Colors.white,
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(
                                  color: isSelected ? AppColors.primaryContainer : AppColors.surfaceContainerHigh,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    dayName,
                                    style: AppTheme.labelSm.copyWith(
                                      color: isSelected ? AppColors.primary : AppColors.secondary,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dayNumber,
                                    style: AppTheme.titleSm.copyWith(
                                      color: isSelected ? AppColors.primary : AppColors.onSurface,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXl),

                    // Section title: Time slots
                    Text(
                      'Select Time Slot',
                      style: AppTheme.titleSm,
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 2.5,
                        crossAxisSpacing: AppTheme.spacingMd,
                        mainAxisSpacing: AppTheme.spacingMd,
                      ),
                      itemCount: _timeSlots.length,
                      itemBuilder: (context, index) {
                        final slot = _timeSlots[index];
                        final isSelected = slot == _selectedTime;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedTime = slot;
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFFFFDEC) : Colors.white,
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              border: Border.all(
                                color: isSelected ? AppColors.primaryContainer : AppColors.surfaceContainerHigh,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              slot,
                              style: AppTheme.bodyLg.copyWith(
                                color: isSelected ? AppColors.primary : AppColors.onSurface,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppTheme.spacingXl),

                    // Section title: Address input
                    Text(
                      'Service Address',
                      style: AppTheme.titleSm,
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    TextField(
                      controller: _addressController,
                      maxLines: 3,
                      keyboardType: TextInputType.streetAddress,
                      style: AppTheme.bodyLg,
                      decoration: const InputDecoration(
                        hintText: 'Enter complete service address',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Sticky Checkout action bar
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
                            'Amount Payable',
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
                        onPressed: _isSubmitting ? null : () => _confirmBooking(service.basePrice),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryContainer,
                          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingXl, vertical: AppTheme.spacingMd),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          elevation: 4,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimaryContainer,
                                ),
                              )
                            : Text(
                                'Confirm Booking',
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
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (error, _) => Center(child: Text('Failed to load details: $error')),
      ),
    );
  }
}

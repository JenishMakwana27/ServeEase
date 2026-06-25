class BookingModel {
  final String id;
  final String customerId;
  final String? providerId;
  final int serviceId;
  final DateTime scheduledTime;
  final String address;
  final double totalAmount;
  final String status; // 'pending', 'assigned', 'on_the_way', 'started', 'completed', 'cancelled'
  final DateTime createdAt;
  final String? serviceName;
  final String? serviceImage;
  final String? providerName;
  final String? providerPhone;
  final String? providerLat;
  final String? providerLng;

  final String? customerName;
  final String? customerPhone;

  const BookingModel({
    required this.id,
    required this.customerId,
    this.providerId,
    required this.serviceId,
    required this.scheduledTime,
    required this.address,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.serviceName,
    this.serviceImage,
    this.providerName,
    this.providerPhone,
    this.providerLat,
    this.providerLng,
    this.customerName,
    this.customerPhone,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as String,
      customerId: json['customer_id'] as String,
      providerId: json['provider_id'] as String?,
      serviceId: json['service_id'] as int,
      scheduledTime: DateTime.parse(json['scheduled_time'] as String),
      address: json['address'] as String,
      totalAmount: double.parse(json['total_amount'].toString()),
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      serviceName: json['service_name'] as String?,
      serviceImage: json['service_image'] as String?,   
      providerName: json['provider_name'] as String?,
      providerPhone: json['provider_phone'] as String?,
      providerLat: json['provider_lat'] as String?,
      providerLng: json['provider_lng'] as String?,
      customerName: json['customer_name'] as String?,
      customerPhone: json['customer_phone'] as String?,
    );
  }

  BookingModel.empty()
      : id = '',
        customerId = '',
        providerId = null,
        serviceId = 0,
        scheduledTime = DateTime(2026, 1, 1),
        address = '',
        totalAmount = 0.0,
        status = 'pending',
        createdAt = DateTime(2026, 1, 1),
        serviceName = null,
        serviceImage = null,
        providerName = null,
        providerPhone = null,
        providerLat = null,
        providerLng = null,
        customerName = null,
        customerPhone = null;
}

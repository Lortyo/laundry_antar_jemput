/// Jenis layanan. [defaultPrice] per kg, bisa diubah di Pengaturan (Part 8).
enum LaundryService {
  regular('Cuci + Setrika Reguler', 7000, 3),
  washOnly('Cuci Saja', 5000, 2),
  ironOnly('Setrika Saja', 4000, 2),
  express('Express', 12000, 1);

  const LaundryService(this.label, this.defaultPrice, this.days);

  final String label;
  final int defaultPrice;

  /// Lama pengerjaan sampai siap diantar, dalam hari.
  final int days;
}

enum OrderStatus {
  waitingPickup('Menunggu Jemput'),
  pickedUp('Dijemput'),
  washing('Dicuci'),
  ironing('Disetrika'),
  readyToDeliver('Siap Diantar'),
  delivering('Diantar'),
  done('Selesai'),
  cancelled('Dibatalkan');

  const OrderStatus(this.label);

  final String label;

  /// Status berikutnya. Kosong kalau sudah selesai atau dibatalkan.
  OrderStatus? get next => switch (this) {
    OrderStatus.waitingPickup => OrderStatus.pickedUp,
    OrderStatus.pickedUp => OrderStatus.washing,
    OrderStatus.washing => OrderStatus.ironing,
    OrderStatus.ironing => OrderStatus.readyToDeliver,
    OrderStatus.readyToDeliver => OrderStatus.delivering,
    OrderStatus.delivering => OrderStatus.done,
    OrderStatus.done || OrderStatus.cancelled => null,
  };

  /// Masih berjalan: belum selesai dan belum dibatalkan.
  bool get isActive =>
      this != OrderStatus.done && this != OrderStatus.cancelled;
}

class LaundryOrder {
  const LaundryOrder({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.service,
    required this.weightKg,
    required this.pricePerKg,
    required this.deliveryFee,
    required this.pickupAt,
    required this.deliveryAt,
    required this.createdAt,
    this.status = OrderStatus.waitingPickup,
    this.note = '',
  });

  final String id;
  final String customerName;
  final String phone;
  final String address;
  final LaundryService service;
  final double weightKg;

  /// Harga per kg dan ongkos disimpan di pesanan, supaya mengubah harga
  /// di Pengaturan tidak mengubah pesanan lama.
  final int pricePerKg;
  final int deliveryFee;
  final DateTime pickupAt;
  final DateTime deliveryAt;
  final DateTime createdAt;
  final OrderStatus status;
  final String note;

  int get subtotal => (weightKg * pricePerKg).round();
  int get total => subtotal + deliveryFee;

  LaundryOrder copyWith({
    String? customerName,
    String? phone,
    String? address,
    LaundryService? service,
    double? weightKg,
    int? pricePerKg,
    int? deliveryFee,
    DateTime? pickupAt,
    DateTime? deliveryAt,
    OrderStatus? status,
    String? note,
  }) {
    return LaundryOrder(
      id: id,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      service: service ?? this.service,
      weightKg: weightKg ?? this.weightKg,
      pricePerKg: pricePerKg ?? this.pricePerKg,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      pickupAt: pickupAt ?? this.pickupAt,
      deliveryAt: deliveryAt ?? this.deliveryAt,
      createdAt: createdAt,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer_name': customerName,
    'phone': phone,
    'address': address,
    'service': service.name,
    'weight_kg': weightKg,
    'price_per_kg': pricePerKg,
    'delivery_fee': deliveryFee,
    'pickup_at': pickupAt.toIso8601String(),
    'delivery_at': deliveryAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'status': status.name,
    'note': note,
  };

  factory LaundryOrder.fromJson(Map<String, dynamic> json) => LaundryOrder(
    id: json['id'] as String,
    customerName: json['customer_name'] as String,
    phone: json['phone'] as String,
    address: json['address'] as String,
    service: LaundryService.values.byName(json['service'] as String),
    weightKg: (json['weight_kg'] as num).toDouble(),
    pricePerKg: json['price_per_kg'] as int,
    deliveryFee: json['delivery_fee'] as int,
    pickupAt: DateTime.parse(json['pickup_at'] as String),
    deliveryAt: DateTime.parse(json['delivery_at'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    status: OrderStatus.values.byName(json['status'] as String),
    note: (json['note'] as String?) ?? '',
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/utils/laundry_calculator.dart';

LaundryOrder order({
  String id = '1',
  double kg = 3,
  OrderStatus status = OrderStatus.waitingPickup,
  DateTime? pickupAt,
  DateTime? deliveryAt,
}) {
  final pickup = pickupAt ?? DateTime(2026, 12, 26, 9);
  return LaundryOrder(
    id: id,
    customerName: 'Budi',
    phone: '0812',
    address: 'Jl. Mawar 1',
    service: LaundryService.regular,
    weightKg: kg,
    pricePerKg: 7000,
    deliveryFee: deliveryFeeFor(kg),
    pickupAt: pickup,
    deliveryAt: deliveryAt ?? DateTime(2026, 12, 29, 9),
    createdAt: DateTime(2026, 12, 25),
    status: status,
  );
}

void main() {
  test('harga: ongkos 5.000, gratis mulai 5 kg', () {
    expect(order(kg: 3).total, 26000); // 21.000 + 5.000
    expect(order(kg: 5).total, 35000); // 35.000 + 0
    expect(order(kg: 2.5).subtotal, 17500);
    expect(deliveryFeeFor(4.9), 5000);
  });

  test('berat minimal 1 kg', () {
    expect(isValidWeight(0.5), isFalse);
    expect(isValidWeight(1), isTrue);
  });

  test('estimasi antar = jemput + lama layanan', () {
    final pickup = DateTime(2026, 12, 26, 9, 30);
    expect(
      estimateDelivery(pickup, LaundryService.regular),
      DateTime(2026, 12, 29, 9, 30),
    );
    expect(
      estimateDelivery(pickup, LaundryService.express),
      DateTime(2026, 12, 27, 9, 30),
    );
    // Melewati pergantian bulan dan tahun.
    expect(
      estimateDelivery(DateTime(2026, 12, 30, 8), LaundryService.regular),
      DateTime(2027, 1, 2, 8),
    );
  });

  test('jadwal antar harus setelah jadwal jemput', () {
    final pickup = DateTime(2026, 12, 26, 9);
    expect(isValidSchedule(pickup, DateTime(2026, 12, 26, 8)), isFalse);
    expect(isValidSchedule(pickup, DateTime(2026, 12, 27, 9)), isTrue);
  });

  test('status hanya maju satu langkah berurutan', () {
    var status = OrderStatus.waitingPickup;
    final path = <OrderStatus>[status];
    while (status.next != null) {
      status = status.next!;
      path.add(status);
    }
    expect(path.map((s) => s.label), [
      'Menunggu Jemput',
      'Dijemput',
      'Dicuci',
      'Disetrika',
      'Siap Diantar',
      'Diantar',
      'Selesai',
    ]);
    expect(OrderStatus.cancelled.next, isNull);
    expect(OrderStatus.done.isActive, isFalse);
  });

  test('batal hanya sebelum dicuci', () {
    expect(canCancel(OrderStatus.waitingPickup), isTrue);
    expect(canCancel(OrderStatus.pickedUp), isTrue);
    expect(canCancel(OrderStatus.washing), isFalse);
    expect(canCancel(OrderStatus.done), isFalse);
  });

  test('jadwal antar per hari: terurut dan tanpa yang dibatalkan', () {
    final day = DateTime(2026, 12, 29);
    final orders = [
      order(id: 'siang', deliveryAt: DateTime(2026, 12, 29, 14)),
      order(id: 'pagi', deliveryAt: DateTime(2026, 12, 29, 8)),
      order(
        id: 'batal',
        status: OrderStatus.cancelled,
        deliveryAt: DateTime(2026, 12, 29, 10),
      ),
      order(id: 'besok', deliveryAt: DateTime(2026, 12, 30, 8)),
    ];
    expect(deliveriesOn(orders, day).map((o) => o.id), ['pagi', 'siang']);
    expect(pickupsOn(orders, DateTime(2026, 12, 26)).length, 3);
  });

  test('JSON bolak-balik dan format rupiah', () {
    final copy = LaundryOrder.fromJson(
      order(kg: 2.5, status: OrderStatus.washing).toJson(),
    );
    expect(copy.weightKg, 2.5);
    expect(copy.status, OrderStatus.washing);
    expect(copy.service, LaundryService.regular);
    expect(copy.deliveryAt, DateTime(2026, 12, 29, 9));

    expect(formatRupiah(1250000), 'Rp1.250.000');
    expect(formatRupiah(26000), 'Rp26.000');
    expect(formatRupiah(0), 'Rp0');
    expect(formatKg(3), '3 kg');
    expect(formatKg(2.5), '2,5 kg');
  });

  test('terlambat: masih berjalan dan jadwal antar sudah lewat', () {
    final now = DateTime(2026, 12, 30, 12);
    final late = order(deliveryAt: DateTime(2026, 12, 29, 9));
    expect(isOverdue(late, now), isTrue);
    expect(isOverdue(late.copyWith(status: OrderStatus.done), now), isFalse);
    expect(
      isOverdue(late.copyWith(status: OrderStatus.cancelled), now),
      isFalse,
    );
    expect(
      isOverdue(order(deliveryAt: DateTime(2026, 12, 31, 9)), now),
      isFalse,
    );
  });

  test('ringkasan Home', () {
    final now = DateTime(2026, 12, 29, 12);
    final orders = [
      // Aktif, dijemput dan diantar hari ini.
      order(
        id: '1',
        pickupAt: DateTime(2026, 12, 29, 8),
        deliveryAt: DateTime(2026, 12, 29, 16),
      ),
      // Selesai.
      order(
        id: '2',
        status: OrderStatus.done,
        pickupAt: DateTime(2026, 12, 26, 9),
        deliveryAt: DateTime(2026, 12, 28, 9),
      ),
      // Aktif tapi terlambat.
      order(
        id: '3',
        pickupAt: DateTime(2026, 12, 26, 9),
        deliveryAt: DateTime(2026, 12, 28, 9),
      ),
      // Dibatalkan, tidak dihitung.
      order(
        id: '4',
        status: OrderStatus.cancelled,
        pickupAt: DateTime(2026, 12, 29, 7),
        deliveryAt: DateTime(2026, 12, 29, 9),
      ),
    ];
    final s = summarize(orders, now);
    expect(s.active, 2);
    expect(s.pickupsToday, 1);
    expect(s.deliveriesToday, 1);
    expect(s.overdue, 1);
  });

  test('harga per kg dibatasi 1.000 - 100.000', () {
    expect(isValidPrice(999), isFalse);
    expect(isValidPrice(1000), isTrue);
    expect(isValidPrice(100000), isTrue);
    expect(isValidPrice(100001), isFalse);
  });
}

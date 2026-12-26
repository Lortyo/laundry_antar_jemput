import 'package:flutter_test/flutter_test.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<LaundryController> open() async {
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    return controller;
  }

  Future<LaundryOrder> add(
    LaundryController c, {
    String name = 'Budi',
    double kg = 3,
    DateTime? deliveryAt,
  }) => c.add(
    customerName: name,
    phone: '0812',
    address: 'Jl. Mawar 1',
    service: LaundryService.regular,
    weightKg: kg,
    pickupAt: DateTime(2026, 12, 26, 9),
    deliveryAt: deliveryAt ?? DateTime(2026, 12, 29, 9),
  );

  test('pesanan baru dihitung harganya dan tersimpan', () async {
    final controller = await open();
    final order = await add(controller);
    expect(order.total, 26000);
    expect(order.status, OrderStatus.waitingPickup);

    final reloaded = await open();
    expect(reloaded.orders.length, 1);
    expect(reloaded.orders.first.total, 26000);
  });

  test('berat di bawah 1 kg dan jadwal terbalik ditolak', () async {
    final controller = await open();
    expect(add(controller, kg: 0.5), throwsArgumentError);
    expect(
      add(controller, deliveryAt: DateTime(2026, 12, 26, 8)),
      throwsArgumentError,
    );
    expect(controller.orders, isEmpty);
  });

  test('status maju berurutan sampai selesai', () async {
    final controller = await open();
    final order = await add(controller);
    for (var i = 0; i < 6; i++) {
      expect(await controller.advance(order.id), isTrue);
    }
    expect(controller.byId(order.id)!.status, OrderStatus.done);
    expect(await controller.advance(order.id), isFalse);
    expect(controller.activeOrders, isEmpty);
  });

  test('batal hanya bisa sebelum dicuci', () async {
    final controller = await open();
    final a = await add(controller, name: 'A');
    expect(await controller.cancel(a.id), isTrue);
    expect(controller.byId(a.id)!.status, OrderStatus.cancelled);

    final b = await add(controller, name: 'B');
    await controller.advance(b.id); // Dijemput
    await controller.advance(b.id); // Dicuci
    expect(await controller.cancel(b.id), isFalse);
    expect(controller.byId(b.id)!.status, OrderStatus.washing);
  });

  test('harga baru tidak mengubah pesanan lama', () async {
    final controller = await open();
    final old = await add(controller);
    await controller.updatePrices({LaundryService.regular: 9000});

    expect(controller.byId(old.id)!.pricePerKg, 7000);
    final fresh = await add(controller, name: 'Baru');
    expect(fresh.pricePerKg, 9000);
    expect((await open()).priceOf(LaundryService.regular), 9000);
  });

  test('edit berat menghitung ulang ongkos, pesanan selesai ditolak', () async {
    final controller = await open();
    final order = await add(controller);
    expect(await controller.edit(order.id, weightKg: 5), isTrue);
    expect(controller.byId(order.id)!.deliveryFee, 0);
    expect(controller.byId(order.id)!.total, 35000);

    await controller.cancel(order.id);
    expect(await controller.edit(order.id, weightKg: 2), isFalse);
  });

  test('hapus lalu batalkan mengembalikan posisi semula', () async {
    final controller = await open();
    await add(controller, name: 'A');
    final b = await add(controller, name: 'B');
    await add(controller, name: 'C');
    expect(controller.orders.map((o) => o.customerName), ['C', 'B', 'A']);

    final index = await controller.remove(b.id);
    expect(controller.orders.map((o) => o.customerName), ['C', 'A']);
    await controller.restore(b, index);
    expect(controller.orders.map((o) => o.customerName), ['C', 'B', 'A']);
  });
}

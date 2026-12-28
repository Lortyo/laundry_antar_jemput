import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/laundry_order.dart';
import '../services/laundry_storage.dart';
import '../utils/laundry_calculator.dart';

/// Menyimpan state aplikasi. Halaman memanggil method di sini, lalu
/// [notifyListeners] memberi tahu UI untuk membangun ulang tampilannya.
class LaundryController extends ChangeNotifier {
  LaundryController(this._storage);

  final LaundryStorage _storage;
  final List<LaundryOrder> _orders = [];
  Map<LaundryService, int> _prices = {
    for (final s in LaundryService.values) s: s.defaultPrice,
  };
  bool _loading = true;

  bool get loading => _loading;

  /// Terbaru di atas.
  List<LaundryOrder> get orders => List.unmodifiable(_orders);
  List<LaundryOrder> get activeOrders =>
      _orders.where((o) => o.status.isActive).toList();
  Map<LaundryService, int> get prices => Map.unmodifiable(_prices);

  int priceOf(LaundryService service) => _prices[service]!;

  LaundryOrder? byId(String id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Future<void> load() async {
    _orders
      ..clear()
      ..addAll(await _storage.loadOrders());
    _prices = await _storage.loadPrices();
    _loading = false;
    notifyListeners();
  }

  /// Membuat pesanan baru. Harga per kg dan ongkos disimpan di pesanan.
  Future<LaundryOrder> add({
    required String customerName,
    required String phone,
    required String address,
    required LaundryService service,
    required double weightKg,
    required DateTime pickupAt,
    required DateTime deliveryAt,
    String note = '',
  }) async {
    if (!isValidWeight(weightKg)) {
      throw ArgumentError('Berat minimal $minWeightKg kg');
    }
    if (!isValidSchedule(pickupAt, deliveryAt)) {
      throw ArgumentError('Jadwal antar harus setelah jadwal jemput');
    }
    final order = LaundryOrder(
      id: const Uuid().v4(),
      customerName: customerName.trim(),
      phone: phone.trim(),
      address: address.trim(),
      service: service,
      weightKg: weightKg,
      pricePerKg: priceOf(service),
      deliveryFee: deliveryFeeFor(weightKg),
      pickupAt: pickupAt,
      deliveryAt: deliveryAt,
      createdAt: DateTime.now(),
      note: note.trim(),
    );
    _orders.insert(0, order);
    await _commit();
    return order;
  }

  /// Mengubah pesanan yang masih berjalan. Ongkos dihitung ulang dari berat,
  /// dan harga per kg diambil ulang hanya kalau layanannya diganti.
  /// Mengembalikan false kalau pesanan sudah selesai atau dibatalkan.
  Future<bool> edit(
    String id, {
    String? customerName,
    String? phone,
    String? address,
    LaundryService? service,
    double? weightKg,
    DateTime? pickupAt,
    DateTime? deliveryAt,
    String? note,
  }) async {
    final old = byId(id);
    if (old == null || !old.status.isActive) return false;

    final newService = service ?? old.service;
    final newWeight = weightKg ?? old.weightKg;
    final newPickup = pickupAt ?? old.pickupAt;
    final newDelivery = deliveryAt ?? old.deliveryAt;
    if (!isValidWeight(newWeight)) {
      throw ArgumentError('Berat minimal $minWeightKg kg');
    }
    if (!isValidSchedule(newPickup, newDelivery)) {
      throw ArgumentError('Jadwal antar harus setelah jadwal jemput');
    }

    await _replace(
      old.copyWith(
        customerName: customerName?.trim(),
        phone: phone?.trim(),
        address: address?.trim(),
        service: newService,
        weightKg: newWeight,
        pricePerKg: newService == old.service
            ? old.pricePerKg
            : priceOf(newService),
        deliveryFee: deliveryFeeFor(newWeight),
        pickupAt: newPickup,
        deliveryAt: newDelivery,
        note: note?.trim(),
      ),
    );
    return true;
  }

  /// Maju satu status. False kalau sudah selesai atau dibatalkan.
  Future<bool> advance(String id) async {
    final order = byId(id);
    final next = order?.status.next;
    if (order == null || next == null) return false;
    await _replace(order.copyWith(status: next));
    return true;
  }

  /// Membatalkan pesanan. False kalau sudah mulai dicuci.
  Future<bool> cancel(String id) async {
    final order = byId(id);
    if (order == null || !canCancel(order.status)) return false;
    await _replace(order.copyWith(status: OrderStatus.cancelled));
    return true;
  }

  /// Menghapus pesanan dan mengembalikan posisinya, untuk fitur "Batalkan".
  Future<int> remove(String id) async {
    final index = _orders.indexWhere((o) => o.id == id);
    if (index == -1) return -1;
    _orders.removeAt(index);
    await _commit();
    return index;
  }

  Future<void> restore(LaundryOrder order, int index) async {
    _orders.insert(index.clamp(0, _orders.length), order);
    await _commit();
  }

  /// Harga baru hanya berlaku untuk pesanan berikutnya.
  Future<void> updatePrices(Map<LaundryService, int> prices) async {
    for (final entry in prices.entries) {
      if (isValidPrice(entry.value)) _prices[entry.key] = entry.value;
    }
    notifyListeners();
    await _storage.savePrices(_prices);
  }

  Future<void> _replace(LaundryOrder updated) async {
    final index = _orders.indexWhere((o) => o.id == updated.id);
    if (index == -1) return;
    _orders[index] = updated;
    await _commit();
  }

  Future<void> _commit() async {
    notifyListeners();
    await _storage.saveOrders(_orders);
  }
}

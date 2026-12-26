import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/laundry_order.dart';

/// Menyimpan pesanan dan harga layanan di penyimpanan lokal sebagai JSON.
class LaundryStorage {
  static const _ordersKey = 'laundry_orders';
  static const _pricesKey = 'service_prices';

  Future<List<LaundryOrder>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ordersKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => LaundryOrder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveOrders(List<LaundryOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _ordersKey,
      jsonEncode(orders.map((o) => o.toJson()).toList()),
    );
  }

  /// Harga yang belum pernah diubah memakai harga bawaan.
  Future<Map<LaundryService, int>> loadPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final prices = {for (final s in LaundryService.values) s: s.defaultPrice};
    final raw = prefs.getString(_pricesKey);
    if (raw != null) {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      for (final s in LaundryService.values) {
        final value = saved[s.name];
        if (value is int) prices[s] = value;
      }
    }
    return prices;
  }

  Future<void> savePrices(Map<LaundryService, int> prices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pricesKey,
      jsonEncode({for (final e in prices.entries) e.key.name: e.value}),
    );
  }
}

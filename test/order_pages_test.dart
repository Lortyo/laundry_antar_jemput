import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/main.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  /// Membuat 2 pesanan (Budi, lalu Sari) dan membuka Daftar Pesanan.
  Future<LaundryController> openOrders(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    for (final name in ['Budi', 'Sari']) {
      await controller.add(
        customerName: name,
        phone: '081234567890',
        address: 'Jl. Mawar 1',
        service: LaundryService.regular,
        weightKg: 3,
        pickupAt: DateTime(2026, 12, 26, 9),
        deliveryAt: DateTime(2026, 12, 29, 9),
      );
    }
    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat Semua Pesanan'));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openDetail(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  testWidgets('terbaru di atas dan filter status bekerja', (tester) async {
    final controller = await openOrders(tester);
    expect(
      tester.getTopLeft(find.text('Sari')).dy,
      lessThan(tester.getTopLeft(find.text('Budi')).dy),
    );

    await controller.advance(controller.orders.first.id); // Sari: Dijemput
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Dijemput'));
    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('Budi'), findsNothing);

    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Semua'));
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('status maju lewat tombol sampai selesai', (tester) async {
    final controller = await openOrders(tester);
    await openDetail(tester, 'Budi');

    for (final label in [
      'Dijemput',
      'Dicuci',
      'Disetrika',
      'Siap Diantar',
      'Diantar',
      'Selesai',
    ]) {
      await tapVisible(tester, find.byKey(const Key('advanceButton')));
      expect(find.text('Status: $label'), findsOneWidget);
    }
    expect(find.byKey(const Key('advanceButton')), findsNothing);
    final budi = controller.orders.firstWhere((o) => o.customerName == 'Budi');
    expect(budi.status, OrderStatus.done);
  });

  testWidgets('batal hanya sebelum dicuci', (tester) async {
    final controller = await openOrders(tester);
    await openDetail(tester, 'Budi');
    await tapVisible(tester, find.byKey(const Key('cancelButton')));
    await tapVisible(tester, find.text('Ya, batalkan'));

    final budi = controller.orders.firstWhere((o) => o.customerName == 'Budi');
    expect(budi.status, OrderStatus.cancelled);
    expect(find.byKey(const Key('cancelButton')), findsNothing);
    expect(find.byKey(const Key('advanceButton')), findsNothing);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });

  testWidgets('tombol batal hilang setelah mulai dicuci', (tester) async {
    final controller = await openOrders(tester);
    final budi = controller.orders.firstWhere((o) => o.customerName == 'Budi');
    await controller.advance(budi.id); // Dijemput
    await controller.advance(budi.id); // Dicuci
    await openDetail(tester, 'Budi');
    expect(find.byKey(const Key('cancelButton')), findsNothing);
    expect(find.byKey(const Key('advanceButton')), findsOneWidget);
  });

  testWidgets('hapus dari detail', (tester) async {
    final controller = await openOrders(tester);
    await openDetail(tester, 'Budi');
    await tapVisible(tester, find.byTooltip('Hapus'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Hapus'));

    expect(controller.orders.map((o) => o.customerName), ['Sari']);
    expect(find.text('Budi'), findsNothing);
  });

  testWidgets('ubah berat dari detail menghitung ulang total', (tester) async {
    final controller = await openOrders(tester);
    await openDetail(tester, 'Budi');
    await tapVisible(tester, find.byTooltip('Ubah'));
    await tester.enterText(find.byKey(const Key('weightField')), '5');
    await tapVisible(tester, find.byKey(const Key('saveButton')));

    final budi = controller.orders.firstWhere((o) => o.customerName == 'Budi');
    expect(budi.total, 35000);
    expect(find.text('Pesanan diperbarui'), findsOneWidget);
  });
}

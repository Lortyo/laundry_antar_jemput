import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/main.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:laundry_antar_jemput/utils/laundry_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<LaundryController> openForm(WidgetTester tester) async {
    // Layar tinggi supaya seluruh form langsung terbangun.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillContact(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('nameField')), 'Budi');
    await tester.enterText(find.byKey(const Key('phoneField')), '081234567890');
    await tester.enterText(
      find.byKey(const Key('addressField')),
      'Jl. Mawar 1',
    );
  }

  testWidgets('field wajib dan format divalidasi', (tester) async {
    await openForm(tester);
    await tapVisible(tester, find.byKey(const Key('saveButton')));
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('No. HP wajib diisi'), findsOneWidget);
    expect(find.text('Alamat wajib diisi'), findsOneWidget);
    expect(find.text('Berat wajib diisi'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phoneField')), '123');
    await tester.enterText(find.byKey(const Key('weightField')), '0,5');
    await tapVisible(tester, find.byKey(const Key('saveButton')));
    expect(find.text('No. HP tidak valid (9-15 angka)'), findsOneWidget);
    expect(find.text('Berat minimal 1 kg'), findsOneWidget);
  });

  testWidgets('rincian harga mengikuti berat', (tester) async {
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('weightField')), '3');
    await tester.pump();
    expect(find.text('Rp21.000'), findsOneWidget);
    expect(find.text('Rp5.000'), findsOneWidget);
    expect(find.text('Rp26.000'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('weightField')), '5');
    await tester.pump();
    expect(find.text('Gratis'), findsOneWidget);
    expect(find.text('Rp35.000'), findsNWidgets(2)); // subtotal dan total
  });

  testWidgets('pesanan baru tersimpan dan snackbar muncul', (tester) async {
    final controller = await openForm(tester);
    await fillContact(tester);
    await tester.enterText(find.byKey(const Key('weightField')), '3');
    await tapVisible(tester, find.byKey(const Key('saveButton')));

    final order = controller.orders.single;
    expect(order.customerName, 'Budi');
    expect(order.total, 26000);
    expect(order.status, OrderStatus.waitingPickup);
    expect(find.text('Pesanan disimpan'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget); // tampil di Pesanan Aktif
  });

  testWidgets('estimasi antar mengikuti layanan yang dipilih', (tester) async {
    final controller = await openForm(tester);
    await tapVisible(tester, find.text('Express'));
    await fillContact(tester);
    await tester.enterText(find.byKey(const Key('weightField')), '2');
    await tapVisible(tester, find.byKey(const Key('saveButton')));

    final order = controller.orders.single;
    expect(order.service, LaundryService.express);
    expect(
      order.deliveryAt,
      estimateDelivery(order.pickupAt, LaundryService.express),
    );
  });
}

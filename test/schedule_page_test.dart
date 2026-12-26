import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/main.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Waktu relatif terhadap hari ini, supaya test tidak bergantung tanggal.
DateTime at(int dayOffset, int hour, [int minute = 0]) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + dayOffset, hour, minute);
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<LaundryOrder> add(
    LaundryController c,
    String name,
    DateTime pickup,
    DateTime delivery,
  ) => c.add(
    customerName: name,
    phone: '081234567890',
    address: 'Jl. Mawar 1',
    service: LaundryService.regular,
    weightKg: 3,
    pickupAt: pickup,
    deliveryAt: delivery,
  );

  /// Hari ini: antar Dewi 08:00 dan Sari 14:00, jemput Budi 08:00 dan
  /// Sari 09:30. Budi diantar besok. Pesanan "Batal" dibatalkan.
  Future<LaundryController> openSchedule(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    await add(controller, 'Budi', at(0, 8), at(1, 10));
    await add(controller, 'Sari', at(0, 9, 30), at(0, 14));
    await add(controller, 'Dewi', at(-1, 10), at(0, 8));
    final batal = await add(controller, 'Batal', at(0, 7), at(0, 11));
    await controller.cancel(batal.id);

    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadwal Antar-Jemput'));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  testWidgets('hari ini: antar dan jemput terurut, yang batal tidak ikut', (
    tester,
  ) async {
    await openSchedule(tester);
    expect(find.text('Antar (2)'), findsOneWidget);
    expect(find.text('Jemput (2)'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget); // hanya dijemput hari ini
    expect(find.text('Dewi'), findsOneWidget); // hanya diantar hari ini
    expect(find.text('Sari'), findsNWidgets(2)); // dijemput dan diantar
    expect(find.text('Batal'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Dewi')).dy,
      lessThan(tester.getTopLeft(find.text('Sari').first).dy),
    );
  });

  testWidgets('pindah ke besok lalu kembali ke hari ini', (tester) async {
    await openSchedule(tester);
    expect(find.text('Hari ini'), findsNothing);

    await tapTooltip(tester, 'Hari berikutnya');
    expect(find.text('Antar (1)'), findsOneWidget);
    expect(find.text('Jemput (0)'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    await tester.tap(find.text('Hari ini'));
    await tester.pumpAndSettle();
    expect(find.text('Antar (2)'), findsOneWidget);
  });

  testWidgets('tanggal tanpa jadwal menampilkan pesan kosong', (tester) async {
    await openSchedule(tester);
    await tapTooltip(tester, 'Hari sebelumnya'); // kemarin: jemput Dewi
    expect(find.text('Jemput (1)'), findsOneWidget);

    await tapTooltip(tester, 'Hari sebelumnya');
    expect(
      find.text('Tidak ada jadwal antar atau jemput di tanggal ini'),
      findsOneWidget,
    );
  });

  testWidgets('mengetuk jadwal membuka detail pesanan', (tester) async {
    await openSchedule(tester);
    await tester.tap(find.text('Dewi'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Pesanan'), findsOneWidget);
  });
}

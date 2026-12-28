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

  Future<LaundryController> openHome(
    WidgetTester tester,
    Future<void> Function(LaundryController c) seed,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    await seed(controller);
    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.pumpAndSettle();
    return controller;
  }

  /// Nilai angka pada kartu ringkasan: Text pertama di dalam kotak statnya.
  String statValue(WidgetTester tester, String name) => tester
      .widget<Text>(
        find
            .descendant(
              of: find.byKey(Key('stat_$name')),
              matching: find.byType(Text),
            )
            .first,
      )
      .data!;

  Future<void> seedMixed(LaundryController c) async {
    await add(c, 'Budi', at(0, 8), at(2, 10)); // aktif, jemput hari ini
    await add(c, 'Sari', at(-1, 9), at(0, 23, 59)); // aktif, antar hari ini
    await add(c, 'Dewi', at(-3, 9), at(-1, 9)); // aktif, terlambat
    final batal = await add(c, 'Batal', at(0, 7), at(0, 11));
    await c.cancel(batal.id);
    final selesai = await add(c, 'Selesai', at(-5, 9), at(-4, 9));
    for (var i = 0; i < 6; i++) {
      await c.advance(selesai.id);
    }
  }

  testWidgets('kartu ringkasan menghitung angka dan memberi peringatan', (
    tester,
  ) async {
    await openHome(tester, seedMixed);
    expect(statValue(tester, 'active'), '3');
    expect(statValue(tester, 'pickups'), '1');
    expect(statValue(tester, 'deliveries'), '1');
    expect(statValue(tester, 'overdue'), '1');
    expect(
      find.text('⚠️ Ada 1 pesanan yang melewati jadwal antar'),
      findsOneWidget,
    );
  });

  testWidgets('pesanan aktif terurut dari jadwal antar terdekat', (
    tester,
  ) async {
    await openHome(tester, seedMixed);
    final dewi = tester.getTopLeft(find.text('Dewi')).dy;
    final sari = tester.getTopLeft(find.text('Sari')).dy;
    final budi = tester.getTopLeft(find.text('Budi')).dy;
    expect(dewi, lessThan(sari));
    expect(sari, lessThan(budi));
    expect(find.text('Batal'), findsNothing);
    expect(find.text('Selesai'), findsNothing);
  });

  testWidgets('mengetuk pesanan aktif membuka detail', (tester) async {
    await openHome(tester, seedMixed);
    await tester.tap(find.text('Budi'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Pesanan'), findsOneWidget);
  });

  testWidgets('keadaan kosong', (tester) async {
    await openHome(tester, (c) async {});
    expect(find.text('Belum ada pesanan'), findsOneWidget);
    expect(find.text('Ketuk + untuk membuat pesanan pertama'), findsOneWidget);
    expect(find.byKey(const Key('stat_active')), findsNothing);
  });

  testWidgets('hanya 5 pesanan aktif teratas yang ditampilkan', (tester) async {
    await openHome(tester, (c) async {
      for (var i = 0; i < 7; i++) {
        await add(c, 'P$i', at(0, 8), at(1 + i, 10));
      }
    });
    expect(find.text('P4'), findsOneWidget);
    expect(find.text('P5'), findsNothing);
    expect(find.text('+ 2 pesanan aktif lainnya'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/controllers/theme_controller.dart';
import 'package:laundry_antar_jemput/main.dart';
import 'package:laundry_antar_jemput/models/laundry_order.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await themeController.setChoice(ThemeChoice.auto);
  });

  Future<LaundryController> openSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = LaundryController(LaundryStorage());
    await controller.load();
    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, String key) =>
      tester.widget<TextFormField>(find.byKey(Key(key))).controller!.text;

  testWidgets('harga bisa diubah, tersimpan, dan dipakai pesanan berikutnya', (
    tester,
  ) async {
    final controller = await openSettings(tester);
    expect(fieldText(tester, 'price_regular'), '7000');

    await tester.enterText(find.byKey(const Key('price_regular')), '9000');
    await tapVisible(tester, find.byKey(const Key('saveButton')));
    expect(controller.priceOf(LaundryService.regular), 9000);
    expect(find.text('Pengaturan disimpan'), findsOneWidget);

    // Form pesanan baru memakai harga baru.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Rp9.000 per kg · estimasi 3 hari'), findsOneWidget);
  });

  testWidgets('harga kosong atau di luar batas ditolak', (tester) async {
    final controller = await openSettings(tester);
    await tester.enterText(find.byKey(const Key('price_washOnly')), '500');
    await tester.enterText(find.byKey(const Key('price_ironOnly')), '');
    await tapVisible(tester, find.byKey(const Key('saveButton')));

    expect(find.text('Harga harus Rp1.000 - Rp100.000'), findsOneWidget);
    expect(find.text('Harga wajib diisi'), findsOneWidget);
    expect(controller.priceOf(LaundryService.washOnly), 5000);
  });

  testWidgets('kembalikan harga bawaan', (tester) async {
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('price_regular')), '9000');
    await tapVisible(tester, find.text('Kembalikan harga bawaan'));
    expect(fieldText(tester, 'price_regular'), '7000');
  });

  testWidgets('pilihan tema langsung dipakai', (tester) async {
    await openSettings(tester);
    ThemeMode appMode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

    await tapVisible(tester, find.text('Gelap'));
    expect(appMode(), ThemeMode.dark);
    await tapVisible(tester, find.text('Terang'));
    expect(appMode(), ThemeMode.light);
    await tapVisible(tester, find.text('Otomatis'));
    expect(appMode(), themeController.mode);
  });
}

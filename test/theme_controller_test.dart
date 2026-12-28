import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laundry_antar_jemput/controllers/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('mode otomatis: gelap pukul 18.00 sampai 05.59', () {
    bool night(int h, int m) =>
        ThemeController.isNight(DateTime(2026, 12, 28, h, m));
    expect(night(17, 59), isFalse);
    expect(night(18, 0), isTrue);
    expect(night(23, 30), isTrue);
    expect(night(5, 59), isTrue);
    expect(night(6, 0), isFalse);
  });

  test('terang dan gelap bersifat tetap', () async {
    final c = ThemeController();
    await c.setChoice(ThemeChoice.light);
    expect(c.mode, ThemeMode.light);
    await c.setChoice(ThemeChoice.dark);
    expect(c.mode, ThemeMode.dark);
  });

  test('pilihan tema tersimpan', () async {
    await ThemeController().setChoice(ThemeChoice.dark);
    final reloaded = ThemeController();
    expect(reloaded.choice, ThemeChoice.auto);
    await reloaded.load();
    expect(reloaded.choice, ThemeChoice.dark);
  });
}

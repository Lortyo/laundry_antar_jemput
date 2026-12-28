import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemeChoice { light, dark, auto }

class ThemeController extends ChangeNotifier {
  static const _key = 'theme_mode';
  ThemeChoice _choice = ThemeChoice.auto;

  ThemeChoice get choice => _choice;

  static bool isNight(DateTime time) => time.hour >= 18 || time.hour < 6;

  ThemeMode get mode => switch (_choice) {
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
    ThemeChoice.auto =>
      isNight(DateTime.now()) ? ThemeMode.dark : ThemeMode.light,
  };

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _choice =
        ThemeChoice.values.asNameMap()[prefs.getString(_key)] ??
        ThemeChoice.auto;
    notifyListeners();
  }

  Future<void> setChoice(ThemeChoice choice) async {
    _choice = choice;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, choice.name);
  }
}

final themeController = ThemeController();

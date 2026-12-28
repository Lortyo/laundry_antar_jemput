import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'controllers/laundry_controller.dart';
import 'controllers/theme_controller.dart';
import 'pages/home_page.dart';
import 'services/laundry_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await themeController.load();
  final controller = LaundryController(LaundryStorage())..load();
  runApp(LaundryApp(controller: controller));
}

class LaundryApp extends StatefulWidget {
  const LaundryApp({super.key, required this.controller});

  final LaundryController controller;

  @override
  State<LaundryApp> createState() => _LaundryAppState();
}

class _LaundryAppState extends State<LaundryApp> {
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;
  ThemeMode? _mode;

  @override
  void initState() {
    super.initState();
    // Untuk mode otomatis: cek tiap menit dan saat aplikasi dibuka lagi.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  void _refresh() {
    if (themeController.mode != _mode) setState(() {});
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00897B),
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        _mode = themeController.mode;
        return MaterialApp(
          title: 'Laundry Antar Jemput',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: _mode,
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // Time picker selalu format 24 jam.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
          home: HomePage(controller: widget.controller),
        );
      },
    );
  }
}

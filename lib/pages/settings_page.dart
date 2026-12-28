import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/laundry_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/laundry_order.dart';
import '../utils/laundry_calculator.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final LaundryController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late final Map<LaundryService, TextEditingController> _fields = {
    for (final s in LaundryService.values)
      s: TextEditingController(text: widget.controller.priceOf(s).toString()),
  };

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _resetPrices() {
    for (final entry in _fields.entries) {
      entry.value.text = entry.key.defaultPrice.toString();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.controller.updatePrices({
      for (final e in _fields.entries) e.key: int.parse(e.value.text),
    });
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Tampilan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: themeController,
              builder: (context, _) => SegmentedButton<ThemeChoice>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeChoice.light,
                    label: Text('Terang'),
                  ),
                  ButtonSegment(value: ThemeChoice.dark, label: Text('Gelap')),
                  ButtonSegment(
                    value: ThemeChoice.auto,
                    label: Text('Otomatis'),
                  ),
                ],
                selected: {themeController.choice},
                onSelectionChanged: (value) =>
                    themeController.setChoice(value.first),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Otomatis: gelap pukul 18.00 - 06.00. '
              'Tema langsung berubah tanpa menekan Simpan.',
              style: theme.textTheme.bodySmall,
            ),
            const Divider(height: 32),
            Text('Harga Layanan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Harga baru hanya berlaku untuk pesanan berikutnya.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final s in LaundryService.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  key: Key('price_${s.name}'),
                  controller: _fields[s],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: '${s.label} (${s.days} hari)',
                    prefixText: 'Rp ',
                    suffixText: '/kg',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return 'Harga wajib diisi';
                    final value = int.tryParse(text);
                    if (value == null || !isValidPrice(value)) {
                      return 'Harga harus ${formatRupiah(minPricePerKg)} - '
                          '${formatRupiah(maxPricePerKg)}';
                    }
                    return null;
                  },
                ),
              ),
            Text(
              'Ongkos antar-jemput ${formatRupiah(deliveryFeeRp)}, '
              'gratis mulai ${formatKg(freeDeliveryMinKg)}.',
              style: theme.textTheme.bodySmall,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _resetPrices,
                child: const Text('Kembalikan harga bawaan'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _save,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

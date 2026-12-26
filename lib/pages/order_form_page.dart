import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/laundry_controller.dart';
import '../models/laundry_order.dart';
import '../utils/date_text.dart';
import '../utils/laundry_calculator.dart';

/// Form pesanan baru, atau mengubah pesanan kalau [order] diisi.
class OrderFormPage extends StatefulWidget {
  const OrderFormPage({super.key, required this.controller, this.order});

  final LaundryController controller;
  final LaundryOrder? order;

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _weight;
  late final TextEditingController _note;
  late LaundryService _service;
  late DateTime _pickup;
  late DateTime _delivery;

  /// True kalau jadwal antar diatur sendiri, jadi tidak ikut estimasi.
  bool _deliveryManual = false;
  bool _saving = false;

  bool get _editing => widget.order != null;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    _name = TextEditingController(text: order?.customerName ?? '');
    _phone = TextEditingController(text: order?.phone ?? '');
    _address = TextEditingController(text: order?.address ?? '');
    _weight = TextEditingController(
      text: order == null ? '' : _plain(order.weightKg),
    );
    _note = TextEditingController(text: order?.note ?? '');
    _service = order?.service ?? LaundryService.regular;
    if (order != null) {
      _pickup = order.pickupAt;
      _delivery = order.deliveryAt;
      _deliveryManual = true;
    } else {
      final now = DateTime.now();
      _pickup = DateTime(now.year, now.month, now.day, now.hour + 1);
      _delivery = estimateDelivery(_pickup, _service);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _weight.dispose();
    _note.dispose();
    super.dispose();
  }

  String _plain(double kg) => kg == kg.roundToDouble()
      ? kg.toInt().toString()
      : kg.toString().replaceAll('.', ',');

  double? get _weightValue =>
      double.tryParse(_weight.text.trim().replaceAll(',', '.'));

  /// Pesanan lama yang layanannya tidak diganti tetap memakai harga lamanya.
  int get _pricePerKg {
    final order = widget.order;
    if (order != null && order.service == _service) return order.pricePerKg;
    return widget.controller.priceOf(_service);
  }

  void _syncEstimate() {
    if (!_deliveryManual) _delivery = estimateDelivery(_pickup, _service);
  }

  void _apply({required bool pickup, required DateTime value}) {
    setState(() {
      if (pickup) {
        _pickup = value;
        _syncEstimate();
      } else {
        _delivery = value;
        _deliveryManual = true;
      }
    });
  }

  Future<void> _pickDate({required bool pickup}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = pickup ? _pickup : _delivery;
    final first = pickup
        ? (_editing ? DateTime(2020) : today)
        : DateUtils.dateOnly(_pickup);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? first : current,
      firstDate: first,
      lastDate: DateTime(today.year + 2),
    );
    if (picked == null || !mounted) return;
    _apply(
      pickup: pickup,
      value: DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      ),
    );
  }

  Future<void> _pickTime({required bool pickup}) async {
    final current = pickup ? _pickup : _delivery;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null || !mounted) return;
    _apply(
      pickup: pickup,
      value: DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    if (!isValidSchedule(_pickup, _delivery)) return;
    setState(() => _saving = true);

    final weight = _weightValue!;
    final existing = widget.order;
    if (existing == null) {
      await widget.controller.add(
        customerName: _name.text,
        phone: _phone.text,
        address: _address.text,
        service: _service,
        weightKg: weight,
        pickupAt: _pickup,
        deliveryAt: _delivery,
        note: _note.text,
      );
    } else {
      await widget.controller.edit(
        existing.id,
        customerName: _name.text,
        phone: _phone.text,
        address: _address.text,
        service: _service,
        weightKg: weight,
        pickupAt: _pickup,
        deliveryAt: _delivery,
        note: _note.text,
      );
    }
    if (mounted) Navigator.pop(context, true);
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = bold ? Theme.of(context).textTheme.titleMedium : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _scheduleCard({
    required String title,
    required IconData icon,
    required bool pickup,
  }) {
    final value = pickup ? _pickup : _delivery;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(pickup: pickup),
                    icon: const Icon(Icons.event),
                    label: Text(formatDate(value)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(pickup: pickup),
                    icon: Icon(icon),
                    label: Text(formatTime(value)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weight = _weightValue;
    final validWeight = weight != null && isValidWeight(weight);
    final scheduleOk = isValidSchedule(_pickup, _delivery);
    final estimate = estimateDelivery(_pickup, _service);

    final subtotal = validWeight ? subtotalFor(weight, _pricePerKg) : 0;
    final fee = validWeight ? deliveryFeeFor(weight) : 0;

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Ubah Pesanan' : 'Order Baru')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('nameField'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama pelanggan',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('phoneField'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. HP',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final text = (v ?? '').replaceAll(' ', '');
                if (text.isEmpty) return 'No. HP wajib diisi';
                if (!RegExp(r'^\+?\d{9,15}$').hasMatch(text)) {
                  return 'No. HP tidak valid (9-15 angka)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('addressField'),
              controller: _address,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Alamat jemput dan antar',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Alamat wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            Text('Layanan', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final s in LaundryService.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: s == _service,
                    onSelected: (_) => setState(() {
                      _service = s;
                      _syncEstimate();
                    }),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${formatRupiah(_pricePerKg)} per kg · '
                'estimasi ${_service.days} hari',
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('weightField'),
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Berat estimasi',
                suffixText: 'kg',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Berat wajib diisi';
                final value = _weightValue;
                if (value == null) return 'Berat tidak valid';
                if (!isValidWeight(value)) return 'Berat minimal 1 kg';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _scheduleCard(
              title: 'Jadwal jemput',
              icon: Icons.schedule,
              pickup: true,
            ),
            _scheduleCard(
              title: 'Jadwal antar',
              icon: Icons.schedule,
              pickup: false,
            ),
            if (!scheduleOk)
              Text(
                'Jadwal antar harus setelah jadwal jemput',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (_delivery != estimate)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() {
                    _deliveryManual = false;
                    _syncEstimate();
                  }),
                  child: Text('Pakai estimasi: ${formatDateTime(estimate)}'),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('noteField'),
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Rincian Harga', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _row(
                      validWeight
                          ? '${_service.label} '
                                '(${formatKg(weight)} × ${formatRupiah(_pricePerKg)})'
                          : _service.label,
                      validWeight ? formatRupiah(subtotal) : '-',
                    ),
                    _row(
                      'Ongkos antar-jemput',
                      !validWeight
                          ? '-'
                          : fee == 0
                          ? 'Gratis'
                          : formatRupiah(fee),
                    ),
                    const Divider(),
                    _row(
                      'Total',
                      validWeight ? formatRupiah(subtotal + fee) : '-',
                      bold: true,
                    ),
                    Text(
                      'Gratis ongkos mulai ${formatKg(freeDeliveryMinKg)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _saving ? null : _save,
              child: Text(_editing ? 'Simpan Perubahan' : 'Simpan Pesanan'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }
}

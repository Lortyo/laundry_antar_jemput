import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';
import '../models/laundry_order.dart';
import '../utils/date_text.dart';
import '../utils/laundry_calculator.dart';
import '../widgets/status_chip.dart';
import 'order_form_page.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final LaundryController controller;
  final String orderId;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _toast(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _advance(BuildContext context, LaundryOrder order) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await controller.advance(order.id)) {
      _toast(messenger, 'Status: ${controller.byId(order.id)!.status.label}');
    }
  }

  Future<void> _cancel(BuildContext context, LaundryOrder order) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      title: 'Batalkan pesanan?',
      message: 'Pesanan ${order.customerName} akan dibatalkan.',
      action: 'Ya, batalkan',
    );
    if (ok && await controller.cancel(order.id)) {
      _toast(messenger, 'Pesanan dibatalkan');
    }
  }

  Future<void> _edit(BuildContext context, LaundryOrder order) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OrderFormPage(controller: controller, order: order),
      ),
    );
    if (saved == true) _toast(messenger, 'Pesanan diperbarui');
  }

  Future<void> _delete(BuildContext context, LaundryOrder order) async {
    final navigator = Navigator.of(context);
    final ok = await _confirm(
      context,
      title: 'Hapus pesanan?',
      message:
          'Pesanan ${order.customerName} akan dihapus '
          'dan tidak bisa dikembalikan.',
      action: 'Hapus',
    );
    if (ok) {
      await controller.remove(order.id);
      navigator.pop();
    }
  }

  Widget _progress(BuildContext context, OrderStatus status) {
    final scheme = Theme.of(context).colorScheme;
    if (status == OrderStatus.cancelled) {
      return Card(
        color: scheme.errorContainer,
        child: ListTile(
          leading: Icon(Icons.cancel, color: scheme.onErrorContainer),
          title: Text(
            'Pesanan dibatalkan',
            style: TextStyle(color: scheme.onErrorContainer),
          ),
        ),
      );
    }
    final steps = OrderStatus.values
        .where((s) => s != OrderStatus.cancelled)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progres', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final step in steps)
              Builder(
                builder: (context) {
                  final passed =
                      step.index < status.index || status == OrderStatus.done;
                  final current = step == status && status != OrderStatus.done;
                  final active = passed || current;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          passed
                              ? Icons.check_circle
                              : current
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: active ? scheme.primary : scheme.outline,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          step.label,
                          style: TextStyle(
                            fontWeight: current ? FontWeight.bold : null,
                            color: active ? null : scheme.outline,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String label, String value) => ListTile(
    dense: true,
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(value),
  );

  Widget _priceRow(String label, String value, {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final order = controller.byId(orderId);
        if (order == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Pesanan tidak ditemukan')),
          );
        }
        final next = order.status.next;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Pesanan'),
            actions: [
              if (order.status.isActive)
                IconButton(
                  tooltip: 'Ubah',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(context, order),
                ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, order),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.customerName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  StatusChip(order.status),
                ],
              ),
              const SizedBox(height: 12),
              _progress(context, order.status),
              Card(
                child: Column(
                  children: [
                    _info(Icons.phone, 'No. HP', order.phone),
                    _info(Icons.location_on, 'Alamat', order.address),
                    _info(
                      Icons.local_laundry_service,
                      'Layanan',
                      '${order.service.label} · '
                          '${formatKg(order.weightKg)}',
                    ),
                    _info(
                      Icons.schedule,
                      'Jemput',
                      formatDateTime(order.pickupAt),
                    ),
                    _info(
                      Icons.local_shipping,
                      'Antar',
                      formatDateTime(order.deliveryAt),
                    ),
                    if (order.note.isNotEmpty)
                      _info(Icons.notes, 'Catatan', order.note),
                  ],
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _priceRow(
                        '${formatKg(order.weightKg)} × '
                        '${formatRupiah(order.pricePerKg)}',
                        formatRupiah(order.subtotal),
                      ),
                      _priceRow(
                        'Ongkos antar-jemput',
                        order.deliveryFee == 0
                            ? 'Gratis'
                            : formatRupiah(order.deliveryFee),
                      ),
                      const Divider(),
                      _priceRow('Total', formatRupiah(order.total), bold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (next != null)
                FilledButton.icon(
                  key: const Key('advanceButton'),
                  onPressed: () => _advance(context, order),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text('Ubah status ke ${next.label}'),
                ),
              if (canCancel(order.status))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton(
                    key: const Key('cancelButton'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                    ),
                    onPressed: () => _cancel(context, order),
                    child: const Text('Batalkan Pesanan'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

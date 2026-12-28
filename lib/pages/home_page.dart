import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';
import '../widgets/order_tile.dart';
import '../widgets/summary_card.dart';
import 'order_detail_page.dart';
import 'order_form_page.dart';
import 'orders_page.dart';
import 'schedule_page.dart';
import 'settings_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final LaundryController controller;

  static const _maxActive = 5;

  Future<void> _openForm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderFormPage(controller: controller)),
    );
    if (saved == true) {
      messenger.showSnackBar(const SnackBar(content: Text('Pesanan disimpan')));
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _openSettings(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SettingsPage(controller: controller)),
    );
    if (saved == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Pengaturan disimpan')),
      );
    }
  }

  Widget _empty(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_laundry_service,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 12),
          const Text('Belum ada pesanan'),
          const SizedBox(height: 4),
          Text(
            'Ketuk + untuk membuat pesanan pertama',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    // Jadwal antar terdekat di atas.
    final active = [...controller.activeOrders]
      ..sort((a, b) => a.deliveryAt.compareTo(b.deliveryAt));
    final shown = active.take(_maxActive).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        SummaryCard(orders: controller.orders),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => _open(context, OrdersPage(controller: controller)),
          icon: const Icon(Icons.list_alt),
          label: const Text('Lihat Semua Pesanan'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () => _open(context, SchedulePage(controller: controller)),
          icon: const Icon(Icons.calendar_month),
          label: const Text('Jadwal Antar-Jemput'),
        ),
        const SizedBox(height: 20),
        Text('Pesanan Aktif', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Tidak ada pesanan aktif'),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final order in shown)
                  OrderTile(
                    order: order,
                    onTap: () => _open(
                      context,
                      OrderDetailPage(
                        controller: controller,
                        orderId: order.id,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (active.length > _maxActive)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '+ ${active.length - _maxActive} pesanan aktif lainnya',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Laundry Antar Jemput'),
          actions: [
            IconButton(
              tooltip: 'Pengaturan',
              icon: const Icon(Icons.settings),
              onPressed: controller.loading
                  ? null
                  : () => _openSettings(context),
            ),
          ],
        ),
        body: controller.loading
            ? const Center(child: CircularProgressIndicator())
            : controller.orders.isEmpty
            ? _empty(context)
            : _content(context),
        floatingActionButton: FloatingActionButton(
          onPressed: controller.loading ? null : () => _openForm(context),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

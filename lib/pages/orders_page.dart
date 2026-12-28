import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';
import '../models/laundry_order.dart';
import '../widgets/order_tile.dart';
import 'order_detail_page.dart';

typedef _Filter = ({String label, bool Function(LaundryOrder) test});

final List<_Filter> _filters = [
  (label: 'Semua', test: (LaundryOrder o) => true),
  (label: 'Aktif', test: (LaundryOrder o) => o.status.isActive),
  for (final s in OrderStatus.values)
    (label: s.label, test: (LaundryOrder o) => o.status == s),
];

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.controller});

  final LaundryController controller;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  int _selected = 0;

  void _openDetail(LaundryOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderDetailPage(controller: widget.controller, orderId: order.id),
      ),
    );
  }

  Future<void> _delete(LaundryOrder order) async {
    final messenger = ScaffoldMessenger.of(context);
    final index = await widget.controller.remove(order.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Pesanan ${order.customerName} dihapus'),
          action: SnackBarAction(
            label: 'Batalkan',
            onPressed: () => widget.controller.restore(order, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pesanan')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final all = widget.controller.orders;
          final orders = all.where(_filters[_selected].test).toList();
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < _filters.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('filter_${_filters[i].label}'),
                          label: Text(_filters[i].label),
                          selected: i == _selected,
                          onSelected: (_) => setState(() => _selected = i),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: orders.isEmpty
                    ? Center(
                        child: Text(
                          all.isEmpty
                              ? 'Belum ada pesanan'
                              : 'Tidak ada pesanan di filter ini',
                        ),
                      )
                    : ListView.separated(
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return Dismissible(
                            key: ValueKey(order.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: scheme.errorContainer,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Icon(
                                Icons.delete,
                                color: scheme.onErrorContainer,
                              ),
                            ),
                            onDismissed: (_) => _delete(order),
                            child: OrderTile(
                              order: order,
                              onTap: () => _openDetail(order),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';
import '../models/laundry_order.dart';
import '../utils/date_text.dart';
import '../utils/laundry_calculator.dart';
import '../widgets/status_chip.dart';
import 'order_detail_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.controller});

  final LaundryController controller;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late DateTime _day = DateUtils.dateOnly(DateTime.now());

  bool get _isToday => DateUtils.isSameDay(_day, DateTime.now());

  void _move(int days) =>
      setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) setState(() => _day = picked);
  }

  void _openDetail(LaundryOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderDetailPage(controller: widget.controller, orderId: order.id),
      ),
    );
  }

  Widget _tile(LaundryOrder order, DateTime time, {required bool delivery}) {
    final overdue = delivery && isOverdue(order, DateTime.now());
    return ListTile(
      onTap: () => _openDetail(order),
      leading: Text(
        formatTime(time),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      title: Text(order.customerName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.address, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (overdue)
            Text(
              'Terlambat',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      trailing: StatusChip(order.status),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<LaundryOrder> orders,
    required bool delivery,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Text(
                '$title (${orders.length})',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
        if (orders.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Tidak ada',
              style: TextStyle(color: theme.colorScheme.outline),
            ),
          ),
        for (final order in orders)
          _tile(
            order,
            delivery ? order.deliveryAt : order.pickupAt,
            delivery: delivery,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Antar-Jemput')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final orders = widget.controller.orders;
          final deliveries = deliveriesOn(orders, _day);
          final pickups = pickupsOn(orders, _day);
          return Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Hari sebelumnya',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _move(-1),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: _pickDay,
                      child: Text(
                        formatDate(_day),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hari berikutnya',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _move(1),
                  ),
                ],
              ),
              if (!_isToday)
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _day = DateUtils.dateOnly(DateTime.now())),
                  icon: const Icon(Icons.today),
                  label: const Text('Hari ini'),
                ),
              Expanded(
                child: deliveries.isEmpty && pickups.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada jadwal antar atau jemput di tanggal ini',
                        ),
                      )
                    : ListView(
                        children: [
                          _section(
                            title: 'Antar',
                            icon: Icons.local_shipping,
                            orders: deliveries,
                            delivery: true,
                          ),
                          _section(
                            title: 'Jemput',
                            icon: Icons.inventory_2,
                            orders: pickups,
                            delivery: false,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

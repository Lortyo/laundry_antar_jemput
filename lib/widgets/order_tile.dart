import 'package:flutter/material.dart';

import '../../models/laundry_order.dart';
import '../../utils/date_text.dart';
import '../../utils/laundry_calculator.dart';
import 'status_chip.dart';

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap});

  final LaundryOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      isThreeLine: true,
      title: Text(order.customerName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${order.service.label} · ${formatKg(order.weightKg)}'),
          Text('Antar ${formatDateTime(order.deliveryAt)}'),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          StatusChip(order.status),
          const SizedBox(height: 4),
          Text(formatRupiah(order.total)),
        ],
      ),
    );
  }
}

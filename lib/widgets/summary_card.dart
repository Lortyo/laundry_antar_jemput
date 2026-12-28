import 'package:flutter/material.dart';

import '../models/laundry_order.dart';
import '../utils/laundry_calculator.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.orders});

  final List<LaundryOrder> orders;

  Widget _stat(
    BuildContext context, {
    required Key key,
    required String label,
    required int value,
    bool alert = false,
  }) {
    final theme = Theme.of(context);
    return Column(
      key: key,
      children: [
        Text(
          '$value',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: alert ? theme.colorScheme.error : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = summarize(orders, DateTime.now());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ringkasan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _stat(
                    context,
                    key: const Key('stat_active'),
                    label: 'Aktif',
                    value: s.active,
                  ),
                ),
                Expanded(
                  child: _stat(
                    context,
                    key: const Key('stat_pickups'),
                    label: 'Jemput hari ini',
                    value: s.pickupsToday,
                  ),
                ),
                Expanded(
                  child: _stat(
                    context,
                    key: const Key('stat_deliveries'),
                    label: 'Antar hari ini',
                    value: s.deliveriesToday,
                  ),
                ),
                Expanded(
                  child: _stat(
                    context,
                    key: const Key('stat_overdue'),
                    label: 'Terlambat',
                    value: s.overdue,
                    alert: s.overdue > 0,
                  ),
                ),
              ],
            ),
            if (s.overdue > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '⚠️ Ada ${s.overdue} pesanan yang melewati jadwal antar',
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

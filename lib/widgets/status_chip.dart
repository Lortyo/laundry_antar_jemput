import 'package:flutter/material.dart';

import '../../models/laundry_order.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      OrderStatus.waitingPickup => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      OrderStatus.pickedUp || OrderStatus.washing || OrderStatus.ironing => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      OrderStatus.readyToDeliver || OrderStatus.delivering => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      OrderStatus.done => (scheme.primary, scheme.onPrimary),
      OrderStatus.cancelled => (scheme.errorContainer, scheme.onErrorContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';
import 'order_form_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final LaundryController controller;

  Future<void> _openForm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderFormPage(controller: controller)),
    );
    if (saved == true) {
      messenger.showSnackBar(const SnackBar(content: Text('Pesanan disimpan')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Laundry Antar Jemput')),
        body: Center(
          child: controller.loading
              ? const CircularProgressIndicator()
              : Text(
                  controller.orders.isEmpty
                      ? 'Belum ada pesanan'
                      : '${controller.activeOrders.length} pesanan aktif '
                            'dari ${controller.orders.length}',
                ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: controller.loading ? null : () => _openForm(context),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

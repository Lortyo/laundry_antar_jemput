import 'package:flutter/material.dart';

import '../controllers/laundry_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final LaundryController controller;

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
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

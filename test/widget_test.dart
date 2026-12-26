import 'package:flutter_test/flutter_test.dart';
import 'package:laundry_antar_jemput/controllers/laundry_controller.dart';
import 'package:laundry_antar_jemput/main.dart';
import 'package:laundry_antar_jemput/services/laundry_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home menampilkan judul dan keadaan kosong', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = LaundryController(LaundryStorage());
    await controller.load();
    await tester.pumpWidget(LaundryApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Laundry Antar Jemput'), findsOneWidget);
    expect(find.text('Belum ada pesanan'), findsOneWidget);
  });
}

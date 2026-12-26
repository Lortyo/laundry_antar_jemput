import 'package:flutter_test/flutter_test.dart';
import 'package:laundry_antar_jemput/main.dart';

void main() {
  testWidgets('Home menampilkan judul', (tester) async {
    await tester.pumpWidget(const LaundryApp());
    await tester.pumpAndSettle();
    expect(find.text('Laundry Antar Jemput'), findsOneWidget);
  });
}

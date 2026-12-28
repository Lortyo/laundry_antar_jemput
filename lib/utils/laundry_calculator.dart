import '../models/laundry_order.dart';

const minWeightKg = 1.0;
const freeDeliveryMinKg = 5.0;
const deliveryFeeRp = 5000;

bool isValidWeight(double weightKg) => weightKg >= minWeightKg;

/// Gratis ongkos kalau berat 5 kg ke atas.
int deliveryFeeFor(double weightKg) =>
    weightKg >= freeDeliveryMinKg ? 0 : deliveryFeeRp;

int subtotalFor(double weightKg, int pricePerKg) =>
    (weightKg * pricePerKg).round();

/// Estimasi antar: waktu jemput ditambah lama layanan (jam sama).
DateTime estimateDelivery(DateTime pickupAt, LaundryService service) =>
    DateTime(
      pickupAt.year,
      pickupAt.month,
      pickupAt.day + service.days,
      pickupAt.hour,
      pickupAt.minute,
    );

bool isValidSchedule(DateTime pickupAt, DateTime deliveryAt) =>
    deliveryAt.isAfter(pickupAt);

/// Pesanan hanya bisa dibatalkan sebelum mulai dicuci.
bool canCancel(OrderStatus status) =>
    status == OrderStatus.waitingPickup || status == OrderStatus.pickedUp;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Jadwal antar pada [day], terurut dari yang paling pagi.
/// Pesanan yang dibatalkan tidak ikut.
List<LaundryOrder> deliveriesOn(List<LaundryOrder> orders, DateTime day) =>
    orders
        .where(
          (o) =>
              o.status != OrderStatus.cancelled && _sameDay(o.deliveryAt, day),
        )
        .toList()
      ..sort((a, b) => a.deliveryAt.compareTo(b.deliveryAt));

/// Jadwal jemput pada [day], terurut dari yang paling pagi.
List<LaundryOrder> pickupsOn(List<LaundryOrder> orders, DateTime day) =>
    orders
        .where(
          (o) => o.status != OrderStatus.cancelled && _sameDay(o.pickupAt, day),
        )
        .toList()
      ..sort((a, b) => a.pickupAt.compareTo(b.pickupAt));

/// Contoh: 1250000 menjadi "Rp1.250.000".
String formatRupiah(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}Rp$buffer';
}

/// Contoh: 3 menjadi "3 kg", 2.5 menjadi "2,5 kg".
String formatKg(double kg) => kg == kg.roundToDouble()
    ? '${kg.toInt()} kg'
    : '${kg.toString().replaceAll('.', ',')} kg';

/// Terlambat: masih berjalan, tapi jadwal antarnya sudah lewat.
bool isOverdue(LaundryOrder order, DateTime now) =>
    order.status.isActive && order.deliveryAt.isBefore(now);

/// Angka-angka untuk kartu ringkasan di Home.
({int active, int pickupsToday, int deliveriesToday, int overdue}) summarize(
  List<LaundryOrder> orders,
  DateTime now,
) => (
  active: orders.where((o) => o.status.isActive).length,
  pickupsToday: pickupsOn(orders, now).length,
  deliveriesToday: deliveriesOn(orders, now).length,
  overdue: orders.where((o) => isOverdue(o, now)).length,
);

const minPricePerKg = 1000;
const maxPricePerKg = 100000;

bool isValidPrice(int price) =>
    price >= minPricePerKg && price <= maxPricePerKg;

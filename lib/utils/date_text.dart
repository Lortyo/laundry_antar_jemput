import 'package:intl/intl.dart';

/// Contoh: Sab, 26 Des 2026
String formatDate(DateTime date) =>
    DateFormat('EEE, d MMM yyyy', 'id_ID').format(date);

/// Contoh: 09:30
String formatTime(DateTime date) => DateFormat('HH:mm').format(date);

/// Contoh: Sab, 26 Des 2026 · 09:30
String formatDateTime(DateTime date) =>
    '${formatDate(date)} · ${formatTime(date)}';

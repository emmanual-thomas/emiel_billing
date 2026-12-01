import 'package:intl/intl.dart';

class DateFormatter {
  static final DateFormat _displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _shortFormat = DateFormat('dd/MM/yyyy');

  static String format(DateTime date) => _displayFormat.format(date);

  static String formatIso(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return _displayFormat.format(parsed);
  }

  static String formatShort(DateTime date) => _shortFormat.format(date);
}

import 'package:decimal/decimal.dart';

/// Indian-style grouping: 12,34,567.80
String formatAmount(Decimal value, {bool rupee = false, bool signed = false}) {
  final negative = value < Decimal.zero;
  final parts = value.abs().toStringAsFixed(2).split('.');
  final prefix = negative ? '-' : (signed && value > Decimal.zero ? '+' : '');
  return '$prefix${rupee ? '₹' : ''}${groupIndian(parts[0])}.${parts[1]}';
}

String formatRupee(Decimal value, {bool signed = false}) =>
    formatAmount(value, rupee: true, signed: signed);

String formatPercent(Decimal value) {
  final prefix = value > Decimal.zero ? '+' : '';
  return '$prefix${value.toStringAsFixed(2)}%';
}

String formatQty(int qty) => groupIndian(qty.toString());

String groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

String formatTime(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

String formatDateTime(DateTime t) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]}, ${formatTime(t)}';
}

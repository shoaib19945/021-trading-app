import 'package:decimal/decimal.dart';

import '../core/format.dart';
import 'models/order.dart';

const int kMaxOrderQuantity = 100000;

class QuantityInput {
  const QuantityInput._(this.value, this.error);
  const QuantityInput.valid(int value) : this._(value, null);
  const QuantityInput.invalid(String error) : this._(null, error);

  final int? value;
  final String? error;

  bool get isValid => value != null;
}

final _wholeNumber = RegExp(r'^\d+$');

/// Parses raw text from the quantity field. We deliberately do not filter
/// keystrokes, so a pasted "-5" or "2.5" gets an explicit message instead of
/// being silently changed.
QuantityInput parseQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return const QuantityInput.invalid('Enter a quantity');
  if (text.startsWith('-')) return const QuantityInput.invalid('Quantity cannot be negative');
  if (text.contains('.') || text.contains(',')) {
    return const QuantityInput.invalid('Quantity must be a whole number');
  }
  if (!_wholeNumber.hasMatch(text)) return const QuantityInput.invalid('Enter a valid number');
  if (text.length > 7) {
    return QuantityInput.invalid('Max ${formatQty(kMaxOrderQuantity)} shares per order');
  }
  final qty = int.parse(text);
  if (qty == 0) return const QuantityInput.invalid('Quantity must be at least 1');
  if (qty > kMaxOrderQuantity) {
    return QuantityInput.invalid('Max ${formatQty(kMaxOrderQuantity)} shares per order');
  }
  return QuantityInput.valid(qty);
}

/// Checks funds/holdings. Returns an error message, or null if the order can go.
String? checkOrder({
  required OrderSide side,
  required int quantity,
  required Decimal price,
  required Decimal balance,
  required int heldQuantity,
}) {
  if (side == OrderSide.buy) {
    final value = price * Decimal.fromInt(quantity);
    if (value > balance) {
      return 'Insufficient funds. Need ${formatRupee(value - balance)} more';
    }
  } else {
    if (heldQuantity == 0) return "You don't hold any shares of this stock";
    if (quantity > heldQuantity) return 'You can sell at most ${formatQty(heldQuantity)} shares';
  }
  return null;
}

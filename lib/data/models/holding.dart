import 'package:decimal/decimal.dart';

import '../../core/money.dart';

/// A position. Cost basis is stored as the total amount invested rather than
/// an average price, so repeated buys never accumulate rounding error.
class Holding {
  const Holding({required this.symbol, required this.quantity, required this.invested});

  final String symbol;
  final int quantity;
  final Decimal invested;

  Decimal get avgPrice => divide(invested, Decimal.fromInt(quantity));

  Decimal currentValue(Decimal ltp) => ltp * Decimal.fromInt(quantity);

  Decimal pnl(Decimal ltp) => currentValue(ltp) - invested;

  Decimal pnlPercent(Decimal ltp) => percentOf(pnl(ltp), invested);

  Map<String, dynamic> toJson() =>
      {'symbol': symbol, 'quantity': quantity, 'invested': invested.toString()};

  factory Holding.fromJson(Map<String, dynamic> json) => Holding(
        symbol: json['symbol'] as String,
        quantity: json['quantity'] as int,
        invested: Decimal.parse(json['invested'] as String),
      );
}

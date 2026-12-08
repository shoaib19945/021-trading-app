import 'package:decimal/decimal.dart';

import '../../core/money.dart';

class Quote {
  Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.updatedAt,
  });

  final String symbol;
  final Decimal ltp;
  final Decimal prevClose;
  final DateTime updatedAt;

  late final Decimal change = ltp - prevClose;
  late final Decimal changePercent = percentOf(change, prevClose);

  int get sign => change.sign;
}

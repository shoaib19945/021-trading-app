import 'package:decimal/decimal.dart';

/// All money in the app is [Decimal]. Doubles never touch a price or a balance.
final Decimal hundred = Decimal.fromInt(100);

Decimal dec(String value) => Decimal.parse(value);

Decimal paiseToRupees(int paise) => (Decimal.fromInt(paise) / hundred).toDecimal();

/// Divides and rounds half-up to [scale] decimal places.
Decimal divide(Decimal a, Decimal b, {int scale = 2}) {
  if (b == Decimal.zero) return Decimal.zero;
  return (a / b).toDecimal(scaleOnInfinitePrecision: scale + 6).round(scale: scale);
}

/// Percentage of [part] relative to [base], rounded to 2 dp.
Decimal percentOf(Decimal part, Decimal base) => divide(part * hundred, base);

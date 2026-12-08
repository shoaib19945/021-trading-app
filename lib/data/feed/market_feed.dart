import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../models/quote.dart';
import '../stocks.dart';

/// Ticks per second, per stock, when the app starts.
const double kDefaultTicksPerSecond = 1;
const List<double> kTickRateOptions = [0.5, 1, 2, 5, 10, 20];

/// Mock exchange feed. The single source of prices for the whole app.
///
/// Each symbol has its own [ValueNotifier], so a widget that listens to one
/// symbol rebuilds only when that symbol ticks. Ticks are spread round-robin
/// across symbols on a single timer, so load stays even at high rates instead
/// of arriving in bursts.
class MarketFeed {
  MarketFeed({Random? random, double ticksPerSecond = kDefaultTicksPerSecond})
      : _random = random ?? Random(),
        rate = ValueNotifier(ticksPerSecond) {
    for (final stock in kStocks) {
      _paise[stock.symbol] = stock.basePaise;
      _notifiers[stock.symbol] = ValueNotifier(_buildQuote(stock.symbol));
    }
  }

  static const int _tickSizePaise = 5;
  static const double _volatilityPerTick = 0.00035;
  static const double _circuitLimit = 0.10;

  final Random _random;
  final Map<String, int> _paise = {};
  final Map<String, ValueNotifier<Quote>> _notifiers = {};

  final ValueNotifier<double> rate;
  final ValueNotifier<bool> running = ValueNotifier(false);

  /// Measured ticks/sec across all symbols, refreshed every second.
  final ValueNotifier<int> observedTicksPerSecond = ValueNotifier(0);

  Timer? _tickTimer;
  Timer? _meterTimer;
  int _ticksThisSecond = 0;
  int _cursor = 0;

  ValueListenable<Quote> watch(String symbol) => _notifierFor(symbol);

  Quote quoteOf(String symbol) => _notifierFor(symbol).value;

  void start() {
    if (running.value) return;
    running.value = true;
    _schedule();
    _meterTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      observedTicksPerSecond.value = _ticksThisSecond;
      _ticksThisSecond = 0;
    });
  }

  void stop() {
    _tickTimer?.cancel();
    _meterTimer?.cancel();
    _tickTimer = null;
    _meterTimer = null;
    running.value = false;
    observedTicksPerSecond.value = 0;
  }

  void setRate(double ticksPerSecond) {
    if (ticksPerSecond <= 0) throw ArgumentError.value(ticksPerSecond, 'ticksPerSecond');
    rate.value = ticksPerSecond;
    if (running.value) _schedule();
  }

  void dispose() {
    stop();
    for (final n in _notifiers.values) {
      n.dispose();
    }
    rate.dispose();
    running.dispose();
    observedTicksPerSecond.dispose();
  }

  void _schedule() {
    _tickTimer?.cancel();
    final micros = (1e6 / (rate.value * kStocks.length)).round();
    _tickTimer = Timer.periodic(Duration(microseconds: max(micros, 1000)), (_) => _onTimer());
  }

  void _onTimer() {
    // Timers below 1ms are not reliable, so at very high rates we tick more
    // than one symbol per callback to hit the requested throughput.
    final perCallback = max(1, (rate.value * kStocks.length / 1000).ceil());
    for (var i = 0; i < perCallback; i++) {
      tickSymbol(kStocks[_cursor].symbol);
      _cursor = (_cursor + 1) % kStocks.length;
    }
  }

  /// Applies one random-walk step to [symbol]. Exposed for tests.
  @visibleForTesting
  void tickSymbol(String symbol) {
    final base = kStockBySymbol[symbol]!.basePaise;
    final current = _paise[symbol]!;
    final sigmaTicks = current * _volatilityPerTick / _tickSizePaise;
    var steps = (_gaussian() * sigmaTicks).round();
    if (steps == 0) steps = _random.nextBool() ? 1 : -1;

    final lower = (base * (1 - _circuitLimit)).ceil();
    final upper = (base * (1 + _circuitLimit)).floor();
    var next = current + steps * _tickSizePaise;
    if (next < lower || next > upper) next = current - steps * _tickSizePaise;
    next = next.clamp(lower, upper);

    _paise[symbol] = next;
    _ticksThisSecond++;
    _notifiers[symbol]!.value = _buildQuote(symbol);
  }

  Quote _buildQuote(String symbol) => Quote(
        symbol: symbol,
        ltp: paiseToRupees(_paise[symbol]!),
        prevClose: paiseToRupees(kStockBySymbol[symbol]!.basePaise),
        updatedAt: DateTime.now(),
      );

  ValueNotifier<Quote> _notifierFor(String symbol) {
    final n = _notifiers[symbol];
    if (n == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol');
    return n;
  }

  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble();
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }
}

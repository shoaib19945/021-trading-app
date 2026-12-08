import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import 'models/holding.dart';
import 'models/order.dart';
import 'order_rules.dart';
import 'providers.dart';
import 'stocks.dart';

final Decimal kStartingBalance = Decimal.fromInt(1000000);

class PortfolioState {
  const PortfolioState({required this.balance, required this.holdings, required this.orders});

  final Decimal balance;
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;
}

class OrderRejected implements Exception {
  const OrderRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

class OrderResult {
  const OrderResult(this.order, this.balanceAfter);
  final Order order;
  final Decimal balanceAfter;
}

final portfolioProvider =
    NotifierProvider<PortfolioNotifier, PortfolioState>(PortfolioNotifier.new);

class PortfolioNotifier extends Notifier<PortfolioState> {
  static const _storageKey = 'portfolio.v1';

  @override
  PortfolioState build() {
    final raw = ref.read(prefsProvider).getString(_storageKey);
    if (raw == null) return _fresh();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final holdings = {
        for (final h in (json['holdings'] as List).map((e) => Holding.fromJson(e as Map<String, dynamic>)))
          if (isKnownSymbol(h.symbol) && h.quantity > 0) h.symbol: h,
      };
      return PortfolioState(
        balance: Decimal.parse(json['balance'] as String),
        holdings: holdings,
        orders: (json['orders'] as List).map((e) => Order.fromJson(e as Map<String, dynamic>)).toList(),
      );
    } catch (e) {
      debugPrint('Corrupt portfolio data, resetting: $e');
      return _fresh();
    }
  }

  PortfolioState _fresh() =>
      PortfolioState(balance: kStartingBalance, holdings: const {}, orders: const []);

  /// Executes a market order at the LTP at this exact moment.
  /// Throws [OrderRejected] if the order fails validation at that price.
  OrderResult placeOrder({required String symbol, required OrderSide side, required int quantity}) {
    if (!isKnownSymbol(symbol)) throw const OrderRejected('Unknown stock');
    if (quantity <= 0 || quantity > kMaxOrderQuantity) throw const OrderRejected('Invalid quantity');

    final price = ref.read(marketFeedProvider).quoteOf(symbol).ltp;
    final current = state;
    final error = checkOrder(
      side: side,
      quantity: quantity,
      price: price,
      balance: current.balance,
      heldQuantity: current.heldQuantity(symbol),
    );
    if (error != null) throw OrderRejected(error);

    final order = Order(
      id: 'ORD${DateTime.now().microsecondsSinceEpoch}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      placedAt: DateTime.now(),
    );

    final holdings = Map<String, Holding>.from(current.holdings);
    final existing = holdings[symbol];
    late Decimal balance;

    if (side == OrderSide.buy) {
      balance = current.balance - order.value;
      holdings[symbol] = Holding(
        symbol: symbol,
        quantity: (existing?.quantity ?? 0) + quantity,
        invested: (existing?.invested ?? Decimal.zero) + order.value,
      );
    } else {
      balance = current.balance + order.value;
      final remaining = existing!.quantity - quantity;
      if (remaining == 0) {
        holdings.remove(symbol);
      } else {
        // Selling releases cost basis in proportion; the average price stays the same.
        final invested = divide(existing.invested * Decimal.fromInt(remaining), Decimal.fromInt(existing.quantity));
        holdings[symbol] = Holding(symbol: symbol, quantity: remaining, invested: invested);
      }
    }

    _set(PortfolioState(balance: balance, holdings: holdings, orders: [order, ...current.orders]));
    return OrderResult(order, balance);
  }

  void reset() => _set(_fresh());

  void _set(PortfolioState next) {
    state = next;
    ref.read(prefsProvider).setString(
          _storageKey,
          jsonEncode({
            'balance': next.balance.toString(),
            'holdings': next.holdings.values.map((h) => h.toJson()).toList(),
            'orders': next.orders.map((o) => o.toJson()).toList(),
          }),
        );
  }
}

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/data/models/order.dart';
import 'package:trading_app/data/portfolio_repository.dart';
import 'package:trading_app/data/providers.dart';
import 'package:trading_app/data/watchlist_repository.dart';

Future<ProviderContainer> makeContainer([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  c.read(marketFeedProvider).stop(); // deterministic: prices only move when we say so
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('portfolio', () {
    test('buy deducts qty x LTP and creates holding; second buy averages', () async {
      final c = await makeContainer();
      final feed = c.read(marketFeedProvider);
      final p = c.read(portfolioProvider.notifier);

      final price1 = feed.quoteOf('INFY').ltp;
      p.placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 3);
      feed.tickSymbol('INFY');
      final price2 = feed.quoteOf('INFY').ltp;
      p.placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 2);

      final s = c.read(portfolioProvider);
      final spent = price1 * Decimal.fromInt(3) + price2 * Decimal.fromInt(2);
      expect(s.balance, kStartingBalance - spent);
      expect(s.holdings['INFY']!.quantity, 5);
      expect(s.holdings['INFY']!.invested, spent);
      expect(s.orders.length, 2);
    });

    test('sell more than held is rejected; selling all removes holding', () async {
      final c = await makeContainer();
      final p = c.read(portfolioProvider.notifier);
      p.placeOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 4);
      expect(() => p.placeOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 5), throwsA(isA<OrderRejected>()));
      p.placeOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 4);
      expect(c.read(portfolioProvider).holdings.containsKey('SBIN'), isFalse);
    });

    test('partial sell keeps average price', () async {
      final c = await makeContainer();
      final p = c.read(portfolioProvider.notifier);
      p.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
      final avg = c.read(portfolioProvider).holdings['TCS']!.avgPrice;
      p.placeOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 3);
      final h = c.read(portfolioProvider).holdings['TCS']!;
      expect(h.quantity, 7);
      expect(h.avgPrice, avg);
    });

    test('buy above balance is rejected and state unchanged', () async {
      final c = await makeContainer();
      final p = c.read(portfolioProvider.notifier);
      expect(() => p.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 100000), throwsA(isA<OrderRejected>()));
      expect(c.read(portfolioProvider).balance, kStartingBalance);
      expect(c.read(portfolioProvider).orders, isEmpty);
    });

    test('state survives a restart', () async {
      final c = await makeContainer();
      c.read(portfolioProvider.notifier).placeOrder(symbol: 'LT', side: OrderSide.buy, quantity: 2);
      final before = c.read(portfolioProvider);
      final prefs = c.read(prefsProvider);

      final c2 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(c2.dispose);
      final after = c2.read(portfolioProvider);
      expect(after.balance, before.balance);
      expect(after.holdings['LT']!.quantity, 2);
      expect(after.orders.single.id, before.orders.single.id);
    });

    test('corrupt storage falls back to fresh account', () async {
      final c = await makeContainer({'portfolio.v1': '{not json'});
      expect(c.read(portfolioProvider).balance, kStartingBalance);
    });
  });

  group('watchlists', () {
    test('create, add, move, remove, persist', () async {
      final c = await makeContainer();
      final n = c.read(watchlistsProvider.notifier);
      final id = n.create('Banks');
      n.addSymbol(id, 'HDFCBANK');
      n.addSymbol(id, 'ICICIBANK');
      n.addSymbol(id, 'AXISBANK');
      n.addSymbol(id, 'AXISBANK'); // duplicate ignored
      n.addSymbol(id, 'FAKE'); // unknown ignored
      n.move(id, 0, 2);
      n.removeSymbol(id, 'ICICIBANK');

      final c2 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(c.read(prefsProvider))]);
      addTearDown(c2.dispose);
      final restored = c2.read(watchlistsProvider).firstWhere((w) => w.id == id);
      expect(restored.symbols, ['AXISBANK', 'HDFCBANK']);
    });

    test('name validation', () async {
      final c = await makeContainer();
      final n = c.read(watchlistsProvider.notifier);
      expect(n.validateName('  '), isNotNull);
      expect(n.validateName('watchlist 1'), isNotNull); // clashes with default, case-insensitive
      expect(n.validateName('Tech'), isNull);
    });
  });
}

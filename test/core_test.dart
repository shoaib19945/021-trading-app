import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/format.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/feed/market_feed.dart';
import 'package:trading_app/data/models/order.dart';
import 'package:trading_app/data/order_rules.dart';
import 'package:trading_app/data/stocks.dart';

void main() {
  group('money', () {
    test('no float drift when summing', () {
      var total = Decimal.zero;
      for (var i = 0; i < 10; i++) {
        total += dec('0.1');
      }
      expect(total, dec('1'));
      expect(dec('2945.55') * Decimal.fromInt(3), dec('8836.65'));
    });

    test('divide rounds half up to 2dp', () {
      expect(divide(dec('10'), dec('3')), dec('3.33'));
      expect(divide(dec('20'), dec('3')), dec('6.67'));
      expect(divide(dec('1'), Decimal.zero), Decimal.zero);
    });

    test('indian formatting', () {
      expect(formatRupee(dec('1234567.5')), '₹12,34,567.50');
      expect(formatAmount(dec('-999.999')), '-1,000.00');
      expect(formatAmount(dec('12.3'), signed: true), '+12.30');
      expect(formatPercent(dec('-0.5')), '-0.50%');
    });
  });

  group('parseQuantity', () {
    test('rejects bad input with a message', () {
      expect(parseQuantity('').error, isNotNull);
      expect(parseQuantity('0').error, contains('at least 1'));
      expect(parseQuantity('-3').error, contains('negative'));
      expect(parseQuantity('2.5').error, contains('whole'));
      expect(parseQuantity('abc').error, isNotNull);
      expect(parseQuantity('100001').error, contains('Max'));
      expect(parseQuantity('99999999999999999999').error, contains('Max'));
    });

    test('accepts whole numbers', () {
      expect(parseQuantity(' 42 ').value, 42);
    });
  });

  group('checkOrder', () {
    test('buy blocked above balance', () {
      final err = checkOrder(
          side: OrderSide.buy, quantity: 10, price: dec('100.05'), balance: dec('1000'), heldQuantity: 0);
      expect(err, contains('Insufficient'));
      expect(
          checkOrder(side: OrderSide.buy, quantity: 10, price: dec('100'), balance: dec('1000'), heldQuantity: 0),
          isNull);
    });

    test('sell blocked above held', () {
      expect(checkOrder(side: OrderSide.sell, quantity: 6, price: dec('1'), balance: Decimal.zero, heldQuantity: 5),
          isNotNull);
      expect(checkOrder(side: OrderSide.sell, quantity: 5, price: dec('1'), balance: Decimal.zero, heldQuantity: 5),
          isNull);
    });
  });

  group('MarketFeed', () {
    test('prices stay on 0.05 tick size and within circuit', () {
      final feed = MarketFeed(random: Random(7));
      for (var i = 0; i < 5000; i++) {
        feed.tickSymbol('ITC');
      }
      final ltp = feed.quoteOf('ITC').ltp;
      expect((ltp * hundred) % Decimal.fromInt(5), Decimal.zero);
      final base = paiseToRupees(kStockBySymbol['ITC']!.basePaise);
      expect(ltp >= base * dec('0.9') && ltp <= base * dec('1.1'), isTrue);
      feed.dispose();
    });

    test('a tick only notifies that symbol', () {
      final feed = MarketFeed(random: Random(1));
      var tcs = 0, infy = 0;
      feed.watch('TCS').addListener(() => tcs++);
      feed.watch('INFY').addListener(() => infy++);
      feed.tickSymbol('TCS');
      expect(tcs, 1);
      expect(infy, 0);
      feed.dispose();
    });

    test('unknown symbol throws', () {
      final feed = MarketFeed();
      expect(() => feed.quoteOf('NOPE'), throwsArgumentError);
      feed.dispose();
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/data/providers.dart';

void main() {
  testWidgets('tap watchlist row, buy, see it in holdings', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    container.read(marketFeedProvider).stop();

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const TradingApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.text('BUY RELIANCE'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('qtyField')), '2.5');
    await tester.pump();
    expect(find.text('Quantity must be a whole number'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('qtyField')), '2');
    await tester.pump();
    await tester.tap(find.text('BUY 2 @ MARKET'));
    await tester.pumpAndSettle();
    expect(find.text('COMPLETE'), findsOneWidget);

    await tester.tap(find.text('View holdings'));
    await tester.pumpAndSettle();
    expect(find.text('Holdings (1)'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
  });
}

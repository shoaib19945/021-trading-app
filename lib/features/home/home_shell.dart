import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../account/account_screen.dart';
import '../holdings/holdings_screen.dart';
import '../market/market_screen.dart';
import '../orders/orders_screen.dart';
import '../watchlist/watchlist_screen.dart';

enum HomeTab { watchlist, market, orders, holdings, account }

final homeTabProvider = NotifierProvider<HomeTabNotifier, HomeTab>(HomeTabNotifier.new);

class HomeTabNotifier extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.watchlist;

  void select(HomeTab tab) => state = tab;
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with WidgetsBindingObserver {
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Stop ticking while backgrounded; resume only if we were the ones who paused it.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = ref.read(marketFeedProvider);
    if (state == AppLifecycleState.paused && feed.running.value) {
      feed.stop();
      _pausedByLifecycle = true;
    } else if (state == AppLifecycleState.resumed && _pausedByLifecycle) {
      feed.start();
      _pausedByLifecycle = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(homeTabProvider);
    // Only the visible tab is mounted, so hidden screens don't rebuild on ticks.
    // Every screen reads the feed's latest value when it mounts, so nothing is stale on return.
    final body = switch (tab) {
      HomeTab.watchlist => const WatchlistScreen(),
      HomeTab.market => const MarketScreen(),
      HomeTab.orders => const OrdersScreen(),
      HomeTab.holdings => const HoldingsScreen(),
      HomeTab.account => const AccountScreen(),
    };
    return Scaffold(
      body: body,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE6E6E6)))),
        child: BottomNavigationBar(
          currentIndex: tab.index,
          onTap: (i) => ref.read(homeTabProvider.notifier).select(HomeTab.values[i]),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.bookmark_border), activeIcon: Icon(Icons.bookmark), label: 'Watchlist'),
            BottomNavigationBarItem(icon: Icon(Icons.show_chart), label: 'Market'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Orders'),
            BottomNavigationBarItem(icon: Icon(Icons.work_outline), activeIcon: Icon(Icons.work), label: 'Holdings'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Account'),
          ],
        ),
      ),
    );
  }
}

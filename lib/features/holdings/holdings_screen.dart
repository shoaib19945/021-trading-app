import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/feed/market_feed.dart';
import '../../data/models/holding.dart';
import '../../data/models/order.dart';
import '../../data/models/quote.dart';
import '../../data/portfolio_repository.dart';
import '../../data/providers.dart';
import '../common/empty_state.dart';
import '../home/home_shell.dart';
import '../ticket/order_ticket_screen.dart';

enum HoldingSort {
  pnl('P&L'),
  symbol('Symbol'),
  value('Current value');

  const HoldingSort(this.label);
  final String label;
}

class HoldingsScreen extends ConsumerStatefulWidget {
  const HoldingsScreen({super.key});

  @override
  ConsumerState<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends ConsumerState<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnl;

  @override
  Widget build(BuildContext context) {
    final holdings = ref.watch(portfolioProvider.select((p) => p.holdings));
    final feed = ref.watch(marketFeedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Holdings${holdings.isEmpty ? '' : ' (${holdings.length})'}'),
        actions: [
          if (holdings.isNotEmpty)
            PopupMenuButton<HoldingSort>(
              tooltip: 'Sort',
              initialValue: _sort,
              onSelected: (s) => setState(() => _sort = s),
              itemBuilder: (_) => [
                for (final s in HoldingSort.values)
                  CheckedPopupMenuItem(value: s, checked: s == _sort, child: Text(s.label)),
              ],
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sort, size: 15, color: AppColors.secondary),
                    const SizedBox(width: 5),
                    Text(_sort.label,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.secondary)),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: holdings.isEmpty
          ? EmptyState(
              icon: Icons.work_outline,
              title: 'No holdings',
              message: 'Stocks you buy will show up here with live P&L.',
              action: OutlinedButton(
                onPressed: () => ref.read(homeTabProvider.notifier).select(HomeTab.watchlist),
                child: const Text('Go to watchlist'),
              ),
            )
          : Column(
              children: [
                _Summary(holdings: holdings.values.toList(), feed: feed),
                Expanded(child: _SortedHoldings(holdings: holdings, feed: feed, sort: _sort)),
              ],
            ),
    );
  }
}

/// Recomputed on every tick of any held symbol, from the same quote values the
/// rows read, so the totals always equal the sum of the rows on screen.
class _Summary extends StatelessWidget {
  const _Summary({required this.holdings, required this.feed});
  final List<Holding> holdings;
  final MarketFeed feed;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([for (final h in holdings) feed.watch(h.symbol)]),
        builder: (context, _) {
          var invested = Decimal.zero;
          var current = Decimal.zero;
          for (final h in holdings) {
            invested += h.invested;
            current += h.currentValue(feed.quoteOf(h.symbol).ltp);
          }
          final pnl = current - invested;
          final pct = percentOf(pnl, invested);
          final color = changeColor(pnl.sign);
          return Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _Stat(label: 'Invested', value: formatRupee(invested))),
                      Expanded(
                        child: _Stat(label: 'Current', value: formatRupee(current), alignEnd: true),
                      ),
                    ],
                  ),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 11), child: Divider()),
                  Row(
                    children: [
                      const Text('Total P&L', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                      const Spacer(),
                      Text(
                        formatRupee(pnl, signed: true),
                        style: numStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: color),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          formatPercent(pct),
                          style: numStyle.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.alignEnd = false});
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
        const SizedBox(height: 3),
        Text(value, style: numStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Keeps the row order in sync with live prices. Rows update their own numbers
/// on every tick; the order is re-evaluated on a short interval and the list
/// only rebuilds when the order actually changes.
class _SortedHoldings extends StatefulWidget {
  const _SortedHoldings({required this.holdings, required this.feed, required this.sort});
  final Map<String, Holding> holdings;
  final MarketFeed feed;
  final HoldingSort sort;

  @override
  State<_SortedHoldings> createState() => _SortedHoldingsState();
}

class _SortedHoldingsState extends State<_SortedHoldings> {
  static const _resortInterval = Duration(milliseconds: 500);
  late List<String> _order = _computeOrder();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_resortInterval, (_) => _resort());
  }

  @override
  void didUpdateWidget(_SortedHoldings old) {
    super.didUpdateWidget(old);
    if (old.holdings != widget.holdings || old.sort != widget.sort) _order = _computeOrder();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resort() {
    if (widget.sort == HoldingSort.symbol) return;
    final next = _computeOrder();
    if (!listEquals(next, _order)) setState(() => _order = next);
  }

  List<String> _computeOrder() {
    final list = widget.holdings.values.toList();
    Decimal ltp(Holding h) => widget.feed.quoteOf(h.symbol).ltp;
    switch (widget.sort) {
      case HoldingSort.pnl:
        list.sort((a, b) {
          final cmp = b.pnl(ltp(b)).compareTo(a.pnl(ltp(a)));
          return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
        });
      case HoldingSort.value:
        list.sort((a, b) {
          final cmp = b.currentValue(ltp(b)).compareTo(a.currentValue(ltp(a)));
          return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
        });
      case HoldingSort.symbol:
        list.sort((a, b) => a.symbol.compareTo(b.symbol));
    }
    return [for (final h in list) h.symbol];
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: _order.length,
      itemBuilder: (context, i) {
        final holding = widget.holdings[_order[i]]!;
        return _HoldingRow(
          key: ValueKey(holding.symbol),
          holding: holding,
          quote: widget.feed.watch(holding.symbol),
        );
      },
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding, required this.quote});
  final Holding holding;
  final ValueListenable<Quote> quote;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return RepaintBoundary(
      child: InkWell(
        onTap: () => openOrderTicket(context, holding.symbol, side: OrderSide.sell),
        child: Container(
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider))),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: ValueListenableBuilder<Quote>(
            valueListenable: quote,
            builder: (context, q, _) {
              final pnl = holding.pnl(q.ltp);
              final color = changeColor(pnl.sign);
              return Column(
                children: [
                  Row(
                    children: [
                      Text('Qty. ${formatQty(holding.quantity)}  ·  Avg. ₹${formatAmount(holding.avgPrice)}',
                          style: numStyle.merge(small)),
                      const Spacer(),
                      Text(
                        formatPercent(holding.pnlPercent(q.ltp)),
                        style: numStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(holding.symbol, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(
                        formatRupee(pnl, signed: true),
                        style: numStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text('Cur. ₹${formatAmount(holding.currentValue(q.ltp))}', style: numStyle.merge(small)),
                      const Spacer(),
                      Text(
                        'LTP ₹${formatAmount(q.ltp)} (${formatPercent(q.changePercent)})',
                        style: numStyle.merge(small),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

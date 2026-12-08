import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/quote.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';
import '../common/flash_on_tick.dart';
import '../ticket/order_ticket_screen.dart';

/// All 10 stocks in a dense table. Each row listens only to its own symbol.
class MarketScreen extends ConsumerWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(marketFeedProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ValueListenableBuilder<int>(
              valueListenable: feed.observedTicksPerSecond,
              builder: (context, tps, _) => ValueListenableBuilder<bool>(
                valueListenable: feed.running,
                builder: (context, running, _) => _FeedStatus(running: running, tps: tps),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const _HeaderRow(),
          Expanded(
            child: ListView.separated(
              itemCount: kStocks.length,
              separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
              itemBuilder: (context, i) => _MarketRow(symbol: kStocks[i].symbol),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedStatus extends StatelessWidget {
  const _FeedStatus({required this.running, required this.tps});
  final bool running;
  final int tps;

  @override
  Widget build(BuildContext context) {
    final dotColor = running ? AppColors.up : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: running ? AppColors.up.withValues(alpha: 0.08) : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: running ? AppColors.up.withValues(alpha: 0.25) : AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            running ? 'LIVE · $tps/s' : 'PAUSED',
            style: numStyle.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: running ? AppColors.up : AppColors.muted,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

const _colLtp = 98.0;
const _colChg = 66.0;
const _colPct = 62.0;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AppColors.muted,
      letterSpacing: 0.4,
    );
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(horizontal: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
      child: const Row(
        children: [
          Expanded(child: Text('SYMBOL', style: style)),
          SizedBox(width: _colLtp, child: Text('LTP', textAlign: TextAlign.right, style: style)),
          SizedBox(width: _colChg, child: Text('CHG', textAlign: TextAlign.right, style: style)),
          SizedBox(width: _colPct, child: Text('CHG%', textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}

class _MarketRow extends ConsumerWidget {
  const _MarketRow({required this.symbol});
  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(marketFeedProvider);
    final name = kStockBySymbol[symbol]?.name ?? '';
    return RepaintBoundary(
      child: InkWell(
        onTap: () => openOrderTicket(context, symbol),
        child: ValueListenableBuilder<Quote>(
          valueListenable: feed.watch(symbol),
          builder: (context, q, _) {
            final color = changeColor(q.sign);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: _colLtp,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FlashOnTick(
                        symbol: symbol,
                        ltp: q.ltp,
                        child: Text(
                          formatAmount(q.ltp),
                          textAlign: TextAlign.right,
                          style: numStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: _colChg,
                    child: Text(
                      formatAmount(q.change, signed: true),
                      textAlign: TextAlign.right,
                      style: numStyle.copyWith(fontSize: 12.5, color: color),
                    ),
                  ),
                  SizedBox(
                    width: _colPct,
                    child: Text(
                      formatPercent(q.changePercent),
                      textAlign: TextAlign.right,
                      style: numStyle.copyWith(fontSize: 12.5, fontWeight: FontWeight.w500, color: color),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/quote.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';
import 'flash_on_tick.dart';

/// Watchlist / market row: symbol and name on the left, LTP and change on the right.
class QuoteRow extends ConsumerWidget {
  const QuoteRow({super.key, required this.symbol, this.onTap, this.trailing});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(marketFeedProvider);
    final name = kStockBySymbol[symbol]?.name ?? '';
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: ValueListenableBuilder<Quote>(
          valueListenable: feed.watch(symbol),
          builder: (context, q, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(symbol, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 3),
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FlashOnTick(
                      symbol: symbol,
                      ltp: q.ltp,
                      child: Text(
                        formatAmount(q.ltp),
                        style: numStyle.copyWith(
                            fontSize: 14.5, fontWeight: FontWeight.w500, color: changeColor(q.sign)),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Text(
                        '${formatAmount(q.change, signed: true)}  (${formatPercent(q.changePercent)})',
                        style: numStyle.copyWith(fontSize: 11.5, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

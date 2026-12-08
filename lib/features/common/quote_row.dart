import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/quote.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';
import 'flash_on_tick.dart';

/// Watchlist row: symbol and company/exchange on the left, LTP and change on the right.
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
          builder: (context, q, _) {
            final color = changeColor(q.sign);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Text(
                              'NSE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const Text(' · ', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FlashOnTick(
                        symbol: symbol,
                        ltp: q.ltp,
                        child: Text(
                          formatAmount(q.ltp),
                          style: numStyle.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          '${formatAmount(q.change, signed: true)} (${formatPercent(q.changePercent)})',
                          style: numStyle.copyWith(fontSize: 11.5, color: AppColors.secondary),
                        ),
                      ),
                    ],
                  ),
                  ?trailing,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

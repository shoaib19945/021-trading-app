import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';
import '../../data/watchlist_repository.dart';

Future<void> showStockPicker(BuildContext context, {required String watchlistId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _StockPicker(watchlistId: watchlistId),
  );
}

class _StockPicker extends ConsumerStatefulWidget {
  const _StockPicker({required this.watchlistId});
  final String watchlistId;

  @override
  ConsumerState<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends ConsumerState<_StockPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(watchlistsProvider).where((w) => w.id == widget.watchlistId).firstOrNull;
    final notifier = ref.read(watchlistsProvider.notifier);
    final feed = ref.read(marketFeedProvider);
    final q = _query.trim().toUpperCase();
    final stocks = kStocks
        .where((s) => q.isEmpty || s.symbol.contains(q) || s.name.toUpperCase().contains(q))
        .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  autofocus: false,
                  decoration: const InputDecoration(
                    hintText: 'Search eg: infy, reliance',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              if (list == null)
                const Padding(padding: EdgeInsets.all(24), child: Text('Watchlist no longer exists'))
              else if (stocks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No matching stocks', style: TextStyle(color: AppColors.muted)),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: stocks.length,
                    separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                    itemBuilder: (context, i) {
                      final stock = stocks[i];
                      final added = list.symbols.contains(stock.symbol);
                      return ListTile(
                        dense: true,
                        title: Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(stock.name, style: const TextStyle(color: AppColors.muted)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(formatAmount(feed.quoteOf(stock.symbol).ltp),
                                style: numStyle.copyWith(color: AppColors.muted)),
                            const SizedBox(width: 12),
                            Icon(
                              added ? Icons.check_circle : Icons.add_circle_outline,
                              color: added ? AppColors.accent : AppColors.muted,
                            ),
                          ],
                        ),
                        onTap: () => added
                            ? notifier.removeSymbol(list.id, stock.symbol)
                            : notifier.addSymbol(list.id, stock.symbol),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

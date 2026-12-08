import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/feed/market_feed.dart';
import '../../data/portfolio_repository.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(portfolioProvider.select((p) => p.balance));
    final feed = ref.watch(marketFeedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Available margin', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 4),
                Text(formatRupee(balance), style: numStyle.copyWith(fontSize: 22, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const _SectionTitle('Market feed (debug)'),
          ValueListenableBuilder<bool>(
            valueListenable: feed.running,
            builder: (context, running, _) => SwitchListTile(
              title: const Text('Live ticks'),
              subtitle: Text(running ? 'Feed is streaming' : 'Feed is paused'),
              value: running,
              onChanged: (v) => v ? feed.start() : feed.stop(),
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: feed.rate,
            builder: (context, rate, _) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Tick rate per stock'),
                      const Spacer(),
                      Text('${_fmtRate(rate)}/s  ·  ${_fmtRate(rate * kStocks.length)}/s total',
                          style: numStyle.copyWith(color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final r in kTickRateOptions)
                        ChoiceChip(
                          label: Text(_fmtRate(r)),
                          selected: r == rate,
                          showCheckmark: false,
                          onSelected: (_) => feed.setRate(r),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('5/s and above is the stress range (50+ ticks/s overall).',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ),
          const _SectionTitle('Data'),
          ListTile(
            title: const Text('Reset funds & holdings', style: TextStyle(color: AppColors.sell)),
            subtitle: Text('Clears orders and holdings, sets margin back to ${formatRupee(kStartingBalance)}'),
            onTap: () => _confirmReset(context, ref),
          ),
        ],
      ),
    );
  }

  static String _fmtRate(double r) => r == r.roundToDouble() ? r.toInt().toString() : r.toString();

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset account?'),
        content: const Text('All holdings and order history will be deleted. Watchlists are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.sell),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(portfolioProvider.notifier).reset();
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(text.toUpperCase(),
          style: const TextStyle(fontSize: 11.5, color: AppColors.muted, letterSpacing: 0.5)),
    );
  }
}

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
    final portfolio = ref.watch(portfolioProvider);
    final feed = ref.watch(marketFeedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Available margin', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Text(
                    formatRupee(portfolio.balance),
                    style: numStyle.copyWith(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.3),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStat(label: 'Holdings', value: '${portfolio.holdings.length} stocks'),
                      ),
                      Expanded(
                        child: _MiniStat(label: 'Orders placed', value: '${portfolio.orders.length}', alignEnd: true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const _SectionTitle('Market feed (debug)'),
          ValueListenableBuilder<bool>(
            valueListenable: feed.running,
            builder: (context, running, _) => SwitchListTile(
              title: const Text('Live ticks', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
              subtitle: Text(
                running ? 'Mock exchange feed is streaming' : 'Feed is paused',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              value: running,
              onChanged: (v) => v ? feed.start() : feed.stop(),
            ),
          ),
          const Divider(indent: 16, endIndent: 16),
          ValueListenableBuilder<double>(
            valueListenable: feed.rate,
            builder: (context, rate, _) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Tick rate per stock', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                      const Spacer(),
                      Text(
                        '${_fmtRate(rate)}/s  ·  ${_fmtRate(rate * kStocks.length)}/s total',
                        style: numStyle.copyWith(color: AppColors.secondary, fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in kTickRateOptions)
                        ChoiceChip(
                          label: Text('${_fmtRate(r)}/s'),
                          selected: r == rate,
                          showCheckmark: false,
                          selectedColor: AppColors.accent.withValues(alpha: 0.12),
                          side: BorderSide(color: r == rate ? AppColors.accent : AppColors.border),
                          labelStyle: numStyle.copyWith(
                            fontSize: 12.5,
                            fontWeight: r == rate ? FontWeight.w600 : FontWeight.w400,
                            color: r == rate ? AppColors.accent : AppColors.secondary,
                          ),
                          onSelected: (_) => feed.setRate(r),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '5/s and above tests stress throughput (50–200 ticks/s overall).',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
          const _SectionTitle('Data'),
          ListTile(
            title: const Text('Reset funds & holdings',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: AppColors.sell)),
            subtitle: Text(
              'Clears orders and holdings, restores margin to ${formatRupee(kStartingBalance)}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.alignEnd = false});
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
        const SizedBox(height: 2),
        Text(value, style: numStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted, letterSpacing: 0.6),
      ),
    );
  }
}
